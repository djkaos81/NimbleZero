// SPDX-License-Identifier: GPL-2.0-only
/*
 * nz-screenshot - save what the screen shows as a PNG file.
 *
 *   nz-screenshot             $HOME/Screenshots/screenshot-YYYYMMDD-HHMMSS.png
 *   nz-screenshot FILE.png    that file
 *   nz-screenshot --stdout    the PNG to standard output (what `nz-admin screenshot` runs
 *                             as root: root reads the panel's DRM device)
 *
 * Prints the file's path.  The screenshot key (Print Screen: Fn+J) does the same from
 * the launcher, in any app.  Needs read access to /dev/fb0 (group video).
 */
#include "nz-shot.h"

int main(int argc, char **argv)
{
	char path[4096];
	if (argc == 2 && !strcmp(argv[1], "--stdout")) {
		if (isatty(1)) { fprintf(stderr, "nz-screenshot: standard output is a terminal\n"); return 2; }
		if (nz_screenshot_stream(stdout, NULL) || fflush(stdout)) goto fail;
		return 0;
	}
	if (argc > 2 || (argc == 2 && argv[1][0] == '-')) {
		fprintf(stderr, "usage: nz-screenshot [FILE.png | --stdout]\n"); return 2;
	}
	if (argc == 2) { snprintf(path, sizeof(path), "%s", argv[1]); if (nz_screenshot_to(path, NULL)) goto fail; }
	else if (nz_screenshot(NULL, path, sizeof(path))) goto fail;
	printf("%s\n", path);
	return 0;
fail:
	fprintf(stderr, "nz-screenshot: %s\n", strerror(errno));
	return 1;
}
