// SPDX-License-Identifier: MIT
/* Application template: a counter you change with the arrow keys, on the NimbleZero kit
 * (title bar, body, footer as in STYLE.md).
 * Build for the desktop simulator with "make sim", for the device with "make". */
#define NZUI_IMPLEMENTATION
#define NZUI_KIT_IMPLEMENTATION
#include "nzui.h"
#include "nzui_kit.h"
#include <stdio.h>
#include <linux/input-event-codes.h>

int main(void)
{
	struct nzui_event ev; int r, n = 0; char line[32];
	if (nzui_init("Hello")) return 1;
	for (;;) {
		nzk_begin();
		nzk_title("Hello", NULL);
		snprintf(line, sizeof(line), "counter: %d", n);
		/* positions from the kit's measures, never literal numbers (STYLE.md, Text) */
		nzk_text(4, NZK_TITLE_H + 4 * nzui_ch, NZK_HI, NZK_COLS - 1, line);
		nzk_footer("F/X:change  \u238B:back");
		nzk_end();
		r = nzk_wait(&ev, nzk_timeout());
		if (r < 0) break;
		if (r == 0 || !ev.value) continue;
		if (nzk_leave(ev.key)) break;            /* Q, or Esc twice */
		switch (nzk_nav(ev.key)) {
		case NZK_NAV_UP: n++; break;
		case NZK_NAV_DOWN: n--; break;
		}
	}
	nzui_quit();
	return 0;
}
