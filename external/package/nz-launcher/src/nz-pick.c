// SPDX-License-Identifier: GPL-2.0-only
/*
 * nz-pick - the standard screens of the style guide for shell scripts (Options, Services,
 * Store, System update).  Drawn with the kit (sdk/nzui/nzui_kit.h), like the apps.
 *
 *   nz-pick [-t] [-o] [-s N] [-T "A|B|C" -a N] TITLE [HINTS] < items
 *       A list; prints the number (1..n) of the chosen line.
 *       Each input line is one row: "label<TAB>value<TAB>detail".  The value is drawn at the
 *       right edge (cut to half the width, ending in ~); the detail of the selected row on the grey line above the footer (it
 *       moves sideways when it is too long).  A line starting with "-" is a heading, one starting
 *       with "=" a line of text; neither can be chosen.  A line of text that is too long is
 *       wrapped (at spaces where it has any) onto as many rows as it needs.  All text is UTF-8.
 *       Rows are numbered as the input's non-empty lines, whatever the wrapping.
 *       -s N   preselect row N
 *       -t     the Tab key ends the picker with exit status 3 (the caller switches section)
 *       -T, -a the sections as a row of tabs under the title bar, tab N (1..) open
 *       -o     a list of settings: the values in the colour for values
 *       Exit status: 0 chosen, 1 back, 2 error.
 *   nz-pick --message TITLE LINE1 [LINE2]            waits for a key
 *   nz-pick --confirm TITLE LINE1 LINE2 ACTION       exit status 0: Enter, 1: Esc
 *   nz-pick --input TITLE PROMPT [TEXT]              a line of text (TEXT: what is there at
 *                                                    first); prints it; exit 0 Enter, 1 Esc
 *   nz-pick --secret TITLE PROMPT                    the same, typed text shown as * (passwords)
 *   nz-pick --progress TITLE LINE1 < lines           shows every line it reads as the second
 *                                                    line, until the input ends
 *
 * Environment: NZ_PICK_KEEP=1  leave the picture on the screen at the end (no return to the
 *       text console): a script that shows one screen after another sets it, so that the
 *       console does not flash up in between.  The launcher takes the screen back afterwards.
 *
 * Keys: F / X (Up/Down) move, Z / C (Left/Right, PgUp/PgDn) one screenful, Enter choose,
 *       Esc, Backspace or Q back.
 */
#define _GNU_SOURCE
#define NZUI_IMPLEMENTATION
#define NZUI_KIT_IMPLEMENTATION
#include "nzui_kit.h"

#define MAXROWS 600
struct row { char label[1024], value[96], detail[1024]; int head, num; };   /* num: its input line (1..) */
static struct row rows[MAXROWS]; static int n, sel, top;
static const char *tabs[8]; static int ntabs, tab_on, opt;

static void field(char *dst, size_t sz, char **p)
{
	char *t = *p ? strchr(*p, '\t') : NULL;
	if (!*p) { dst[0] = 0; return; }
	if (t) *t = 0;
	snprintf(dst, sz, "%s", *p);
	if (strlen(*p) >= sz) {                         /* cut: not in the middle of a character */
		size_t e = strlen(dst);
		while (e > 0 && ((unsigned char)dst[e - 1] & 0xc0) == 0x80) e--;
		if (e > 0 && (unsigned char)dst[e - 1] >= 0xc0) e--;
		dst[e] = 0;
	}
	*p = t ? t + 1 : NULL;
}

/* reads one line; the rest of a line that is too long is dropped.  0 at the end of input */
static int get_line(char *line, int size)
{
	if (!fgets(line, size, stdin)) return 0;
	if (!strchr(line, '\n')) { int c; while ((c = getchar()) != EOF && c != '\n') ; }
	line[strcspn(line, "\r\n")] = 0;
	return 1;
}

static int step(int from, int dir)
{
	for (int i = from + dir; i >= 0 && i < n; i += dir) if (!rows[i].head) return i;
	return from;
}
static int page(int from, int dir, int vis)
{
	int to = from + dir * vis;
	if (to < 0) to = 0;
	if (to > n - 1) to = n - 1;
	if (rows[to].head) { int t = step(to, dir); to = t != to ? t : step(to, -dir); }
	return rows[to].head ? from : to;
}

/* the end (a byte offset into s) of its first line when it is wrapped at `cols` cells:
 * after the last space that fits, or where the cells run out */
