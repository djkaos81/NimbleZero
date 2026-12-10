# Test image next-dev20 (2026-11-27): held keys repeat

**Emulator-tested only.** Replaces dev19; contains everything of dev12 to dev19.
Version `v0.1.0-86-gf6f491c`. Kit from NimbleZero-SDK `4e1ee98`.

Files: `nimblezero-dev20.nzu` (update file), `nimblezero-next-dev20.img.xz` (image;
flashing erases the card), `dev20-server/index` (for the online update test).

## What changed

- **The Cardputer's keyboard repeats a held key**, like a PC keyboard: after 250 ms,
  about 30 times a second. The keyboard driver always supported it; M5Stack's overlay
  did not switch it on (`keypad,autorepeat`, patch in `nz-drivers`). It applies to every
  program: our screens, the text console, nano, M5Stack apps.
- Our screens move on a held key but never confirm, change a setting or leave on one
  (a held Esc does not count as the second Esc).
- From dev19's SDK work: the keyboards are reopened only when a device comes or goes
  (`nzui_poll`), which should help apps that redraw often.

## Emulator results

- `tests/compat/east-asian-text.script`: 30/30. The emulator's USB keyboard always
  repeated, so the repeat itself can only be tested on the device. Checked in the build:
  the v5 overlay in the image contains `keypad,autorepeat`.

## What to check on the device

1. Hold Down (or X) in the launcher and in a long Store list: the selection keeps moving.
2. Hold Enter on a list: it opens once, not again and again. Hold Esc: it does not leave.
3. Type in nano or the shell: does holding a letter repeat as expected?
4. A few M5Stack apps with lists (Store's M5Stack tab; e.g. Zero Music, mod-player):
   do they now scroll too fast or skip entries when a key is held?
5. Is 250 ms / 30 per second comfortable? (Both can be changed; a setting in Options
   is possible.)
