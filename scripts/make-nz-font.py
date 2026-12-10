#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""make-nz-font.py - builds a NimbleZero system font file (.nzf) from BDF fonts.

Python standard library only (it runs during the Buildroot build).

usage: make-nz-font.py OUT.nzf --base BASE.bdf [--keys KEYS.txt]
                       --cjk ja=JA.bdf [--cjk zh-hans=F.bdf ...] [--ascii-header OUT.h]

  --base   the font for everything that is not Chinese, Japanese or Korean (Latin,
           Greek, Cyrillic, symbols); its FONT_ASCENT + FONT_DESCENT and its widest
           glyph give the cell: all text of the system is laid out on that grid
  --keys   key symbols drawn as text (see nimblezero-keys-8.txt); they replace any glyph
           of the base font with the same code point
  --cjk    one form of the CJK font each.  The first one is complete; the others are
           stored only where their glyph differs from the first ("override" tables)
  --ascii-header  also write the base font's ASCII glyphs as a C header (the fallback
           built into nzui.h when no font file can be read)

File format (little-endian), read by nzui.h:
  0   "NZF1"
  4   u8 cell width, u8 cell height, u8 ascent, u8 number of tables
  8   u8 widest glyph in cells, u8 bytes per bitmap row, u16 0
  12  per table: char name[8] (NUL padded), u32 count, u32 offset of the code points,
      u32 offset of the glyphs                                          (20 bytes each)
  code points: u32 each, ascending
  glyphs: u8 width in cells, then cell-height rows of "bytes per row" bytes; the
      leftmost pixel is the highest bit of the first byte.  A glyph narrower than its
      cells is centred in them.