static int wrap_end(const char *s, int cols)
{
	const char *p = s, *space = NULL;
	if (nzui_cells(s) <= cols) return (int)strlen(s);
	for (;;) {
		const char *q = p; unsigned c = nzui_utf8(&q);
		if (!c || nzui_cells_n(s, (int)(q - s)) > cols) break;
		if (c == ' ') space = p;
		p = q;
	}
	if (space && space > s) return (int)(space - s);
	return p > s ? (int)(p - s) : (int)(nzui_skip_cells(s, 1) - s);
}

/* The list begins under the title bar (or the tab row).  When rows have a detail, one
 * line above the footer is kept for the detail of the selected row. */
static int has_detail;
static int list_y(void) { return NZK_TITLE_H + (ntabs ? NZK_TABS_H : 0) + 2; }
static int detail_y(void) { return NZK_HELP_Y; }
static int visible(void) { return ((has_detail ? detail_y() - 3 : nzui_h - NZK_FOOT_H - 1) - list_y()) / NZK_ROW_H; }

/* the end of a screen */
static void leave(void)
{
#ifndef NZUI_SDL
	if (getenv("NZ_PICK_KEEP")) { if (nzui__tty >= 0) tcflush(nzui__tty, TCIFLUSH); return; }
#endif
	nzui_quit();
}

static void draw(const char *title, const char *hints)
{
	const int ly = list_y(), vis = visible();
	if (sel < top) top = sel;
	if (sel >= top + vis) top = sel - vis + 1;
	if (top > n - vis) top = n - vis;
	if (top < 0) top = 0;
	if (top > 0 && rows[top - 1].head && sel - (top - 1) < vis) top--;      /* keep a heading visible */
	nzk_begin();
	nzk_title(title, NULL);
	if (ntabs) nzk_tabrow(tabs, ntabs, tab_on);
	if (has_detail) {
		nzk_helpline(rows[sel].detail, sel);
	}
	for (int i = 0; i < vis && top + i < n; i++) {
		struct row *r = &rows[top + i]; int y = ly + i * NZK_ROW_H, s = top + i == sel;
		if (r->head) {
			nzk_text(4, y, r->head == 1 ? NZK_LINK : NZK_TEXT2, NZK_COLS - 1, r->label);
			if (r->value[0]) nzk_text(nzui_w - 6 - nzui_cw * nzui_cells(r->value), y, NZK_MUTED, NZK_COLS - 3, r->value);
			continue;
		}
		if (!opt) { nzk_row(0, y, nzui_w, s, NZK_TEXT, NULL, r->label, r->value[0] ? r->value : NULL); continue; }
		if (s) nzui_rect(0, y - 1, nzui_w - 3, NZK_ROW_H, NZK_SEL);
		nzk_text(4, y, s ? NZK_HI : NZK_TEXT, NZK_COLS - 3 - nzui_cells(r->value), r->label);
		nzk_text(nzui_w - 6 - nzui_cw * nzui_cells(r->value), y, s ? NZK_HI : NZK_LINK, NZK_COLS - 3, r->value);
	}
	nzk_scrollbar(nzui_w - 2, ly, vis * NZK_ROW_H, top, n, vis);
	nzk_footer(hints);
	nzk_end();
}

static int two_line_screens(int argc, char **argv)
{
	const char *mode = argv[1], *title = argc > 2 ? argv[2] : "", *l1 = argc > 3 ? argv[3] : "", *l2 = argc > 4 ? argv[4] : "";
	int r = 0;
	if (nzui_init("nz-pick")) { fprintf(stderr, "nz-pick: no display\n"); return 2; }
	if (!strcmp(mode, "--message")) nzk_message(title, l1, l2);
	else if (!strcmp(mode, "--input") || !strcmp(mode, "--secret")) {
		static char buf[256];
		snprintf(buf, sizeof(buf), "%s", mode[2] == 'i' ? l2 : "");
		r = (mode[2] == 'i' ? nzk_input(title, l1, buf, sizeof(buf)) : nzk_secret(title, l1, buf, sizeof(buf))) == 1 ? 0 : 1;
		leave();
		if (!r) printf("%s\n", buf);
		return r;
	}
	else if (!strcmp(mode, "--confirm")) r = nzk_confirm(title, l1, l2, argc > 5 ? argv[5] : "yes") == 1 ? 0 : 1;
	else {
		char line[1024], shown[1024] = "";
		nzk_progress(title, l1, shown, -1, NULL);
		while (get_line(line, sizeof(line))) {
			char *p = line + strspn(line, " \t");
			if (!*p) continue;
			snprintf(shown, sizeof(shown), "%s", p);
			nzk_progress(title, l1, shown, -1, NULL);
		}
	}
	leave();
	return r;
}

