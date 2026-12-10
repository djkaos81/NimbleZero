// SPDX-License-Identifier: GPL-2.0-only
/*
 * nz-launcher - keyboard-first application launcher and lifecycle manager.
 *
 * Applications are ordinary freedesktop .desktop entries, read from
 *   /usr/share/applications            (native apps, Buildroot packages)
 *   /usr/share/APPLaunch/applications  (M5Stack app packages, if installed)
 *   /usr/local/share/applications, $HOME/.local/share/applications
 * so "installing an app" is just putting a .desktop file there - by hand, from a
 * tarball or with dpkg.  Keys used from each entry: Name, Comment, Exec,
 * Terminal, NoDisplay, Path.
 *
 * Lifecycle: one foreground app at a time.  The launcher gives up the screen and
 * keyboard, starts the app in its own process group, waits, and takes the screen
 * back when it exits.  Terminal=true apps run on the Linux text console.
 * Ctrl+Alt+Backspace sends SIGTERM to the app's process group (SIGKILL after 2 s).
 * Print Screen (Fn+J on the Cardputer, KEY_SYSRQ) saves a screenshot, in the launcher and
 * in any app it started: $HOME/Screenshots/screenshot-<date>-<time>.png (nz-shot.h); the
 * backlight blinks once when the file is written.
 *
 * Power: after the idle time set in Options (file /data/etc/nz/screen-off, or
 * NZ_IDLE_S; default 120 s, 0 = never) the
 * backlight is switched off and the launcher stops redrawing and sleeps in
 * poll() until a key arrives; that key only wakes the screen.  While the screen
 * is on it wakes once a minute for the clock.
 *
 * Keys: the F / X / Z / C keys carry the arrow legends on the Cardputer keyboard and
 * work as arrows without Fn:  F up, X down, Z page up, C page down.
 *       Up/Down (or F/X, K/J, W/S)  select    Enter  launch    R  rescan
 *       Z / C (or Left/Right)       page      O      options   Q  quit to login
 *       Print Screen (Fn+J)         screenshot
 */
#define _GNU_SOURCE
#define NZUI_IMPLEMENTATION
#define NZUI_KIT_IMPLEMENTATION
#include "nzui.h"
#include "nzui_kit.h"
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <signal.h>
#include <termios.h>
#include <linux/kd.h>
#include <sys/ioctl.h>
#include <fcntl.h>
#include <time.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <linux/input-event-codes.h>
#ifndef NZUI_SDL
#include "nz-shot.h"
#endif

#define MAXAPPS 96
struct app { char name[128], comment[192], exec[256], path[128]; int terminal; };
static struct app apps[MAXAPPS]; static int napps, sel, top;
static char status[64];
/* After a system update, nz-update-check (started below, in the background) counts the
 * installed packages that have newer versions and writes the number to this file; the
 * footer then says so until the Store is opened. */
static char notice[64]; static time_t check_until;
static const char *notice_path(void) { const char *p = getenv("NZ_UPDATE_NOTICE"); return p && *p ? p : "/tmp/nz-update-notice"; }
static void update_check_start(void)
{
	pid_t p;
	if (getenv("NZ_NO_UPDATE_CHECK") || access("/usr/lib/nz/nz-update-check", X_OK)) return;
	if ((p = fork()) == 0) {                  /* detached: the launcher never waits for it */
		setsid();
		if (fork() == 0) {
			int fd = open("/dev/null", O_RDWR);
			if (fd >= 0) { dup2(fd, 0); dup2(fd, 1); dup2(fd, 2); }
			signal(SIGQUIT, SIG_DFL);
			execl("/usr/lib/nz/nz-update-check", "nz-update-check", (char *)NULL);
			_exit(127);
		}
		_exit(0);
	}
	if (p > 0) waitpid(p, NULL, 0);
	check_until = time(NULL) + 600;          /* network wait, list download */
}
static void notice_poll(void)
{
	FILE *f; int n = 0;
	if (!check_until || notice[0]) return;
	if ((f = fopen(notice_path(), "r"))) {
		if (fscanf(f, "%d", &n) != 1) n = 0;
		fclose(f); check_until = 0;
		if (n > 0) snprintf(notice, sizeof(notice), "Updates for %d package%s: open the Store", n, n == 1 ? "" : "s");
	} else if (time(NULL) > check_until) check_until = 0;
}
static const char *extra_dir;

