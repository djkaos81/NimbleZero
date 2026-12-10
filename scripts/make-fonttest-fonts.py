#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""make-fonttest-fonts.py - the fonts and sample text of the font test (nz-fonttest).

Reads the candidate fonts, keeps only the characters the sample text uses, and writes a
C header with one table per font: code point, advance, bitmap (rows, leftmost pixel in
the highest bit), and where the bitmap sits in a 10-pixel row (top = 0 is the row's top;
the baseline of every font is at row 7).

usage: make-fonttest-fonts.py FONTDIR OUT.h
FONTDIR holds (as downloaded 2026-11-26/27):
  6x9.bdf, 5x8.bdf            misc-fixed, Markus Kuhn's ucs-fonts (public domain)
  PressStart2P-Regular.ttf    Press Start 2P (OFL 1.1, Reserved Font Name "Press Start 2P":
                              this converted subset is not called by that name)
  fusion-pixel-8px-monospaced-{ja,zh_hans,zh_hant,ko}.bdf    Fusion Pixel 2026.07.20 (OFL 1.1)
The font8x8 table of the kit (today's font) is read from sdk/nzui/font8x8_basic.h.
"""
import os, re, sys

TEXT = {
"store": [
    ("-", "Installed"),
    ("Cardputer TV", "0.3.1"),
    ("Zero Music", "1.4.0"),
    ("-", "Can be installed (98)"),
    ("nettoolkit", "0.8.0"),
    ("天气预报", "1.2.1"),
    ("音楽プレーヤー", "2.0"),
    ("한국어 사전", "0.9"),
    ("Résumé builder", "1.0"),
    ("Ελληνικά λεξικό", "2.0"),
    ("Привет мир", "0.1"),
    ("launcherespflasher", "1.0.0"),
],
"summary": "Pocket network toolkit: ping, ARP sweep and port scan over Wi-Fi",
"left": [("/..", ""), ("/アニメ", ""), ("/K-Pop", ""), ("01 夜に駆ける.mp3", "4.2M"), ("02 Dynamite.mp3", "3.1M"),
         ("03 강남스타일.mp3", "3.8M"), ("04 Für Elise.ogg", "812K"), ("05 Сказка.flac", "21M"),
         ("06 晴天 周杰伦.mp3", "6.0M"), ("07 Ελπίδα.mp3", "2.9M"), ("08 The quick brown fox jumps.mp3", "1.1M")],
"right": [("/..", ""), ("/项目", ""), ("/設定", ""), ("readme.txt", "2K"), ("Notes über Łódź.txt", "9K"),
          ("Ελληνικά.md", "4K"), ("списки.csv", "13K"), ("電腦軟體.pdf", "1.2M"), ("메모.txt", "1K")],
"paragraph": [
    "The quick brown fox jumps over the lazy dog. 0123456789",
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz",
    "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~",
    "Français: déjà, garçon, cœur. Deutsch: Größe, Übung.",
    "Polski: zażółć gęślą jaźń. Česky: příliš žluťoučký kůň.",
    "Ελληνικά: Γειά σου κόσμε. Русский: Съешь же ещё этих мягких булок.",
    "日本語: 今日は良い天気ですね。カタカナとひらがな。",
    "中文: 我们今天去公园散步。繁體：電腦軟體。",
    "한국어: 안녕하세요, 만나서 반갑습니다.",
    "Arrows ← ↑ → ↓  Box ┌─┬─┐ │ ├─┼─┤ └─┴─┘  ° ± × ÷ € £ ©",
],
"ui": ["Font test", "Enter:open  Tab:next  Esc:back", "Help2Usr3View4Edit5Cp6Mv7Mkdir8Del9Opt",
       "Tab:font  Z/C:page  V:CJK form  Esc:back", "/home/zero/Music", "/home/zero/Documents",
       "NimbleZero", "M5Stack", "Dependencies", "List", "Files", "Text", "6x9", "5x8", "8x8 sans", "Today",
       "ja", "zh-Hans", "zh-Hant", "ko", "?", " 1/3 2/3 3/3"],
}

def chars():
    s = set()
    def add(x):
        if isinstance(x, str): s.update(x)
        else:
            for y in x: add(y)
    add(list(TEXT.values()))
    s.update(chr(c) for c in range(0x20, 0x7f))
    return sorted(ord(c) for c in s if ord(c) >= 0x20)

def bdf(path):
    g = {}; cur = None; asc = 7
    for l in open(path, encoding="utf-8", errors="replace"):
        if l.startswith("FONT_ASCENT"): asc = int(l.split()[1])
        elif l.startswith("ENCODING"): cur = int(l.split()[1])
        elif l.startswith("DWIDTH"): dw = int(l.split()[1])
        elif l.startswith("BBX"): w, h, ox, oy = map(int, l.split()[1:])
        elif l.startswith("BITMAP"): rows = []
        elif l.startswith("ENDCHAR"):
            if cur is not None and cur >= 0:
                bits = [int(r, 16) >> (len(r) * 4 - 8) if len(r) * 4 >= 8 else int(r, 16) << (8 - len(r) * 4) for r in rows]
                bits = [(b >> ox) if ox >= 0 else (b << -ox) & 0xff for b in bits]     # shift to the cell's left edge
                g[cur] = (dw, asc - (h + oy), bits)
            cur = None
        elif cur is not None and re.fullmatch(r"[0-9A-Fa-f]+\n", l): rows.append(l.strip())
    return g

def ttf8(path, cps):
    from PIL import Image, ImageDraw, ImageFont
    from fontTools.ttLib import TTFont
    f = ImageFont.truetype(path, 8); cm = TTFont(path).getBestCmap(); g = {}
    for c in cps:
        if c not in cm: continue
        im = Image.new("1", (8, 8), 0); ImageDraw.Draw(im).text((0, 0), chr(c), font=f, fill=1); p = im.load()
        g[c] = (8, 0, [sum(1 << (7 - x) for x in range(8) if p[x, y]) for y in range(8)])
    return g

def font8x8(path):
    src = open(path).read()
    rows = re.findall(r"\{\s*((?:0x[0-9A-Fa-f]{2},\s*){7}0x[0-9A-Fa-f]{2})\s*\}", src)[:128]
    rev = lambda b: int(f"{b:08b}"[::-1], 2)          # font8x8: leftmost pixel in the lowest bit
    return {i: (8, 0, [rev(int(x, 16)) for x in r.replace(" ", "").split(",")]) for i, r in enumerate(rows) if i >= 0x20}

def emit(out, name, g, cps):
    keep = [c for c in cps if c in g]
    out.write(f"static const struct ft_glyph {name}[] = {{\n")
    for c in keep:
        dw, top, bits = g[c]
        out.write(f"\t{{0x{c:05x}, {dw}, {top}, {len(bits)}, {{{', '.join(f'0x{b:02x}' for b in bits)}}}}},\n")
    out.write(f"}};\nstatic const int {name}_n = {len(keep)};\n\n")

def cstr(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

def main():
    d, outp = sys.argv[1], sys.argv[2]
    here = os.path.dirname(os.path.abspath(__file__))
    cps = chars()
    with open(outp, "w") as out:
        out.write("/* Generated by scripts/make-fonttest-fonts.py - do not edit.  Fonts and licences:\n"
                  " * fonttest/README.  Only the characters of the sample text are included. */\n"
                  "struct ft_glyph { unsigned cp; signed char adv, top, h; unsigned char bits[12]; };\n\n")
        emit(out, "ft_6x9", bdf(os.path.join(d, "6x9.bdf")), cps)
        emit(out, "ft_5x8", bdf(os.path.join(d, "5x8.bdf")), cps)
        emit(out, "ft_sans8", ttf8(os.path.join(d, "PressStart2P-Regular.ttf"), cps), cps)
        emit(out, "ft_today", font8x8(os.path.join(here, "..", "sdk", "nzui", "font8x8_basic.h")), cps)
        for v in ("ja", "zh_hans", "zh_hant", "ko"):
            emit(out, "ft_fusion_" + v, bdf(os.path.join(d, f"fusion-pixel-8px-monospaced-{v}.bdf")), cps)
        out.write("static const char *const ft_store[][2] = {\n" + "".join(f"\t{{{cstr(a)}, {cstr(b)}}},\n" for a, b in TEXT["store"]) + "};\n")
        out.write(f"static const char *const ft_summary = {cstr(TEXT['summary'])};\n")
        for k in ("left", "right"):
            out.write(f"static const char *const ft_{k}[][2] = {{\n" + "".join(f"\t{{{cstr(a)}, {cstr(b)}}},\n" for a, b in TEXT[k]) + "};\n")
        out.write("static const char *const ft_paragraph[] = {\n" + "".join(f"\t{cstr(s)},\n" for s in TEXT["paragraph"]) + "};\n")

if __name__ == "__main__":
    main()
