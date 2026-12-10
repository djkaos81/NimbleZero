// SPDX-License-Identifier: GPL-2.0-only
/*
 * nz-fonttest - compares candidate fonts for the system on the real screen (owner's
 * decision of 2026-11-27: Latin, Greek and Cyrillic from one sans-serif font, Chinese,
 * Japanese and Korean from Fusion Pixel 8px).  Every text on the screen, title and
 * footer included, is drawn with the font under test, so the whole look can be judged.
 *
 * Keys: Tab next font, Z / C (Left / Right) page, V form of the CJK characters
 *       (Japanese, Simplified and Traditional Chinese, Korean), Esc / Q leave.
 * Pages: List (the Store), Files (two panes like NimbleCommander), Latin text (with
 *        Greek and Cyrillic), CJK text and symbols, and (dev18) the key symbols of the
 *        system font with example footers; that page is drawn by the kit with the system
 *        font file itself, whatever font Tab selects.
 */
#define _GNU_SOURCE
#define NZUI_IMPLEMENTATION
#define NZUI_KIT_IMPLEMENTATION
#include "nzui_kit.h"
#include "fonttest/fonttest_fonts.h"

struct font { const char *tab; const struct ft_glyph *g; const int *n; };
static const struct font fonts[] = {
	{ "6x9", ft_6x9, &ft_6x9_n }, { "5x8", ft_5x8, &ft_5x8_n },
	{ "8x8 sans", ft_sans8, &ft_sans8_n }, { "Today", ft_today, &ft_today_n },
};
static const char *const font_desc[] = {
	"misc-fixed 6x9 (53 columns)", "misc-fixed 5x8 (64 columns)",
	"8x8 sans from Press Start 2P (40 col.)", "Today: font8x8, Latin only (40 col.)",
};
struct cjk { const char *name; const struct ft_glyph *g; const int *n; };
static const struct cjk cjks[] = {
	{ "ja", ft_fusion_ja, &ft_fusion_ja_n }, { "zh-Hans", ft_fusion_zh_hans, &ft_fusion_zh_hans_n },
	{ "zh-Hant", ft_fusion_zh_hant, &ft_fusion_zh_hant_n }, { "ko", ft_fusion_ko, &ft_fusion_ko_n },
};
static int fi, ci, page;
#define NPAGES 5
#define NF ((int)(sizeof(fonts) / sizeof(fonts[0])))
#define NC ((int)(sizeof(cjks) / sizeof(cjks[0])))

static const struct ft_glyph *find(const struct ft_glyph *g, int n, unsigned cp)
{
	int lo = 0, hi = n - 1;
	while (lo <= hi) { int m = (lo + hi) / 2; if (g[m].cp == cp) return &g[m]; if (g[m].cp < cp) lo = m + 1; else hi = m - 1; }
	return NULL;
}
static int is_cjk(unsigned c)
{
	return (c >= 0x2e80 && c <= 0x9fff) || (c >= 0xac00 && c <= 0xd7af) || (c >= 0xff00 && c <= 0xffef) || (c >= 0x3000 && c <= 0x30ff);
}
/* the glyph for a character: CJK from Fusion Pixel, everything else from the font under
 * test, then from Fusion Pixel (arrows, box drawing), then a question mark */
static const struct ft_glyph *glyph(unsigned cp)
{
	const struct ft_glyph *g = NULL;
	if (!is_cjk(cp)) g = find(fonts[fi].g, *fonts[fi].n, cp);
	if (!g) g = find(cjks[ci].g, *cjks[ci].n, cp);
	if (!g) g = find(fonts[fi].g, *fonts[fi].n, '?');
	return g;
}
static unsigned next_cp(const char **s)
{
	const unsigned char *p = (const unsigned char *)*s; unsigned c = *p; int n = 0;
	if (c < 0x80) n = 0; else if ((c & 0xe0) == 0xc0) { c &= 0x1f; n = 1; } else if ((c & 0xf0) == 0xe0) { c &= 0x0f; n = 2; } else { c &= 0x07; n = 3; }
	p++;
	while (n-- > 0 && (*p & 0xc0) == 0x80) c = (c << 6) | (*p++ & 0x3f);
	*s = (const char *)p;
	return c;
}
static int adv(unsigned cp) { return glyph(cp)->adv; }
static int width(const char *s) { int w = 0; while (*s) w += adv(next_cp(&s)); return w; }
/* draws s from x at the row with top y, up to the pixel column xmax; returns the end */
static int text(int x, int y, uint16_t col, int xmax, const char *s)
{
	while (*s) {
		unsigned cp = next_cp(&s); const struct ft_glyph *g = glyph(cp);
		if (x + g->adv > xmax) break;
		for (int r = 0; r < g->h; r++)
			for (int c = 0; c < 8; c++)
				if (g->bits[r] & (0x80 >> c)) {
					int px = x + c, py = y + g->top + r;
					if (px >= 0 && px < nzui_w && py >= 0 && py < nzui_h) nzui_fb[py * nzui_w + px] = col;
				}
		x += g->adv;
	}
	return x;
}
static void right(int xr, int y, uint16_t col, const char *s) { text(xr - width(s), y, col, xr, s); }

