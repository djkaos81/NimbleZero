# Test image next-dev36 (2026-12-01): screenshots in Media Player

**Emulator-tested only; the part that matters here cannot run in the emulator** (it has
no DRM panel device). Replaces dev35; contains everything of dev12 to dev35. Version
`v0.1.0-152-ga2b447a`. Package set 0.2: unchanged since dev35.

Files: `nimblezero-dev36.nzu` (update file), `nimblezero-next-dev36.img.xz` (image;
flashing erases the card), `dev36-server/index` (for the online update test).

## Owner's results on dev35 (2026-12-01)

- **Bluetooth audio works**: automatic switching confirmed. Playback stutters while Wi-Fi
  is connected, fine with Wi-Fi off (the radio is shared; see below).
- The screenshot key (Fn+J) works in every app tried except Media Player.

## Cause and change

Media Player shows its picture through the panel's DRM device (one buffer handed to the
panel per frame, synchronised, no tearing). While it runs, `/dev/fb0`, which the
screenshot read, is not what the panel shows: the screenshot got the picture from before.
Doom works the same way.

- Root can read the framebuffer the panel shows from the DRM device (reading another
  program's framebuffer needs root). New `nz-admin screenshot`: the screen as a PNG on
  standard output, nothing written as root. The launcher's screenshot key and
  `nz-screenshot` get the picture through `sudo nz-admin screenshot` and fall back to
  `/dev/fb0`.
- RGB565 and XRGB8888 framebuffers. Not captured, as before: a picture on a hardware plane
  of its own (none of our apps uses one today).

## Emulator results (`docs/results/next-dev36/`)

`screenshot.script` 42/42: new S1 (zero gets a PNG through sudo; in the emulator from
`/dev/fb0`, there is no DRM device), S2 (`nz-admin screenshot` takes no file name). The
existing checks (files owned by zero, key in the launcher and in an app) pass. The DRM
path is untested.

## What to check on the device

1. Update with `nimblezero-dev36.nzu`.
2. Media Player, playing a video and in its lists: Fn+J. The backlight blinks; the file in
   `~/Screenshots` shows the player (not the launcher).
3. Fn+J in the launcher and in Options still works.
4. If the picture is wrong: `sudo nz-admin screenshot > /tmp/t.png` over SSH while the
   player runs, and send `/tmp/t.png`.
