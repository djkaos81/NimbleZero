// SPDX-License-Identifier: GPL-2.0
/*
 * nz-growpart DISK PARTNO - grow the last partition of an MBR disk to the end of the card.
 *
 * The image ships a small data partition; the first boot enlarges it to whatever card
 * the image was written to.  PARTNO is 1..4 (primary) or 5.. (logical, inside the
 * extended partition).  Only size fields change, and only when the partition is the
 * last thing on the disk.  For a logical partition three sectors are written, in an
 * order that leaves a valid table after each: the MBR (extended partition grows), the
 * link of the previous logical partition, the partition's own entry.  The running
 * kernel is told with BLKPG_RESIZE_PARTITION, so no reboot is needed.
 *
 * nz-growpart --type DISK PARTNO        print the type byte (two hex digits)
 * nz-growpart --settype DISK PARTNO HEX change it (one-sector write, nothing else)
 * The image ships the data partition with type DA ("needs formatting"); the first boot
 * formats it and only then sets 83.  A power cut before that simply repeats the job.
 *
 * exit status: 0 changed, 3 nothing to do, 1 refused/error
 */
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <linux/blkpg.h>
#include <linux/fs.h>
#include <sys/ioctl.h>

static uint32_t le32(const uint8_t *p) { return p[0] | p[1] << 8 | p[2] << 16 | (uint32_t)p[3] << 24; }
static void put32(uint8_t *p, uint32_t v) { p[0] = v; p[1] = v >> 8; p[2] = v >> 16; p[3] = v >> 24; }
static int is_ext(uint8_t t) { return t == 0x05 || t == 0x0f || t == 0x85; }

static int fd;
static uint8_t mbr[512], ebr[512], prev[512];
static uint64_t ext_start, ext_size, ebr_at, prev_at;   /* sectors; prev_at 0: none */
static int ext_idx = -1;
static uint8_t *ent;                                    /* the partition's entry */
static uint64_t ent_base;                               /* its start is relative to this */

static int rd(uint8_t *b, uint64_t s) { return pread(fd, b, 512, (off_t)s * 512) == 512 && b[510] == 0x55 && b[511] == 0xaa; }
static int wr(const uint8_t *b, uint64_t s) { return pwrite(fd, b, 512, (off_t)s * 512) == 512 && !fsync(fd); }

/* find partition n; returns 0 on success */
static int locate(int n)
{
	if (!rd(mbr, 0)) { fprintf(stderr, "nz-growpart: cannot read partition table\n"); return 1; }
	for (int i = 0; i < 4; i++) {
		uint8_t *o = mbr + 446 + 16 * i;
		if (o[4] == 0xee) { fprintf(stderr, "nz-growpart: GPT disk, not touching it\n"); return 1; }
		if (is_ext(o[4]) && ext_idx < 0) { ext_idx = i; ext_start = le32(o + 8); ext_size = le32(o + 12); }
	}
	if (n >= 1 && n <= 4) { ent = mbr + 446 + 16 * (n - 1); ent_base = 0; return 0; }
	if (n < 5 || ext_idx < 0) { fprintf(stderr, "nz-growpart: no partition %d\n", n); return 1; }
	uint64_t at = ext_start;
	for (int k = 5; k < 64; k++) {
		uint8_t *b = k == n ? ebr : prev;
		if (!rd(b, at)) break;
		if (k == n) { ebr_at = at; ent = ebr + 446; ent_base = at; return 0; }
		if (!is_ext(b[446 + 16 + 4]) || !le32(b + 446 + 16 + 8)) break;
		prev_at = at; at = ext_start + le32(b + 446 + 16 + 8);
	}
	fprintf(stderr, "nz-growpart: no partition %d\n", n); return 1;
}

