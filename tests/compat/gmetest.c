/* plays a VGM through libgme for 1 s and prints the loudest sample and voice 0's name */
#include <gme/gme.h>
#include <stdio.h>
#include <stdlib.h>
int main(int c, char **v) {
	Music_Emu *e; static short buf[44100 * 2]; int max = 0; float lv[16 * 2];
	const char *err = gme_open_file(v[1], &e, 44100);
	if (err) { printf("open: %s\n", err); return 1; }
	if ((err = gme_start_track(e, 0))) { printf("start: %s\n", err); return 1; }
	if ((err = gme_play(e, 44100 * 2, buf))) { printf("play: %s\n", err); return 1; }
	for (int i = 0; i < 44100 * 2; i++) if (abs(buf[i]) > max) max = abs(buf[i]);
	printf("voices %d, voice 0 '%s', peak %d\n", gme_voice_count(e), gme_voice_name(e, 0), max);
	(void)lv;
	return max > 1000 ? 0 : 2;
}
