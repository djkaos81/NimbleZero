#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""convert-ps2p-to-bdf.py - makes "NimbleZero Sans 8" (a BDF font) from Press Start 2P.

Run once by hand; its output, fonts/src/nimblezero-sans-8.bdf of the SDK, is
committed and is the source from then on (edit that file, not this script's output).
Needs Pillow and fontTools; the build itself does not.

Press Start 2P is under the SIL Open Font License 1.1 with the Reserved Font Name
"Press Start 2P".  A converted font is a Modified Version, so it gets its own name.

usage: convert-ps2p-to-bdf.py PressStart2P.ttf OUT.bdf
Every glyph of the TTF is drawn at 8 pixels (the size the font is designed for, so the
drawing is exact) into an 8x8 cell; private-use code points are left out.
"""
import sys
from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont

def main():
    src, out = sys.argv[1], sys.argv[2]
    f = ImageFont.truetype(src, 8); cmap = TTFont(src).getBestCmap()
    cps = sorted(c for c in cmap if c >= 0x20 and not (0xE000 <= c <= 0xF8FF) and c != 0x7F)
    glyphs = []
    for c in cps:
        im = Image.new("1", (8, 8), 0); ImageDraw.Draw(im).text((0, 0), chr(c), font=f, fill=1); p = im.load()
        glyphs.append((c, [sum(1 << (7 - x) for x in range(8) if p[x, y]) for y in range(8)]))
    with open(out, "w", encoding="utf-8", newline="\n") as o:
        o.write("STARTFONT 2.1\n"
                "COMMENT NimbleZero Sans 8: converted from Press Start 2P (CodeMan38) by\n"
                "COMMENT fonts/convert-ps2p-to-bdf.py.  SIL Open Font License 1.1, see OFL-nimblezero-sans.txt.\n"
                "COMMENT \"Press Start 2P\" is a Reserved Font Name of the original; this font is\n"
                "COMMENT a Modified Version and is not called by that name.\n"
                "FONT -NimbleZero-NimbleZero Sans 8-Medium-R-Normal--8-80-75-75-C-80-ISO10646-1\n"
                "SIZE 8 75 75\nFONTBOUNDINGBOX 8 8 0 -1\nSTARTPROPERTIES 6\n"
                "FAMILY_NAME \"NimbleZero Sans 8\"\n"
                "COPYRIGHT \"Copyright 2012 The Press Start 2P Project Authors (cody@zone38.net)\"\n"
                "LICENSE \"SIL Open Font License, Version 1.1\"\n"
                "FONT_ASCENT 7\nFONT_DESCENT 1\nSPACING \"C\"\nENDPROPERTIES\n"
                f"CHARS {len(glyphs)}\n")
        for c, rows in glyphs:
            o.write(f"STARTCHAR U+{c:04X}\nENCODING {c}\nSWIDTH 750 0\nDWIDTH 8 0\nBBX 8 8 0 -1\nBITMAP\n")
            o.write("".join(f"{r:02X}\n" for r in rows) + "ENDCHAR\n")
        o.write("ENDFONT\n")
    print(f"{out}: {len(glyphs)} glyphs")

if __name__ == "__main__":
    main()
