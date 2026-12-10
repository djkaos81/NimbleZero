# Test image next-dev17 (2026-11-27): font test

**Emulator-tested only.** Replaces dev16; contains everything of dev12 to dev16 and one
new launcher entry, **Font test**. Nothing else changed.

Files: `nimblezero-dev17.nzu` (update file), `nimblezero-next-dev17.img.xz` (image;
flashing erases the card). Version `v0.1.0-70-g1cbe250`.

## Why

Owner decisions of 2026-11-26/27: native apps should display Chinese, Japanese and
Korean text (display only, no translation or typing). CJK characters come from
**Fusion Pixel 8px** (OFL). Latin, Greek and Cyrillic must not mix serif and sans-serif:
today's font (font8x8) is serif-like, Fusion Pixel is sans-serif, and proportional
fonts are ruled out because NimbleCommander, the editor and the terminal work on a
character grid. The candidates are compared on the real screen before anything changes.

## The font test

Every text on its screens, title and footer included, is drawn in the font under test,
with Fusion Pixel for CJK characters.

| Tab | Font | Latin letter | Columns | Licence |
|---|---|---|---|---|
| 6x9 | misc-fixed 6x9 (recommended) | 6 px wide, 9 tall | 53 | public domain |
| 5x8 | misc-fixed 5x8 | 5 px wide | 64 | public domain |
| 8x8 sans | converted from Press Start 2P | 8 px | 40 | OFL 1.1 |
| Today | font8x8 (Latin only, for comparison) | 8 px | 40 | public domain |

Pages (Z / C): 1 a Store list with the summary line, 2 two file panes with a key bar
(NimbleCommander's layout), 3 Latin, accented letters, Greek and Cyrillic, 4 CJK text,
arrows, box drawing and symbols.

Keys: **Tab** next font, **Z / C** page, **V** the form of the CJK characters
(Japanese, Simplified Chinese, Traditional Chinese, Korean; shown at the top right),
**Esc** back to the launcher.

## What to judge

1. Which Latin font reads best at arm's length, in white, in the grey hint lines and in
   the yellow selected row.
2. Whether Latin and CJK text look like one design side by side (pages 1, 2, 4).
3. Whether the CJK characters at 8 pixels are readable enough; and which CJK form
   should be the default (V).
4. Anything that looks broken: missing characters show as `?`.

Only the characters of the sample text are in this test (a few hundred). The chosen
fonts are converted completely afterwards.

Emulator: `tests/compat/fonttest.script`, 26 of 26; screenshots in
`docs/results/next-dev17`.

## Result on hardware (owner, 2026-11-27)

The **8x8 sans** reads best ("definitely the way to go").
