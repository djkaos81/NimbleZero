// SPDX-License-Identifier: GPL-2.0
/*
 * nz-slot - the two system slots: which one the firmware starts.
 *
 * The first partition of the card holds autoboot.txt, read by the Raspberry Pi firmware
 * before anything else:
 *     [all]      boot_partition=N   the slot started normally
 *     [tryboot]  boot_partition=M   the slot started once after "restart to try"
 * The file is shipped 256 bytes long (padded with empty lines; no comment lines, the
 * firmware's reader is not known to accept them).  This tool finds the file's sector on
 * the partition by its first bytes and rewrites the one sector in place, so
 * switching slots is a single-sector write: either the old or the new content is on the
 * card, never half a file and never a damaged FAT.
 *
 *   nz-slot get DEV            print "default=N try=M"
 *   nz-slot set DEV N M        write (N, M: 2 or 3)
 *   nz-slot tryboot            sync, then restart once into the [tryboot] slot
 *                              (reboot with the argument "0 tryboot"; any other restart,
 *                              including a power cut, starts the default slot)
 */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <linux/reboot.h>
#include <sys/syscall.h>

#define TAG "[all]\ntryboot_a_b=1\nboot_partition="
#define LEN 256

static long find(int fd, char *sec)
{
	for (long s = 0; s < 64 * 2048; s++) {
		if (pread(fd, sec, 512, (off_t)s * 512) != 512) break;
		if (!memcmp(sec, TAG, sizeof(TAG) - 1)) return s;
	}
	return -1;
}

int main(int argc, char **argv)
{
	char sec[512];
	if (argc == 2 && !strcmp(argv[1], "tryboot")) {
		sync();
		syscall(SYS_reboot, LINUX_REBOOT_MAGIC1, LINUX_REBOOT_MAGIC2, LINUX_REBOOT_CMD_RESTART2, "0 tryboot");
		perror("nz-slot: reboot"); return 1;
	}
	if (argc == 3 && !strcmp(argv[1], "get")) {
		int fd = open(argv[2], O_RDONLY | O_CLOEXEC);
		if (fd < 0 || find(fd, sec) < 0) { fprintf(stderr, "nz-slot: no slot file on %s\n", argv[2]); return 1; }
		sec[LEN - 1] = 0;
		char *a = strstr(sec, "[all]"), *t = strstr(sec, "[tryboot]");
		char *pa = a ? strstr(a, "boot_partition=") : NULL, *pt = t ? strstr(t, "boot_partition=") : NULL;
		if (!pa || !pt || (t > a && pa > t)) { fprintf(stderr, "nz-slot: slot file not understood\n"); return 1; }
		printf("default=%d try=%d\n", atoi(pa + 15), atoi(pt + 15));
		return 0;
	}
	if (argc == 5 && !strcmp(argv[1], "set")) {
		int n = atoi(argv[3]), m = atoi(argv[4]);
		if ((n != 2 && n != 3) || (m != 2 && m != 3)) { fprintf(stderr, "nz-slot: slots are 2 and 3\n"); return 1; }
		int fd = open(argv[2], O_RDWR | O_CLOEXEC);
		long s = fd < 0 ? -1 : find(fd, sec);
		if (s < 0) { fprintf(stderr, "nz-slot: no slot file on %s\n", argv[2]); return 1; }
		char txt[LEN + 1];
		int l = snprintf(txt, sizeof(txt), TAG "%d\n[tryboot]\nboot_partition=%d\n", n, m);
		memset(txt + l, '\n', LEN - l);
		memcpy(sec, txt, LEN);
		if (pwrite(fd, sec, 512, (off_t)s * 512) != 512 || fsync(fd)) { perror("nz-slot: write"); return 1; }
		return 0;
	}
	fprintf(stderr, "usage: nz-slot get DEV | set DEV N M | tryboot\n");
	return 1;
}