int main(int argc, char **argv)
{
	static char line[2048]; struct nzui_event ev; int start = 0, a = 1, r, tab = 0, num = 0;
	const char *title, *hints; static char tabbuf[128];
	if (argc > 1 && (!strcmp(argv[1], "--message") || !strcmp(argv[1], "--confirm") || !strcmp(argv[1], "--progress") ||
	                 !strcmp(argv[1], "--input") || !strcmp(argv[1], "--secret")))
		return two_line_screens(argc, argv);
	for (; a < argc && argv[a][0] == '-' && argv[a][1] && !argv[a][2]; a++) {
		char o = argv[a][1];
		if (o == 't') tab = 1;
		else if (o == 'o') opt = 1;
		else if (o == 's' && a + 1 < argc) start = atoi(argv[++a]) - 1;
		else if (o == 'a' && a + 1 < argc) tab_on = atoi(argv[++a]) - 1;
		else if (o == 'T' && a + 1 < argc) {
			snprintf(tabbuf, sizeof(tabbuf), "%s", argv[++a]);
			for (char *p = strtok(tabbuf, "|"); p && ntabs < 8; p = strtok(NULL, "|")) tabs[ntabs++] = p;
		} else break;
	}
	if (argc <= a) { fprintf(stderr, "usage: nz-pick [-t] [-o] [-s N] [-T \"A|B\" -a N] TITLE [HINTS] < items\n"); return 2; }
	title = argv[a]; hints = argc > a + 1 ? argv[a + 1] : "\u21B5:choose  \u238B:back";
	nzui_font_init();                               /* the cell size, for wrapping */
	while (n < MAXROWS && get_line(line, sizeof(line))) {
		char *p = line;
		if (!line[0]) continue;
		rows[n].head = line[0] == '-' ? 1 : line[0] == '=' ? 2 : 0;
		rows[n].num = ++num;
		if (rows[n].head) p++;
		field(rows[n].label, sizeof(rows[n].label), &p);
		field(rows[n].value, sizeof(rows[n].value), &p);
		field(rows[n].detail, sizeof(rows[n].detail), &p);
		if (rows[n].detail[0]) has_detail = 1;
		if (nzui_cells(rows[n].value) > NZK_COLS / 2 - 2) {   /* a long value: cut, so the label keeps its room */
			char *v = rows[n].value; size_t k = (size_t)(nzui_skip_cells(v, NZK_COLS / 2 - 3) - v);
			v[k] = '~'; v[k + 1] = 0;
		}
		if (rows[n].head == 2) {                        /* a line of text: wrapped onto more rows */
			char rest[sizeof(rows[n].label)]; int e;
			snprintf(rest, sizeof(rest), "%s", rows[n].label);
			for (char *t = rest; *t && n < MAXROWS; ) {
				e = wrap_end(t, NZK_COLS - 1);
				rows[n].head = 2; rows[n].num = num; rows[n].value[0] = rows[n].detail[0] = 0;
				snprintf(rows[n].label, sizeof(rows[n].label), "%.*s", e, t);
				n++; t += e;
				while (*t == ' ') t++;
			}
			continue;
		}
		n++;
	}
	if (!n) return 1;
	sel = 0;
	for (int i = 0; i < n; i++) if (rows[i].num == start + 1) { sel = i; break; }
	if (rows[sel].head) sel = step(sel, 1);
	if (rows[sel].head) return 1;
	if (nzui_init("nz-pick")) { fprintf(stderr, "nz-pick: no display\n"); return 2; }
	for (;;) {
		int nav;
		draw(title, hints);
		if ((r = nzk_wait(&ev, nzk_timeout())) < 0) break;
		if (r != 1 || !ev.value) continue;
		nav = nzk_nav(ev.key);
		if (nav == NZK_NAV_UP) sel = step(sel, -1);
		else if (nav == NZK_NAV_DOWN) sel = step(sel, 1);
		else if (nav == NZK_NAV_PGUP) sel = page(sel, -1, visible());
		else if (nav == NZK_NAV_PGDN) sel = page(sel, 1, visible());
		else if (ev.value != 1) continue;               /* a key that is held down never chooses or leaves */
		else if (ev.key == KEY_ENTER) { leave(); printf("%d\n", rows[sel].num); return 0; }
		else if (ev.key == KEY_TAB && tab) { leave(); return 3; }
		else if (ev.key == KEY_ESC || ev.key == KEY_BACKSPACE || ev.key == KEY_Q) { leave(); return 1; }
	}
	leave();
	return 1;
}
