// SPDX-License-Identifier: MIT
/* kit-demo.c - every standard screen of the NimbleZero style guide (STYLE.md), built with
 * nzui_kit.h.  A starting point to copy from.
 *
 *   desktop simulator:  cc -O2 -std=gnu11 -DNZUI_SDL -I../nzui $(sdl2-config --cflags) \
 *                          -o kit-demo-sim kit-demo.c $(sdl2-config --libs)
 *   device:             aarch64-linux-gcc -O2 -std=gnu11 -I../nzui -o kit-demo kit-demo.c
 *
 * Three sections (Tab): "Screens" is a menu list of the standard screens, "Text" a compact
 * list with text in several scripts (drawn with the system font when it is installed;
 * see README.md for the simulator), "Files" a path line and a list under the tab row.
 */
#define NZUI_IMPLEMENTATION
#define NZUI_KIT_IMPLEMENTATION
#include "nzui.h"
#include "nzui_kit.h"
#include <stdio.h>
#include <linux/input-event-codes.h>

static const char *const tabs[] = { "Screens", "Text", "Files" };
/* the Files tab: a tab row with a path line (NZK_TAB_SUB_Y) and a list under both */
static const char *const files[][3] = {
	{ "/", "..", NULL }, { "/", "Albums", NULL }, { " ", "01 Intro.mp3", "3M" }, { " ", "02 Night drive.mp3", "5M" },
	{ " ", "03 夜の街.mp3", "4M" }, { " ", "04 Café au lait.mp3", "6M" }, { " ", "05 Москва.mp3", "4M" },
	{ " ", "06 Long title that does not fit on its row at all.mp3", "7M" }, { " ", "07 Outro.mp3", "2M" },
	{ " ", "08.mp3", "1M" }, { " ", "09.mp3", "1M" }, { " ", "10.mp3", "1M" }, { " ", "11.mp3", "1M" },
	{ " ", "12.mp3", "1M" }, { " ", "13.mp3", "1M" },
};
static const char *const screens[][2] = {
	{ "Message", "a line, a grey line, Press a key" },
	{ "Question", "Enter does the named action" },
	{ "Question with answers", "one key per answer" },
	{ "Pick one", "a short compact list" },
	{ "Text input", "a framed field with a cursor" },
	{ "Options", "settings changed with Z/C or Enter" },
	{ "Progress", "two lines and a bar" },
	{ "Key overview", "the keys of the app" },
};
static const char *const texts[][2] = {
	{ "Plain ASCII", "1.0" }, { "Accents: déjà vu, Ångström, Øre", "2.1" },
	{ "Ελληνικά: καλημέρα", "3.0" }, { "Русский: привет, мир", "0.4" },
	{ "日本語: こんにちは世界", "ja" }, { "简体中文: 你好，世界", "zh" },
	{ "繁體中文: 你好，世界", "zh" }, { "한국어: 안녕하세요", "ko" },
	{ "A name that is far too long for its row moves sideways while selected", "~" },
};
#define N(a) ((int)(sizeof(a) / sizeof((a)[0])))

/* the Options screen: two settings with values kept in variables */
static int brightness = 5, sound = 1;
static void v_bright(int i, char *b, size_t n) { (void)i; snprintf(b, n, "%d", brightness); }
static void c_bright(int i, int d) { (void)i; brightness += d; if (brightness < 1) brightness = 1; if (brightness > 9) brightness = 9; }
static void v_sound(int i, char *b, size_t n) { (void)i; snprintf(b, n, "%s", sound ? "on" : "off"); }
static void c_sound(int i, int d) { (void)i; (void)d; sound = !sound; }

