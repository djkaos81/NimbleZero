/* SPDX-License-Identifier: GPL-2.0-only
 * nz-shot.h - save what the screen shows as a PNG file.
 *
 * Reads the framebuffer (/dev/fb0, the screen every NimbleZero app and the text console
 * draw on) and writes an RGB PNG with zlib.  Used by the launcher for the screenshot key
 * (Print Screen: Fn+J on the Cardputer) and by the command nz-screenshot.
 * As root it reads the panel's DRM device instead, so that apps that draw through DRM
 * (Media Player, Doom) are captured too; others get that through `sudo nz-admin
 * screenshot` (owner's report, 2026-12-01: Fn+J in Media Player saved the screen before
 * it).  Not captured: a picture an app shows on a hardware plane of its own.
 */
#ifndef NZ_SHOT_H
#define NZ_SHOT_H
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <linux/fb.h>
#include <zlib.h>

static void nzshot__be32(unsigned char *p, uint32_t v) { p[0] = v >> 24; p[1] = v >> 16; p[2] = v >> 8; p[3] = v; }

static int nzshot__chunk(FILE *f, const char *type, const unsigned char *d, uint32_t n)
{
	unsigned char h[8]; uLong crc = crc32(0, (const Bytef *)type, 4);
	nzshot__be32(h, n); memcpy(h + 4, type, 4);
	if (n) crc = crc32(crc, d, n);
	unsigned char c[4]; nzshot__be32(c, (uint32_t)crc);
	return fwrite(h, 1, 8, f) == 8 && (!n || fwrite(d, 1, n, f) == n) && fwrite(c, 1, 4, f) == 4 ? 0 : -1;
}

static unsigned nzshot__chan(uint32_t px, const struct fb_bitfield *b)
{
	if (!b->length) return 0;
	unsigned v = (px >> b->offset) & ((1u << b->length) - 1);
	return b->length >= 8 ? v >> (b->length - 8) : (v << (8 - b->length)) | (v >> (2 * b->length - 8 > 0 ? 2 * b->length - 8 : 0));
}

/* PNG of w x h RGB rows (each with its filter byte in front) to f.  0 on success. */
static int nzshot__png(FILE *f, unsigned w, unsigned h, const unsigned char *raw)
{
	size_t rawsz = (size_t)(w * 3 + 1) * h; uLongf zsz = compressBound(rawsz);
	unsigned char *z = malloc(zsz), ihdr[13]; int bad;
	if (!z) { errno = ENOMEM; return -1; }
	if (compress2(z, &zsz, raw, rawsz, 6) != Z_OK) { free(z); errno = EIO; return -1; }
	nzshot__be32(ihdr, w); nzshot__be32(ihdr + 4, h);
	ihdr[8] = 8; ihdr[9] = 2; ihdr[10] = ihdr[11] = ihdr[12] = 0;   /* 8 bit, RGB */
	bad = fwrite("\x89PNG\r\n\x1a\n", 1, 8, f) != 8 || nzshot__chunk(f, "IHDR", ihdr, 13) ||
	      nzshot__chunk(f, "IDAT", z, (uint32_t)zsz) || nzshot__chunk(f, "IEND", NULL, 0);
	free(z);
	if (bad) { errno = EIO; return -1; }
	return 0;
}

