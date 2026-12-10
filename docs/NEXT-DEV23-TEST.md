# Test image next-dev23 (2026-11-28): screenshot key, review fixes

**Emulator-tested only.** Replaces dev22; contains everything of dev12 to dev22.
Version `v0.1.0-106-gdd2b063`. Package set 0.2 is unchanged (as published 2026-11-28).

Files: `nimblezero-dev23.nzu` (update file), `nimblezero-next-dev23.img.xz` (image;
flashing erases the card), `dev23-server/index` (for the online update test).

## What changed

- **Screenshot key: Print Screen = Fn+J** (the key the Cardputer's Fn layer sends as
  SysRq/PrtSc; a USB keyboard's PrtSc works too). In the launcher and in any app started
  from it. The picture goes to `/home/zero/Screenshots/screenshot-<date>-<time>.png`
  (PNG, 320x170); the backlight blinks once; back in the launcher the footer names the
  file. Over SSH: `nz-screenshot [FILE]`. Not in the picture: video the media player
  decodes on the GPU (it is shown on a separate hardware layer).
- Wi-Fi app: a saved network keeps the Wi-Fi country; a name typed by hand is tried as a
  hidden network.
- Services and Options > About show the address of USB Ethernet too.
- Options: Brightness, Screen off and Volume open on the current value.
- Launcher: Z/C page by the rows on the screen; Tab no longer pages; a message in the
  footer goes away with the next key.
- Store: the update log is `/data/cache/nz-store/upgrade.log`; installing a package with
  a service no longer waits for a sound server unless it is one.
- Contribution merged: Network info reads the Wi-Fi link without root (B10); a
  hand-written `wifi.conf` gets the line the Wi-Fi app needs (B16); `wifi.conf.example`
  has it.
- Security: the kernel's protection against links in /tmp is on.
- Release checklist (`docs/RELEASE-CHECKLIST.md`) and review report
  (`docs/REVIEW-2026-11-28.md`).

## Emulator results (`docs/results/next-dev23/`)

- `tests/compat/screenshot.script`: 36/36 on the delivered image. The key saves a PNG
  in the launcher and while Services runs; the files are 320x170 RGB and were decoded
  on the host (the Services screen is in the results); Options > Brightness opens on 70 %.
- `pipewire.script` 34/34 on the same code (the last build added documents only);
  `sftp.script` 32/32 on the build before, whose only difference was the stricter /tmp
  setting that was taken back.
- Found and fixed during these runs: the key ended the launcher (the console turned it
  into Ctrl+\); one /tmp protection stopped PipeWire's start script.

## What to check on the device

1. Update from dev22 with `nimblezero-dev23.nzu`.
2. **Fn+J** in the launcher: the backlight blinks, the footer says `saved screenshot-...`.
   Then in an app (Store, Options, an M5Stack app): blink; afterwards copy the files from
   `/home/zero/Screenshots/` with SFTP and look at them. Does Fn+J show a legend on the
   keyboard, and does anything else happen when it is pressed?
3. Wi-Fi app: choose a network again; afterwards Options > Wi-Fi country still shows the
   country, and Network info shows the link.
4. Options > Brightness / Volume: the list opens on the current value.
5. From dev22's list, if not done yet: Bluetooth (Store > BlueZ, Services > Bluetooth,
   `bluetoothctl show`), SSH/SFTP/scp from a PC.