static int cmp_app(const void *a, const void *b) { return strcasecmp(((const struct app *)a)->name, ((const struct app *)b)->name); }

static void scan_dir(const char *dir)
{
	DIR *d = opendir(dir); struct dirent *e;
	if (!d) return;
	while ((e = readdir(d)) && napps < MAXAPPS) {
		char p[512], line[512]; size_t n = strlen(e->d_name); FILE *f; struct app a; int in = 0, hide = 0;
		if (n < 9 || strcmp(e->d_name + n - 8, ".desktop")) continue;
		snprintf(p, sizeof(p), "%s/%s", dir, e->d_name);
		if (!(f = fopen(p, "r"))) continue;
		memset(&a, 0, sizeof(a));
		while (fgets(line, sizeof(line), f)) {
			char *v; line[strcspn(line, "\r\n")] = 0;
			if (line[0] == '[') { in = !strcmp(line, "[Desktop Entry]"); continue; }
			if (!in || !(v = strchr(line, '='))) continue;
			*v++ = 0;
			if (!strcmp(line, "Name")) snprintf(a.name, sizeof(a.name), "%s", v);
			else if (!strcmp(line, "Comment")) snprintf(a.comment, sizeof(a.comment), "%s", v);
			else if (!strcmp(line, "Exec")) snprintf(a.exec, sizeof(a.exec), "%s", v);
			else if (!strcmp(line, "Path")) snprintf(a.path, sizeof(a.path), "%s", v);
			else if (!strcmp(line, "Terminal")) a.terminal = !strcasecmp(v, "true");
			else if (!strcmp(line, "NoDisplay") || !strcmp(line, "Hidden")) hide |= !strcasecmp(v, "true");
		}
		fclose(f);
		for (char *c = a.exec; (c = strchr(c, '%')); )          /* drop %f %u ... field codes */
			if (c[1] == '%') c += 2; else memmove(c, c + 2 > c + strlen(c) ? c + strlen(c) : c + 2, strlen(c + (c[1] ? 2 : 1)) + 1);
		/* M5Stack's launcher starts its apps from its own directory, and some entries
		 * rely on it (Exec=bin/czweather) */
		if (!a.path[0] && !strncmp(dir, "/usr/share/APPLaunch/", 21)) snprintf(a.path, sizeof(a.path), "/usr/share/APPLaunch");
		if (a.name[0] && a.exec[0] && !hide) apps[napps++] = a;
	}
	closedir(d);
}

static void scan(void)
{
	char home[256]; const char *h = getenv("HOME");
	napps = 0;
	scan_dir("/usr/share/applications"); scan_dir("/usr/local/share/applications");
	scan_dir("/usr/share/APPLaunch/applications");
	if (h) { snprintf(home, sizeof(home), "%s/.local/share/applications", h); scan_dir(home); }
	if (extra_dir) scan_dir(extra_dir);
	qsort(apps, napps, sizeof(apps[0]), cmp_app);
	if (sel >= napps) sel = napps ? napps - 1 : 0;
}

static long rdl(const char *p) { FILE *f = fopen(p, "r"); long v = -1; if (f) { if (fscanf(f, "%ld", &v) != 1) v = -1; fclose(f); } return v; }

static int idle_setting(void)
{
	long v = rdl("/data/etc/nz/screen-off");
	if (getenv("NZ_IDLE_S")) return atoi(getenv("NZ_IDLE_S"));
	return v < 0 ? 120 : (int)v;
}

/* The kit's title bar (with Bluetooth, Wi-Fi, battery, clock), menu rows and footer:
 * the same look as every other screen (STYLE.md). */
static void draw(void)
{
	const int rows = NZK_MENU_ROWS;
	nzui_clear(NZK_BG);
	nzk_title("NimbleZero", NULL);
	if (sel < top) top = sel;
	if (sel >= top + rows) top = sel - rows + 1;
	for (int i = 0; i < rows && top + i < napps; i++) {
		struct app *a = &apps[top + i];
		nzk_menu_row(NZK_MENU_Y + i * NZK_MENU_ROW_H, top + i == sel, a->name,
		             a->comment[0] ? a->comment : a->terminal ? "(terminal)" : "");
	}
	if (!napps) nzk_text(6, 40, NZK_MUTED, NZK_COLS, "no applications installed");
	nzk_footer(status[0] ? status : notice[0] ? notice : "↵:run  O:options  F/X:move");
	nzui_flush();
}

