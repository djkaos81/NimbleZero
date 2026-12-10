# Test image next-dev7 (2026-11-22): the end of the card

`images/nimblezero-next-dev7.img.xz`, package set `0.2.0~dev3` (as dev5/dev6).
**Emulator-tested only.** Includes everything of dev6 (one system volume, Store version
fix).

## What was wrong

After each reflash the installed apps were gone or the package layer was damaged. Cause,
reproduced in the emulator with a card of realistic size: the filesystem keeps the
package layer's directories and the Store's cache in the last megabytes of the data
partition, the partition reached the end of the card, and the end of the card is cleared
when an image is written with balenaEtcher. (That the clearing is done by the flashing
program is an inference: the damage is at the end of the card and appears with every
reflash; clearing the end of a test card by hand gives the same damage.)

## What dev7 does

- The data partition ends 64 MiB before the end of the card.
- An existing data partition is moved out of that area once, at the first start:
  "Rearranging storage (once). Do not switch off..." (about 20 s in the emulator).
- After an image was written, the data partition is always checked in full
  ("Checking storage...", a few seconds).
- A package layer whose directories cannot even be created is reported and left out
  (it was silently skipped before).

## Test

1. Flash dev7 over the current card. First start: the "Rearranging storage" line, then
   the launcher; settings still there.
2. Install a few apps (a sound service, Media Player, Snake).
3. **Flash dev7 again with balenaEtcher, the same way as always.** Start: "Keeping your
   data...", "Checking storage...". The apps must still be there and work.
4. Over SSH or in the Terminal after step 3:

       cat /run/nz/packages-state; cat /run/nz/data-format.log; tail -3 /run/nz/data-fsck.log

   Expected: `on`, "kept", a line ending in "clean" or a file count, "exit 0".

If step 3 still loses apps, the cleared area is larger than 64 MiB; send the output of
step 4 in that case.