static void frame(const char *hints)
{
	char r[48];
	nzui_clear(NZK_BG);
	nzui_rect(0, 0, nzui_w, NZK_TITLE_H, NZK_BAR);
	text(4, 2, NZK_TEXT, nzui_w, "Font test");
	snprintf(r, sizeof(r), "%s %d/%d", cjks[ci].name, page + 1, NPAGES);
	right(nzui_w - 4, 2, NZK_TEXT, r);
	/* the fonts as tabs, in a row of their own (style guide) */
	nzui_rect(0, 12, nzui_w, 12, NZK_FOOT);
	for (int i = 0, x = 8; i < NF; i++) {
		int w = width(fonts[i].tab);
		if (i == fi) { nzui_rect(x - 6, 12, w + 12, 12, NZK_BG); nzui_rect(x - 6, 22, w + 12, 2, NZK_HI); }
		text(x, 14, i == fi ? NZK_HI : NZK_TAB_OFF, nzui_w, fonts[i].tab);
		x += w + 16;
	}
	nzui_rect(0, nzui_h - NZK_FOOT_H, nzui_w, NZK_FOOT_H, NZK_FOOT);
	text(4, nzui_h - 10, NZK_MUTED, nzui_w - 4, hints);
}

static void page_list(void)
{
	const int n = sizeof(ft_store) / sizeof(ft_store[0]), sel = 4;
	frame("Enter:open  Tab:next  Esc:back");
	for (int i = 0; i < n && 26 + i * 10 < 146; i++) {
		int y = 26 + i * 10;
		if (!strcmp(ft_store[i][0], "-")) { text(4, y, NZK_LINK, nzui_w, ft_store[i][1]); continue; }
		if (i == sel) nzui_rect(0, y - 1, nzui_w - 3, 10, NZK_SEL);
		text(4, y, i == sel ? NZK_HI : NZK_TEXT, nzui_w - 60, ft_store[i][0]);
		right(nzui_w - 6, y, i == sel ? NZK_HI : NZK_MUTED, ft_store[i][1]);
	}
	nzui_rect(0, 146, nzui_w, 1, NZK_FOOT);
	text(4, 149, NZK_MUTED, nzui_w - 4, ft_summary);
}

static void pane(int x0, int w, const char *path, const char *const (*e)[2], int n, int sel, int active)
{
	text(x0 + 2, 14, NZK_MUTED, x0 + w - 2, path);
	for (int i = 0; i < n && 26 + i * 10 < 158; i++) {
		int y = 26 + i * 10, dir = e[i][0][0] == '/';
		uint16_t c = dir ? NZK_LINK : NZK_TEXT;
		if (i == sel) { nzui_rect(x0, y - 1, w, 10, active ? NZK_SEL : NZK_BG); if (active) c = NZK_HI; }
		int sw = e[i][1][0] ? width(e[i][1]) + 6 : 0;
		text(x0 + 2, y, c, x0 + w - 2 - sw, e[i][0]);
		if (e[i][1][0]) right(x0 + w - 2, y, NZK_MUTED, e[i][1]);
	}
}
static void page_files(void)
{
	frame("");
	nzui_rect(0, 12, nzui_w, 12, NZK_BG);                 /* the panes use the line under the title */
	pane(0, 159, "/home/zero/Music", ft_left, sizeof(ft_left) / sizeof(ft_left[0]), 3, 1);
	nzui_rect(159, 12, 1, nzui_h - 12 - NZK_FOOT_H, NZK_FOOT);
	pane(161, 159, "/home/zero/Documents", ft_right, sizeof(ft_right) / sizeof(ft_right[0]), 4, 0);
	/* the key bar: labels touching, the first character of each in yellow */
	static const char *const keys[] = { "Help", "2Usr", "3View", "4Edit", "5Cp", "6Mv", "7Mkdir", "8Del", "9Opt" };
	for (unsigned i = 0, x = 2; i < sizeof(keys) / sizeof(keys[0]); i++) {
		char first[2] = { keys[i][0], 0 };
		int x1 = text(x, nzui_h - 10, NZK_HI, nzui_w, first);
		x = text(x1, nzui_h - 10, NZK_MUTED, nzui_w, keys[i] + 1);
	}
}

