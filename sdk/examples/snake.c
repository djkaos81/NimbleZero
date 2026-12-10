// SPDX-License-Identifier: MIT
/* snake - example game for the Cardputer Zero, on the kit (nzui_kit.h): title bar with the
 * score, the playing field between it and the footer, keys as STYLE.md asks.
 * Arrows or WASD steer, P pauses, Enter starts again after a crash, Q or Esc twice leave.
 * Runs unchanged in the desktop simulator (-DNZUI_SDL) and on the device. */
#define NZUI_IMPLEMENTATION
#define NZUI_KIT_IMPLEMENTATION
#include "nzui.h"
#include "nzui_kit.h"
#include <stdlib.h>
#include <time.h>
#include <linux/input-event-codes.h>

#define CELL 10                                   /* the game's grid, not text */
#define MAXCELLS ((320 / CELL) * (170 / CELL))
#define FIELD_Y NZK_TITLE_H
#define GW (nzui_w / CELL)
#define GH ((NZK_FOOT_Y - FIELD_Y) / CELL)
static struct { int x, y; } body[MAXCELLS];
static int len, dx, dy, fx, fy, score, paused, over;

static void food(void) { fx = rand() % GW; fy = rand() % GH; }
static void reset(void) { len = 4; dx = 1; dy = 0; score = 0; over = 0; for (int i = 0; i < len; i++) { body[i].x = GW / 2 - i; body[i].y = GH / 2; } food(); }

static void step(void)
{
	int nx = (body[0].x + dx + GW) % GW, ny = (body[0].y + dy + GH) % GH;
	for (int i = 0; i < len; i++) if (body[i].x == nx && body[i].y == ny) { over = 1; return; }
	if (nx == fx && ny == fy && len < MAXCELLS) { len++; score++; food(); }
	for (int i = len - 1; i > 0; i--) body[i] = body[i - 1];
	body[0].x = nx; body[0].y = ny;
}

static void draw(void)
{
	char sc[32];
	nzk_begin();
	snprintf(sc, sizeof(sc), "score %d", score);
	nzk_title("Snake", sc);
	nzui_rect(fx * CELL + 2, FIELD_Y + fy * CELL + 2, CELL - 4, CELL - 4, NZK_RED);
	for (int i = 0; i < len; i++)
		nzui_rect(body[i].x * CELL + 1, FIELD_Y + body[i].y * CELL + 1, CELL - 2, CELL - 2, i ? NZK_GREEN : NZK_HI);
	if (over) nzk_text((nzui_w - 9 * nzui_cw) / 2, FIELD_Y + GH * CELL / 2 - nzui_ch / 2, NZK_TEXT, NZK_COLS, "Game over");
	nzk_footer(over ? "Enter:again  Q:leave" : paused ? "P:go on  Q:leave" : "arrows/WASD:steer  P:pause  Q:leave");
	nzk_end();
}

int main(void)
{
	struct nzui_event ev; int r;
	if (nzui_init("snake")) { fprintf(stderr, "snake: no display\n"); return 1; }
	nzk_idle_allow(0);                            /* the screen stays on while playing */
	srand((unsigned)time(NULL)); reset(); draw();
	while ((r = nzk_wait(&ev, 120)) >= 0) {
		if (r == 1 && ev.value == 1) {
			switch (ev.key) {
			case KEY_UP: case KEY_W: if (!dy) { dx = 0; dy = -1; } break;
			case KEY_DOWN: case KEY_S: if (!dy) { dx = 0; dy = 1; } break;
			case KEY_LEFT: case KEY_A: if (!dx) { dx = -1; dy = 0; } break;
			case KEY_RIGHT: case KEY_D: if (!dx) { dx = 1; dy = 0; } break;
			case KEY_P: if (!over) paused = !paused; break;
			case KEY_ENTER: if (over) reset(); break;
			case KEY_Q: case KEY_ESC: if (nzk_leave(ev.key)) { nzui_quit(); return 0; } break;
			}
		}
		if (r == 0 && !paused && !over) step();
		draw();
	}
	nzui_quit();
	return 0;
}
