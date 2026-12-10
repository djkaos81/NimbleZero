# Test image next-dev18 (2026-11-27): Unicode text on all screens

**Emulator-tested only.** Replaces dev17; contains everything of dev12 to dev17.
Version `v0.1.0-77-g70dbff0`.

Files: `nimblezero-dev18.nzu` (update file), `nimblezero-next-dev18.img.xz` (image;
flashing erases the card), `dev18-server/index` (for the online update test).

## What changed

- **One system font for every screen** (owner's choice from the dev17 font test):
  *NimbleZero Sans 8* (the 8x8 sans, converted from Press Start 2P) for Latin with
  accents, Greek and Cyrillic, *Fusion Pixel 8px* for Chinese, Japanese and Korean.
  The launcher, Options, Services, Store and System update all draw with it. ASCII text
  looks different from dev17 (sans-serif instead of font8x8).
- **All text is UTF-8.** App names, summaries, Store descriptions, Wi-Fi names and time
  zones show accented letters, Greek, Cyrillic and CJK instead of `?`. Long lines of text
  in the Store's details are wrapped by character, not by byte.
- **Options > East Asian text**: Japanese (default), Chinese (Simplified), Chinese
  (Traditional), Korean. It picks how shared Han characters are drawn. Any text that
  contains kana is always drawn in the Japanese form. Takes effect on the next screen.
- **Key symbols (draft)**: Font test, last page (C four times). Footers do not use them
  yet.
- Everything is measured from the font's cell, so a larger system font can come later
  without new layout code (style guide, section Text).
- Store 0.2.2 (system copy).

## Emulator results

- `tests/compat/east-asian-text.script`: 30/30. Font installed and readable by zero,
  default Japanese, the Options row and its four choices, Simplified Chinese saved and
  world-readable, a bad value refused, the key-symbol page.
- `tests/compat/store-list.script` with the M5Stack list of 2026-11-23: 33/33.
- nz-pick in the desktop simulator: a long text row wrapped onto three rows, rows still
  numbered by input line (chosen row 4 after the wrapped text).

## What to check on the device

1. **Launcher**: names and grey comments in the new font; nothing cut off oddly; the
   battery and clock in the title bar where they were.
2. **Store**, M5Stack tab: the entries with Chinese text (e.g. their summaries) show
   characters, not `?`. Open one with a long description: it wraps at word ends.
3. **Options > East Asian text**: switch to Chinese (Simplified) and back to Japanese;
   look at the same Chinese entry in the Store each time (some characters change shape).
4. **Font test**, page 5: are the key symbols readable? Which ones would you change?
   Would you like footers like `↵:open  ⇥:section  ⎋:back` instead of the words?
5. Any screen that now looks wrong (text overlapping a bar, a line too long).
