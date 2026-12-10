# Test image next-dev12 (2026-11-25): video memory

**Emulator-tested only.** What the firmware does with the video memory setting cannot be
seen in the emulator; that part is the hardware test.

Files: `nimblezero-dev12.nzu` (update file), `nimblezero-next-dev12.img.xz` (image;
flashing erases the card). Version `v0.1.0-55-g1629547`.

New:

- **Video memory is 64 MB by default** (was 32). The media player's hardware video
  decoding needs it.
- **Options > Video memory**: 32, 64 or 128 MB. The choice is kept on the data partition
  and survives system updates. It changes at the next restart; until then the row shows
  "(restart)". From the command line: `sudo nz-admin set video-memory 64`.
- The `config.txt` on the first partition now says at its top that changing it has no
  effect. Each system slot starts with the `config.txt` on its own partition (2 or 3),
  and a system update replaces that file.
- Package repository (no image needed): nz-lib-libogg and nz-lib-libvorbis 0.2.2, see
  `NEXT-DEV11-TEST.md`, section 4.

## 1. Update

    scp -O nimblezero-dev12.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev12.nzu
    sudo nz-admin system restart

Or online with the PC as the server, as in `NEXT-DEV9-TEST.md` section 2 (folder with
`index` and `nimblezero-dev12.nzu`).

A manual `gpu_mem` change in the old slot does not matter: the update writes a new
`config.txt` into the other slot.

## 2. What to check

1. `sudo nz-admin status | grep video` should show

       video-memory=64
       video-memory-active=64

   `video-memory-active` is worked out from the memory the firmware left to Linux. **Not
   seen on hardware yet**: if the line is missing or shows another number, send it
   together with `free -m`.
2. The media player plays a video with hardware decoding.
3. Options > Video memory: choose 128 MB, "Later". The row shows "128 MB (restart)".
   Restart: `video-memory-active=128`, and `free -m` shows about 64 MB less in total.
   Then set it back to 64.
4. Optional: with 128 MB chosen, install the update file again
   (`sudo nz-admin system install ...`, restart). The setting is still 128 afterwards.

## 3. Things to know

- 16 MB is not offered: the firmware would then look for a cut-down start file that is
  not on the card, and the device would not start.
- A flash resets the choice (a flash erases the card, as decided).
- Other `config.txt` lines are not kept across updates yet. More settings in Options and
  a file for the user's own lines are noted for a future version
  (`NEXT-VERSION-PLAN.md`, "Firmware settings").
- Only values the firmware is expected to start with are offered. A change of this
  setting has no automatic way back the way a system update has; the first partition's
  emergency copy never contains the choice.
- Still open from earlier: Wi-Fi, apps and sound on dev11's content; online update
  (dev9); cold start and way back (dev8).