/* The framebuffer device (/dev/fb0) into RGB rows: *raw (malloc'd), *w, *h.  0 on success. */
static int nzshot__fbdev(const char *fbdev, unsigned char **raw, unsigned *w, unsigned *h)
{
	struct fb_var_screeninfo v; struct fb_fix_screeninfo fx;
	int fd = open(fbdev ? fbdev : "/dev/fb0", O_RDONLY | O_CLOEXEC), rc = -1;
	unsigned char *fb = NULL;
	if (fd < 0) return -1;
	if (ioctl(fd, FBIOGET_VSCREENINFO, &v) || ioctl(fd, FBIOGET_FSCREENINFO, &fx) ||
	    (v.bits_per_pixel != 16 && v.bits_per_pixel != 32) || !v.xres || !v.yres) { close(fd); errno = ENODEV; return -1; }
	unsigned bpp = v.bits_per_pixel / 8, stride = fx.line_length;
	size_t fbsz = (size_t)stride * v.yres;
	*w = v.xres; *h = v.yres;
	fb = malloc(fbsz); *raw = malloc((size_t)(*w * 3 + 1) * *h);
	if (!fb || !*raw) { errno = ENOMEM; goto out; }
	if (pread(fd, fb, fbsz, (off_t)v.yoffset * stride) != (ssize_t)fbsz) { if (!errno) errno = EIO; goto out; }
	for (unsigned y = 0; y < *h; y++) {
		unsigned char *o = *raw + (size_t)y * (*w * 3 + 1); const unsigned char *s = fb + (size_t)y * stride + (size_t)v.xoffset * bpp;
		*o++ = 0;                                         /* filter: none */
		for (unsigned x = 0; x < *w; x++, s += bpp) {
			uint32_t px = bpp == 2 ? (uint32_t)(s[0] | s[1] << 8) : (uint32_t)(s[0] | s[1] << 8 | s[2] << 16 | (uint32_t)s[3] << 24);
			*o++ = nzshot__chan(px, &v.red); *o++ = nzshot__chan(px, &v.green); *o++ = nzshot__chan(px, &v.blue);
		}
	}
	rc = 0;
out:
	if (rc) { free(*raw); *raw = NULL; }
	free(fb); close(fd);
	return rc;
}

#if defined(__linux__) && __has_include(<drm/drm.h>)
#include <sys/mman.h>
#include <drm/drm.h>
#include <drm/drm_mode.h>
/* What the panel shows, from its DRM device: the picture of the CRTC's current framebuffer.
 * An app that draws through DRM (Media Player, Doom) leaves /dev/fb0 behind while it runs,
 * so /dev/fb0 would show the screen before it.  Reading another program's framebuffer needs
 * root (CAP_SYS_ADMIN): the launcher gets this through `sudo nz-admin screenshot`.
 * RGB565 and XRGB8888 framebuffers.  0 on success. */
static int nzshot__drm(unsigned char **raw, unsigned *w, unsigned *h)
{
	static const char *const dev[] = { "/dev/dri/cardputer-zero-internal", "/dev/dri/card0", "/dev/dri/card1", "/dev/dri/card2", NULL };
	for (int d = 0; dev[d]; d++) {
		int fd = open(dev[d], O_RDWR | O_CLOEXEC);
		if (fd < 0) continue;
		struct drm_mode_card_res res = {0}; uint32_t crtcs[8];
		res.crtc_id_ptr = (uintptr_t)crtcs; res.count_crtcs = 8;
		if (ioctl(fd, DRM_IOCTL_MODE_GETRESOURCES, &res)) { close(fd); continue; }
		for (unsigned c = 0; c < res.count_crtcs && c < 8; c++) {
			struct drm_mode_crtc cr = {0}; struct drm_mode_fb_cmd fb = {0}; struct drm_mode_map_dumb md = {0};
			cr.crtc_id = crtcs[c];
			if (ioctl(fd, DRM_IOCTL_MODE_GETCRTC, &cr) || !cr.fb_id) continue;
			fb.fb_id = cr.fb_id;
			if (ioctl(fd, DRM_IOCTL_MODE_GETFB, &fb) || !fb.handle) continue;    /* no handle: not root */
			int ok = (fb.bpp == 16 || fb.bpp == 32) && fb.width && fb.height && fb.pitch >= fb.width * (fb.bpp / 8);
			md.handle = fb.handle;
			size_t sz = (size_t)fb.pitch * fb.height; unsigned char *px = MAP_FAILED;
			if (ok && !ioctl(fd, DRM_IOCTL_MODE_MAP_DUMB, &md))
				px = mmap(NULL, sz, PROT_READ, MAP_SHARED, fd, (off_t)md.offset);
			if (px != MAP_FAILED && (*raw = malloc((size_t)(fb.width * 3 + 1) * fb.height))) {
				*w = fb.width; *h = fb.height;
				for (unsigned y = 0; y < fb.height; y++) {
					unsigned char *o = *raw + (size_t)y * (fb.width * 3 + 1); const unsigned char *s = px + (size_t)y * fb.pitch;
					*o++ = 0;
					for (unsigned x = 0; x < fb.width; x++) {
						if (fb.bpp == 16) {              /* RGB565 */
							unsigned v = s[0] | s[1] << 8; s += 2;
							*o++ = (v >> 11 << 3) | (v >> 13); *o++ = ((v >> 5 & 63) << 2) | (v >> 9 & 3); *o++ = ((v & 31) << 3) | (v >> 2 & 7);
						} else {                         /* XRGB8888: B G R X in memory */
							*o++ = s[2]; *o++ = s[1]; *o++ = s[0]; s += 4;
						}
					}
				}
			} else ok = 0;
			if (px != MAP_FAILED) munmap(px, sz);
			struct drm_gem_close gc = { .handle = fb.handle };
			ioctl(fd, DRM_IOCTL_GEM_CLOSE, &gc);
			if (ok) { close(fd); return 0; }
		}
		close(fd);
	}
	errno = ENODEV; return -1;
}
#else
static int nzshot__drm(unsigned char **raw, unsigned *w, unsigned *h) { (void)raw; (void)w; (void)h; errno = ENODEV; return -1; }
#endif