static void backlight_power(int on);

/* Screenshot key: save the screen, blink the backlight as the only sign (an app owns the
 * screen); the status line says where it went once the launcher shows again. */
static void screenshot(void)
{
#ifndef NZUI_SDL
	char path[4096];
	if (nz_screenshot(NULL, path, sizeof(path)) == 0) {
		const char *b = strrchr(path, '/');
		snprintf(status, sizeof(status), "saved %.50s", b ? b + 1 : path);
		backlight_power(0); usleep(120000); backlight_power(1);
	} else snprintf(status, sizeof(status), "screenshot failed: %.40s", strerror(errno));
#endif
}

/* ---- lifecycle: run one foreground application ---- */
static int run_app(struct app *a)
{
	pid_t pid; int st = 0, ctrl = 0, alt = 0; struct nzui_event ev; time_t killed = 0;
	status[0] = 0;
	if (strstr(a->exec, "nz-store")) { notice[0] = 0; check_until = 0; unlink(notice_path()); }
#ifndef NZUI_SDL
	/* empty the text console and hide its cursor first: nzui_suspend() switches to text
	 * mode, which repaints whatever the console holds (e.g. echoed key presses) */
	if (!a->terminal) { if (write(1, "\033[2J\033[H\033[?25l", 13) < 0) {} }
	nzui_suspend();                          /* text mode + release evdev */
	if (a->terminal) { if (write(1, "\033[2J\033[H", 7) < 0) {} }
	else {
		/* Graphical app: it draws on the framebuffer itself.  Keep the text console out
		 * of the picture (graphics mode: no console text, no cursor), otherwise whatever
		 * the app prints is drawn over its own screen (seen on hardware with the M5Stack
		 * IR-Remote app, whose log went to the console). */
		ioctl(0, KDSETMODE, KD_GRAPHICS);
	}
#endif
	if ((pid = fork()) == 0) {
		setpgid(0, 0);
		signal(SIGQUIT, SIG_DFL);
		if (!a->terminal) {
			/* its output goes to a log instead: /tmp/nz-app.log (last graphical app) */
			int fd = open("/tmp/nz-app.log", O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0644), nul = open("/dev/null", O_RDONLY);
			if (fd >= 0) { dup2(fd, 1); dup2(fd, 2); if (fd > 2) close(fd); }
			if (nul >= 0) { dup2(nul, 0); if (nul > 2) close(nul); }
		}
		if (a->path[0] && chdir(a->path)) {}
		execl("/bin/sh", "sh", "-c", a->exec, (char *)NULL);
		_exit(127);
	}
	if (pid < 0) return -1;
#ifndef NZUI_SDL
	tcsetpgrp(0, pid);                       /* give the child the controlling terminal */
	nzui__inputs();                          /* keep watching for the kill chord only */
#endif
	for (;;) {
		pid_t r = waitpid(pid, &st, WNOHANG);
		if (r == pid || (r < 0 && errno != EINTR)) break;
		if (nzui_poll(&ev, 200) == 1) {
			if (ev.key == KEY_LEFTCTRL || ev.key == KEY_RIGHTCTRL) ctrl = ev.value != 0;
			if (ev.key == KEY_LEFTALT || ev.key == KEY_RIGHTALT) alt = ev.value != 0;
			if (ev.key == KEY_BACKSPACE && ev.value == 1 && ctrl && alt && !killed) { kill(-pid, SIGTERM); killed = time(NULL); }
			if (ev.key == KEY_SYSRQ && ev.value == 1) screenshot();
		}
		if (killed && time(NULL) - killed >= 2) kill(-pid, SIGKILL);
	}
#ifndef NZUI_SDL
	signal(SIGTTOU, SIG_IGN); tcsetpgrp(0, getpgrp());
	tcflush(0, TCIFLUSH);                    /* keys typed in a graphical app also reached the tty */
	if (!a->terminal) { if (write(1, "\033[2J\033[H\033[?25h", 13) < 0) {} }
	nzui_resume();
#endif
	if (!strncmp(status, "saved ", 6) || !strncmp(status, "screenshot", 10)) ;   /* keep: where the screenshot went */
	else if (WIFEXITED(st) && WEXITSTATUS(st)) snprintf(status, sizeof(status), "%.20s exited with status %d", a->name, WEXITSTATUS(st));
	else if (WIFSIGNALED(st)) snprintf(status, sizeof(status), "%.20s killed by signal %d", a->name, WTERMSIG(st));
	else status[0] = 0;
	return 0;
}