Table names: "base", then the CJK forms in the order given ("ja", "zh-hans", "zh-hant",
"ko").  nzui.h looks a character up in base first, except Chinese, Japanese and Korean
characters, which it looks up in the selected form's override table, then in the first
CJK table, then in base.
"""
import argparse, re, struct, sys

def parse_bdf(path):
    """{cp: (dwidth, x offset, top row relative to the ascent line, [row ints], bbx width)}, ascent, descent"""
    g = {}; asc = desc = None; cur = None; rows = None
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            k = line.split()
            if not k: continue
            if k[0] == "FONT_ASCENT": asc = int(k[1])
            elif k[0] == "FONT_DESCENT": desc = int(k[1])
            elif k[0] == "STARTCHAR": cur = {"enc": -1}
            elif cur is None: continue
            elif k[0] == "ENCODING": cur["enc"] = int(k[1])
            elif k[0] == "DWIDTH": cur["dw"] = int(k[1])
            elif k[0] == "BBX": cur["bbx"] = tuple(map(int, k[1:5]))
            elif k[0] == "BITMAP": rows = []
            elif k[0] == "ENDCHAR":
                if cur["enc"] >= 0 and "bbx" in cur:
                    w, h, ox, oy = cur["bbx"]
                    bits = [int(r, 16) >> (len(r) * 4 - w) if len(r) * 4 >= w else int(r, 16) << (w - len(r) * 4) for r in rows]
                    g[cur["enc"]] = (cur.get("dw", w), ox, h + oy, bits, w)
                cur = None; rows = None
            elif rows is not None and re.fullmatch(r"[0-9A-Fa-f]+", k[0]): rows.append(k[0])
    if asc is None or desc is None: sys.exit(f"{path}: no FONT_ASCENT / FONT_DESCENT")
    return g, asc, desc

def parse_keys(path):
    """{cp: [8 row strings]} from the text format of nimblezero-keys-8.txt"""
    g = {}; cur = None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        m = re.match(r"U\+([0-9A-Fa-f]{4,6})\b", line)
        if m: cur = int(m.group(1), 16); g[cur] = []; continue
        if cur is not None and re.fullmatch(r"[.#]+", line): g[cur].append(line)
    return g

class Cell:
    def __init__(self, w, h, asc): self.w, self.h, self.asc = w, h, asc
    def place(self, dw, ox, top_above_base, bits, bw, cells):
        """a glyph as cell-height rows of a (cells * w) pixel wide bitmap (ints, bit 0 = rightmost)"""
        width = cells * self.w; shift = max(0, (width - dw) // 2); out = [0] * self.h
        y0 = self.asc - top_above_base                  # first bitmap row, from the cell's top
        for i, r in enumerate(bits):
            y = y0 + i
            if not 0 <= y < self.h: continue
            for x in range(bw):
                if r >> (bw - 1 - x) & 1:
                    px = x + ox + shift
                    if 0 <= px < width: out[y] |= 1 << (width - 1 - px)
        return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out"); ap.add_argument("--base", required=True); ap.add_argument("--keys")
    ap.add_argument("--cjk", action="append", default=[]); ap.add_argument("--ascii-header")
    a = ap.parse_args()
    base, asc, desc = parse_bdf(a.base)
    cw = max(v[0] for v in base.values()); ch = asc + desc; cell = Cell(cw, ch, asc)
    forms = []
    for spec in a.cjk:
        name, _, path = spec.partition("=")
        if not path or len(name) > 8: sys.exit(f"--cjk {spec}: want NAME=FILE.bdf")
        g, fa, fd = parse_bdf(path)
        if fa + fd > ch: print(f"{path}: {fa + fd} rows, cell has {ch}: clipped", file=sys.stderr)
        forms.append((name, g))
    def cells_of(dw): return max(1, -(-dw // cw))
    maxcells = max([1] + [cells_of(v[0]) for _, g in forms for v in g.values()])
    bpr = (maxcells * cw + 7) // 8

    def rec(cells, rows):
        width = maxcells * cw; pad = bpr * 8 - width
        return bytes([cells]) + b"".join(((r << (maxcells - cells) * cw) << pad).to_bytes(bpr, "big") for r in rows)
    def from_bdf(v):
        dw, ox, top, bits, bw = v; c = cells_of(dw)
        return c, cell.place(dw, ox, top, bits, bw, c)

    tables = []
    bt = {cp: from_bdf(v) for cp, v in base.items()}
    if a.keys:
        for cp, art in parse_keys(a.keys).items():
            if len(art) != ch or any(len(r) != cw for r in art): sys.exit(f"{a.keys}: U+{cp:04X} is not {cw}x{ch}")
            bt[cp] = (1, [int(r.replace("#", "1").replace(".", "0"), 2) for r in art])
    tables.append(("base", bt))
    first = None
    for name, g in forms:
        t = {cp: from_bdf(v) for cp, v in g.items()}
        if first is None: first = t; tables.append((name, t))
        else: tables.append((name, {cp: v for cp, v in t.items() if first.get(cp) != v}))

    hdr = struct.pack("<4sBBBBBBH", b"NZF1", cw, ch, asc, len(tables), maxcells, bpr, 0)
    off = len(hdr) + 20 * len(tables); dirs = b""; body = b""
    for name, t in tables:
        cps = sorted(t); cpb = b"".join(struct.pack("<I", c) for c in cps)
        gb = b"".join(rec(*t[c]) for c in cps)
        dirs += struct.pack("<8sIII", name.encode(), len(cps), off + len(body), off + len(body) + len(cpb))
        body += cpb + gb
    with open(a.out, "wb") as f: f.write(hdr + dirs + body)
    print(f"{a.out}: cell {cw}x{ch}, " + ", ".join(f"{n} {len(t)}" for n, t in tables) + f", {len(hdr + dirs + body)} bytes")

    if a.ascii_header:
        if cw != 8 or ch != 8: sys.exit("--ascii-header needs an 8x8 base font")
        with open(a.ascii_header, "w") as o:
            o.write("/* SPDX-License-Identifier: OFL-1.1\n"
                    " * nzui_font_ascii.h - ASCII of NimbleZero Sans 8, the text fallback of nzui.h when no\n"
                    " * font file can be read.  Generated by fonts/make-nz-font.py - do not edit.\n"
                    " * NimbleZero Sans 8 is converted from Press Start 2P: Copyright 2012 The Press Start 2P\n"
                    " * Project Authors (cody@zone38.net), SIL Open Font License 1.1 (fonts/src/\n"
                    " * OFL-nimblezero-sans.txt of the SDK).  Rows top to bottom, leftmost pixel in the\n"
                    " * highest bit; index 0 is the space (0x20). */\n"
                    "static const unsigned char nzui_font_ascii[95][8] = {\n")
            for cp in range(0x20, 0x7F):
                rows = bt.get(cp, bt.get(ord("?")))[1]
                o.write("\t{" + ", ".join(f"0x{r:02x}" for r in rows) + f"}},  /* {chr(cp) if cp != 0x5c else 'backslash'} */\n")
            o.write("};\n")

if __name__ == "__main__":
    main()