/* The screen as a PNG to f: as root from the panel's DRM device, else (or if that fails)
 * from /dev/fb0.  0 on success. */
static int nz_screenshot_stream(FILE *f, const char *fbdev)
{
	unsigned char *raw = NULL; unsigned w = 0, h = 0; int rc;
	if ((geteuid() != 0 || fbdev || nzshot__drm(&raw, &w, &h)) && nzshot__fbdev(fbdev, &raw, &w, &h)) return -1;
	rc = nzshot__png(f, w, h, raw);
	free(raw);
	return rc;
}

/* Write the screen to `path` (PNG).  Not root: the picture comes from `sudo -n nz-admin
 * screenshot` (the panel's DRM device: also apps that draw through DRM), and from /dev/fb0
 * when that is not possible.  0 on success, -1 with errno set. */
static int nz_screenshot_to(const char *path, const char *fbdev)
{
	char tmp[4096]; FILE *f; int rc = -1, e;
	snprintf(tmp, sizeof(tmp), "%s.part", path);
	if (!(f = fopen(tmp, "wb"))) return -1;
	if (geteuid() != 0 && !fbdev && !access("/usr/sbin/nz-admin", X_OK)) {
		FILE *p = popen("exec sudo -n /usr/sbin/nz-admin screenshot 2>/dev/null", "r");
		if (p) {
			unsigned char buf[16384]; size_t n, tot = 0; int sig = 0;
			while ((n = fread(buf, 1, sizeof(buf), p)) > 0) {
				if (!tot) sig = n >= 8 && !memcmp(buf, "\x89PNG\r\n\x1a\n", 8);
				if (sig && fwrite(buf, 1, n, f) != n) sig = 0;
				tot += n;
			}
			if (pclose(p) == 0 && sig) rc = 0;
			else { rewind(f); if (ftruncate(fileno(f), 0)) {} }
		}
	}
	if (rc) rc = nz_screenshot_stream(f, fbdev);
	e = errno;
	if (fclose(f) && !rc) { rc = -1; e = errno; }
	if (!rc && rename(tmp, path)) { rc = -1; e = errno; }
	if (rc) { unlink(tmp); errno = e ? e : EIO; }
	return rc;
}

/* Save under DIR (default $HOME/Screenshots) as screenshot-YYYYMMDD-HHMMSS.png; the
 * path goes to `out`.  0 on success. */
static int nz_screenshot(const char *dir, char *out, size_t outsz)
{
	char d[3072]; const char *home = getenv("HOME");
	if (dir) snprintf(d, sizeof(d), "%s", dir);
	else snprintf(d, sizeof(d), "%s/Screenshots", home && *home ? home : "/tmp");
	if (mkdir(d, 0755) && errno != EEXIST) return -1;
	time_t t = time(NULL); struct tm tm; char stamp[32];
	localtime_r(&t, &tm); strftime(stamp, sizeof(stamp), "%Y%m%d-%H%M%S", &tm);
	for (int i = 1; i < 100; i++) {
		if (i == 1) snprintf(out, outsz, "%s/screenshot-%s.png", d, stamp);
		else snprintf(out, outsz, "%s/screenshot-%s-%d.png", d, stamp, i);
		if (access(out, F_OK)) return nz_screenshot_to(out, NULL);
	}
	errno = EEXIST; return -1;
}
#endif