static int open_screen(int k)
{
	static const char *const picks[] = { "Small", "Medium", "Large" };
	static const char *const keys[] = {
		"F/X  previous / next entry", "Z/C  page up / down", "\u21B5  open", "\u21E5  next section",
		"\u238B  back; twice: leave", "Q  leave",
	};
	static const struct nzk_option opts[] = {
		{ "Brightness", "how bright the screen is", v_bright, c_bright },
		{ "Sound", "clicks when a key is pressed", v_sound, c_sound },
	};
	static char name[64] = "Cardputer";
	static const int answer_keys[] = { KEY_ENTER, KEY_S, KEY_A };
	int sel = 0, o = 0;
	switch (k) {
	case 0: return nzk_message("Kit demo", "This is a message.", "The second line is grey.");
	case 1: return nzk_confirm("Kit demo", "Delete notes.txt?", "It cannot be brought back.", "delete") < 0 ? -1 : 0;
	case 2: return nzk_ask("Kit demo", "notes.txt exists.", "Replace it?", "\u21B5:replace  S:skip  A:all  \u238B:cancel", answer_keys, 3) < 0 ? -1 : 0;
	case 3: return nzk_pick("Size", picks, N(picks), &sel) < 0 ? -1 : 0;
	case 4: return nzk_input("Kit demo", "Your name:", name, sizeof(name)) < 0 ? -1 : 0;
	case 5: return nzk_options("Options", opts, N(opts), &o);
	case 6:
		for (int p = 0; p <= 1000; p += 50) {      /* a real app does its work between the frames */
			char l2[32]; struct nzui_event ev;
			snprintf(l2, sizeof(l2), "%d of 1000", p);
			nzk_progress("Kit demo", "Copying...", l2, p, NULL);
			if (nzui_poll(&ev, 60) < 0) return -1;
		}
		return nzk_message("Kit demo", "Copied.", NULL);
	default: return nzk_help("Keys", "1.0", keys, N(keys));
	}
}

int main(void)
{
	struct nzk_list menu = { N(screens), 0, 0 }, list = { N(texts), 0, 0 }, fl = { N(files), 0, 0 };
	struct nzui_event ev; int tab = 0, r, rows = 1;
	if (nzui_init("Kit demo")) return 1;
	for (;;) {
		nzk_begin();
		nzk_title("Kit demo", NULL);
		nzk_tabrow(tabs, N(tabs), tab);
		if (tab == 0) {
			int y0 = NZK_MENU_Y + NZK_TABS_H; rows = (NZK_FOOT_Y - y0) / NZK_MENU_ROW_H;
			nzk_list_fit(&menu, rows);
			for (int i = 0; i < rows && menu.top + i < menu.n; i++)
				nzk_menu_row(y0 + i * NZK_MENU_ROW_H, menu.top + i == menu.sel, screens[menu.top + i][0], screens[menu.top + i][1]);
			nzk_footer("\u21B5:open  \u21E5:next  \u238B:back");
		} else if (tab == 2) {
			nzk_subline_at(NZK_TAB_SUB_Y, "/home/zero/Music/A rather long folder name/2026", 1);
			rows = NZK_TAB_ROWS;
			nzk_list_fit(&fl, rows);
			for (int i = 0; i < rows && fl.top + i < fl.n; i++) {
				const char *const *f = files[fl.top + i];
				nzk_row(0, NZK_TAB_LIST_Y + i * NZK_ROW_H, nzui_w - 3, fl.top + i == fl.sel, f[0][0] == '/' ? NZK_LINK : NZK_TEXT, f[0], f[1], f[2]);
			}
			nzk_scrollbar(nzui_w - 2, NZK_TAB_LIST_Y - 1, rows * NZK_ROW_H, fl.top, fl.n, rows);
			nzk_footer("\u21E5:next  \u238B:back");
		} else {
			int y0 = NZK_SUB_Y + NZK_TABS_H; rows = (NZK_FOOT_Y - 1 - y0) / NZK_ROW_H;
			nzk_list_fit(&list, rows);
			for (int i = 0; i < rows && list.top + i < list.n; i++)
				nzk_row(0, y0 + i * NZK_ROW_H, nzui_w - 3, list.top + i == list.sel, NZK_TEXT, NULL, texts[list.top + i][0], texts[list.top + i][1]);
			nzk_scrollbar(nzui_w - 2, y0 - 1, rows * NZK_ROW_H, list.top, list.n, rows);
			nzk_footer("\u21E5:next  \u238B:back");
		}
		nzk_end();
		r = nzk_wait(&ev, nzk_timeout());
		if (r < 0) break;
		if (r == 0 || !ev.value) continue;
		if (nzk_leave(ev.key)) break;
		if (ev.key == KEY_TAB) { if (ev.value == 1) tab = (tab + 1) % N(tabs); continue; }   /* held keys only move */
		if (tab == 0 && ev.key == KEY_ENTER && ev.value == 1) { if (open_screen(menu.sel) < 0) break; continue; }
		nzk_list_move(tab == 0 ? &menu : tab == 1 ? &list : &fl, nzk_nav(ev.key), rows);
	}
	nzui_quit();
	return 0;
}