static void backlight_power(int on)
{
	DIR *d = opendir("/sys/class/backlight"); struct dirent *e;
	while (d && (e = readdir(d))) {
		char p[320]; FILE *f; if (e->d_name[0] == '.') continue;
		snprintf(p, sizeof(p), "/sys/class/backlight/%s/bl_power", e->d_name);
		if ((f = fopen(p, "w"))) { fputs(on ? "0\n" : "4\n", f); fclose(f); }
	}
	if (d) closedir(d);
}

int main(int argc, char **argv)
{
	struct nzui_event ev; int r, screen_on = 1, idle_s = idle_setting();
	time_t last_key = time(NULL);
	if (argc > 2 && !strcmp(argv[1], "--apps")) extra_dir = argv[2];
	if (argc > 1 && !strcmp(argv[1], "--list")) {   /* headless: print what would be shown */
		if (argc > 2) extra_dir = argv[2];
		scan(); for (int i = 0; i < napps; i++) printf("%s\t%s\t%s\n", apps[i].name, apps[i].terminal ? "terminal" : "graphical", apps[i].exec);
		return 0;
	}
	/* the console turns Print Screen into Ctrl+\ (SIGQUIT) unless the keymap was loaded
	 * (nz-diag --keymap at start); the screenshot key must never end the launcher */
	signal(SIGQUIT, SIG_IGN);
	if (nzui_init("nz-launcher")) { fprintf(stderr, "nz-launcher: no display\n"); return 1; }
	update_check_start();
	scan(); draw();
	for (;;) {
		time_t now = time(NULL);
		int to = !screen_on ? -1 : (int)(60 - now % 60) * 1000;
		if (screen_on && idle_s > 0) { int left = (int)(last_key + idle_s - now); if (left * 1000 < to) to = left > 0 ? left * 1000 : 0; }
		if (screen_on && check_until && (to < 0 || to > 3000)) to = 3000;   /* look for the notice */
		if ((r = nzui_poll(&ev, to)) < 0) break;
		notice_poll();
		now = time(NULL);
		if (r == 1 && ev.value) {
			last_key = now;
			if (!screen_on) { screen_on = 1; backlight_power(1); draw(); continue; }   /* first key only wakes */
			if (ev.key == KEY_SYSRQ) { if (ev.value == 1) screenshot(); draw(); continue; }
			if (ev.value == 1) status[0] = 0;                /* a message stays until the next key */
			switch (ev.key) {
			case KEY_UP: case KEY_F: case KEY_K: case KEY_W: if (sel > 0) sel--; break;
			case KEY_DOWN: case KEY_X: case KEY_J: case KEY_S: if (sel < napps - 1) sel++; break;
			case KEY_RIGHT: case KEY_C: case KEY_PAGEDOWN: sel = sel + NZK_MENU_ROWS < napps ? sel + NZK_MENU_ROWS : napps ? napps - 1 : 0; break;
			case KEY_LEFT: case KEY_Z: case KEY_PAGEUP: sel = sel > NZK_MENU_ROWS ? sel - NZK_MENU_ROWS : 0; break;
			case KEY_R: scan(); snprintf(status, sizeof(status), "%d applications", napps); break;
			case KEY_O:
				if (ev.value == 1) {
					static struct app opt = { "Options", "", "nz-options", "", 1 };
					run_app(&opt); scan(); idle_s = idle_setting(); last_key = time(NULL);
				}
				break;
			case KEY_ENTER: if (napps && ev.value == 1) { run_app(&apps[sel]); scan(); idle_s = idle_setting(); last_key = time(NULL); } break;
			case KEY_Q: if (ev.value == 1) { nzui_quit(); return 0; } break;
			}
		}
		if (screen_on && idle_s > 0 && now - last_key >= idle_s) { screen_on = 0; backlight_power(0); continue; }
		if (screen_on) draw();
	}
	nzui_quit();
	return 0;
}