/* the paragraph, wrapped at the screen's width: at the last space, else anywhere */
static void page_text(unsigned from, unsigned to)
{
	int y = 26; const int last = nzui_h - NZK_FOOT_H - 22;   /* above the line with the font's name */
	frame("Tab:font  Z/C:page  V:CJK form  Esc:back");
	for (unsigned i = from; i < to && i < sizeof(ft_paragraph) / sizeof(ft_paragraph[0]) && y <= last; i++) {
		const char *s = ft_paragraph[i];
		while (*s && y <= last) {
			const char *p = s, *brk = NULL; int w = 0;
			while (*p) {
				const char *q = p; unsigned c = next_cp(&q);
				if (w + adv(c) > nzui_w - 8) break;
				w += adv(c);
				if (c == ' ') brk = q;
				p = q;
			}
			const char *end = *p && brk ? brk : p;
			char line[256]; int len = (int)(end - s) < 255 ? (int)(end - s) : 255;
			memcpy(line, s, len); line[len] = 0;
			text(4, y, i % 2 ? NZK_TEXT2 : NZK_TEXT, nzui_w, line);
			y += 10; s = end;
		}
	}
	text(4, nzui_h - NZK_FOOT_H - 10, NZK_MUTED, nzui_w, font_desc[fi]);
}

/* the key symbols of the system font (nimblezero-keys-8.txt) and footers that use them */
static void page_keys(void)
{
	static const char *const k[][2] = {
		{ "\u21B5", "Enter" }, { "\u21E5", "Tab" }, { "\u21E4", "Shift+Tab" }, { "\u232B", "Backspace" },
		{ "\u238B", "Esc" }, { "\u2423", "Space" }, { "\u21E7", "Shift" }, { "\u2303", "Ctrl" },
		{ "\u2325", "Opt" }, { "\u21DE \u21DF", "Page up/dn" }, { "\u2190\u2191\u2192\u2193", "Arrows" }, { "\u23CE", "Return" },
	};
	static const char *const foot[] = {
		"\u21B5:open  \u21E5:section  \u238B:back",
		"\u21B5:choose  \u2190\u2192:change  \u238B:back",
		"\u2191\u2193:move  \u21DE\u21DF:page  \u232B:up",
	};
	char r[32]; const int n = sizeof(k) / sizeof(k[0]), half = (n + 1) / 2, ch = nzui_ch, row = NZK_ROW_H;
	nzk_begin();
	snprintf(r, sizeof(r), "%d/%d", page + 1, NPAGES);
	nzk_title("Font test", r);
	nzk_subline("Key symbols of the system font (draft)", 0);
	for (int i = 0; i < n; i++) {
		int x = i < half ? 4 : nzui_w / 2 + 4, y = NZK_LIST_Y + (i % half) * row;
		int w = nzui_textn(x, y, NZK_HI, 4, k[i][0]);
		nzui_textn(x + (w > 3 ? w : 3) * nzui_cw + nzui_cw, y, NZK_TEXT, NZK_COLS / 2 - 6, k[i][1]);
	}
	int y = NZK_LIST_Y + half * row + 3;
	nzk_text(4, y, NZK_LINK, NZK_COLS - 1, "Footers with symbols:"); y += row;
	for (unsigned i = 0; i < sizeof(foot) / sizeof(foot[0]) && y + ch < NZK_FOOT_Y - 2; i++, y += NZK_FOOT_H + 1) {
		nzui_rect(0, y - 2, nzui_w, NZK_FOOT_H, NZK_FOOT);
		nzk_text(4, y, NZK_MUTED, NZK_COLS - 1, foot[i]);
	}
	nzk_footer("Z/C:page  Esc:back");
}

int main(void)
{
	struct nzui_event ev; int r;
	if (nzui_init("nz-fonttest")) { fprintf(stderr, "nz-fonttest: no display\n"); return 1; }
	for (;;) {
		if (page == 0) page_list(); else if (page == 1) page_files(); else if (page == 2) page_text(0, 6);
		else if (page == 3) page_text(6, 10); else page_keys();
		nzk_end();
		if ((r = nzk_wait(&ev, -1)) < 0) break;
		if (r != 1 || !ev.value) continue;
		int nav = nzk_nav(ev.key);
		if (ev.key == KEY_TAB && ev.value == 1) fi = (fi + 1) % NF;
		else if (ev.key == KEY_V && ev.value == 1) ci = (ci + 1) % NC;
		else if (nav == NZK_NAV_PGUP) { if (page > 0) page--; }
		else if (nav == NZK_NAV_PGDN) { if (page < NPAGES - 1) page++; }
		else if (ev.value == 1 && (ev.key == KEY_ESC || ev.key == KEY_Q || ev.key == KEY_BACKSPACE)) break;
	}
	nzui_quit();
	return 0;
}
