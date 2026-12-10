# Test image next-dev3 (2026-11-21)

`images/nimblezero-next-dev3.img.xz` (replaces dev2; same package set `0.2.0~dev2`, so
ffmpeg is 7.1). **Emulator-tested only.**

## Why dev3

On the device, dev2 flashed over the dev1 card started with every program failing ("Bad
message"). Five directories of the package layer on the data partition were unreadable;
the filesystem was marked "clean with errors". The same sequence in the emulator starts
normally, so the cause is something only the device has. Most likely, not proven: the
last package writes had not reached the card when the POWER switch was used.

Changed in dev3:

1. The Store hands everything to the card before it says "installed", "removed" or
   "Updated".
2. The data partition is checked at every start; a damaged one is repaired ("Checking
   storage..." / "Repairing storage..." on the screen).
3. A package layer that cannot be read is left out ("Installed software is damaged and
   was left out"), and the system starts as flashed, instead of a dead console.

## Getting the card back

Your data partition is damaged. Two ways:

- **Clean (recommended):** on `NZBOOT` create an empty file `nz-reset-data` and delete
  `nz-no-packages`; flash dev3 first. The first start formats the data partition
  (password and Wi-Fi again).
- **Let dev3 repair it:** flash dev3, delete `nz-no-packages`, start. Expected: "Checking
  storage...", then "Storage was repaired...". Packages whose files were in the damaged
  directories are then incomplete: remove and install them again in the Store (the Store
  has no "repair" button yet). I would like to know whether this path works on the real
  card, if you are willing to try it before erasing.

## Tests

1. As in `NEXT-DEV2-TEST.md`: Store sections, PulseAudio, `cardputer-zero-iptv`, Media
   Player, then the switch to PipeWire.
2. **Power switch after an install** (the suspected cause). Three times:
   - install a package in the Store (ffmpeg is a good one: large),
   - when "installed" appears, use the POWER switch at once,
   - start again and run over SSH or in the Terminal:

         cat /run/nz/packages-state; cat /run/nz/data-fsck.log | tail -3
         sudo ls -R /data/packages > /dev/null; dmesg | grep -c "EXT4-fs error"

   Expected each time: `on`, a line ending in "clean", and `0`. Anything else: send it.
3. Normal use for a while, switching off as you always do; run the two commands now and
   then.

If a start ever shows "Installed software is damaged and was left out": restart once (the
check then repairs), and send me `/run/nz/data-fsck.log` from the start after.