int main(int argc, char **argv)
{
	uint64_t bytes;
	if (argc >= 4 && (!strcmp(argv[1], "--type") || !strcmp(argv[1], "--settype"))) {
		int set = argv[1][2] == 's', pn = atoi(argv[3]);
		fd = open(argv[2], set ? O_RDWR | O_CLOEXEC : O_RDONLY | O_CLOEXEC);
		if ((set && argc != 5) || fd < 0 || locate(pn)) return 1;
		if (!set) { printf("%02x\n", ent[4]); return 0; }
		if (!ent[4] || is_ext(ent[4])) { fprintf(stderr, "nz-growpart: partition %d is empty\n", pn); return 1; }
		ent[4] = (uint8_t)strtoul(argv[4], NULL, 16);
		if (!ent[4] || is_ext(ent[4]) || !wr(pn > 4 ? ebr : mbr, pn > 4 ? ebr_at : 0)) { perror("nz-growpart: settype"); return 1; }
		return 0;
	}
	if (argc != 3) { fprintf(stderr, "usage: nz-growpart DISK PARTNO\n"); return 1; }
	int n = atoi(argv[2]), dry = getenv("NZ_GROWPART_DRYRUN") != NULL;
	fd = open(argv[1], O_RDWR | O_CLOEXEC);
	if (fd < 0 || ioctl(fd, BLKGETSIZE64, &bytes)) { perror("nz-growpart"); return 1; }
	if (locate(n)) return 1;
	uint64_t start = ent_base + le32(ent + 8), size = le32(ent + 12), disk = bytes / 512;
	if (!ent[4] || is_ext(ent[4]) || !size) { fprintf(stderr, "nz-growpart: partition %d is empty\n", n); return 1; }
	if (n > 4 && le32(ebr + 446 + 16 + 12)) { fprintf(stderr, "nz-growpart: partition %d is not the last one\n", n); return 1; }
	for (int i = 0; i < 4; i++) {            /* nothing primary may lie behind it */
		uint8_t *o = mbr + 446 + 16 * i;
		if (!o[4] || (n <= 4 && i == n - 1) || (n > 4 && i == ext_idx)) continue;
		if ((uint64_t)le32(o + 8) + le32(o + 12) > start) { fprintf(stderr, "nz-growpart: partition %d is not the last one\n", n); return 1; }
	}
	if (disk > 0xffffffffull) disk = 0xffffffffull;          /* MBR limit, 2 TiB */
	uint64_t end = disk & ~2047ull;                           /* whole MiB */
	if (end <= start + size + 16 * 2048) {                    /* less than 16 MiB to gain */
		printf("nz-growpart: %s%d already %llu MiB, nothing to do\n", argv[1], n, (unsigned long long)(size / 2048));
		return 3;
	}
	uint64_t nsize = end - start;
	printf("nz-growpart: partition %d: %llu MiB -> %llu MiB%s\n", n,
	       (unsigned long long)(size / 2048), (unsigned long long)(nsize / 2048), dry ? " (dry run)" : "");
	if (dry) return 0;
	if (n > 4) {
		put32(mbr + 446 + 16 * ext_idx + 12, (uint32_t)(end - ext_start));
		if (!wr(mbr, 0)) { perror("nz-growpart: write"); return 1; }
		if (prev_at) {
			put32(prev + 446 + 16 + 12, (uint32_t)(end - ebr_at));
			if (!wr(prev, prev_at)) { perror("nz-growpart: write"); return 1; }
		}
		put32(ent + 12, (uint32_t)nsize);
		if (!wr(ebr, ebr_at)) { perror("nz-growpart: write"); return 1; }
	} else {
		put32(ent + 12, (uint32_t)nsize);
		if (!wr(mbr, 0)) { perror("nz-growpart: write"); return 1; }
	}
	struct blkpg_partition p = { .start = (long long)start * 512, .length = (long long)nsize * 512, .pno = n };
	struct blkpg_ioctl_arg a = { .op = BLKPG_RESIZE_PARTITION, .datalen = sizeof(p), .data = &p };
	if (ioctl(fd, BLKPG, &a)) { perror("nz-growpart: BLKPG (new size takes effect after a reboot)"); return 1; }
	return 0;
}
