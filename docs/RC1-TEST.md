# Release candidate v0.2.0-rc1 (2026-12-08)

**Emulator-tested only.** Everything since v0.1.0, built the way v0.2.0 will be built: base
image plus package set 0.2, nothing preinstalled. Version `v0.2.0-rc1`, SERIAL 238.

Files: `nimblezero-v0.2.0-rc1.img.xz` (image; flashing erases the card),
`nimblezero-v0.2.0-rc1.nzu` (update file, from dev38 or any slot image),
`rc1-server/index` (index for the update test), `SHA256SUMS.txt`.

## What is new since dev38

- PR #2 (Store cache files readable by user zero) and PR #3 (the apt-get stand-in handles
  versioned Provides and `<`/`>`) are in; the Store is 0.2.8.
- Bluetooth: `btmon` is in nz-bluez 0.2.2 (published); the pairing log keeps a btmon trace.
- nz-python3-dbus 0.2.2 and nz-python3-picamera2 0.2.2 published (no stray byte-code caches).
- NimbleZero-apps rebuilt with the current SDK: NimbleCommander 0.3.1, Text Editor, Image
  Viewer and NimbleTerm 0.2.1 (new title bar icons, orange Bluetooth when audio is
  connected).
- Docs for v0.2.0: README, release notes, known issues, bug list.
- Licence records for python-prctl and python-videodev2 (no change to the image's files).

## Emulator results (`docs/results/v0.2.0-rc1/`)

18 scripts run so far. All pass except what needs M5Stack's runtime libraries
(lifecycle, 63/72: expected for the base image) and the two scripts written for
v0.1.0's base (release, sound-service), which need a rewrite. `check-image.py` 98/98,
licence check 11/11. Still to run before v0.2.0 (release checklist, section 5):
store-versions, packages, opt-remove, moved-1/2, upgrade, pipewire-boot2,
volume-noservice, display, launcher-input, phase2/3, m5-app-install, m5-iptv, the data
partition scripts and `qemu-slots.py`.

## What to check on the device

1. Flash `nimblezero-v0.2.0-rc1.img.xz` to the test card (or update from dev38 with the
   .nzu). First start: password, time zone; the launcher shows 7 entries.
2. Options > General > About: version `v0.2.0-rc1`.
3. Store: Dependencies and NimbleZero apps lists load; install Media Player and play a
   file; install picamera2 and run `asciicam --source picam` (B33).
4. Store > Updates after installing a few things: nothing offered that is already current.
5. Wi-Fi on/off switch, Bluetooth on, a keyboard, a speaker (with Wi-Fi off, B30).
6. Camera app, Text Editor, NimbleCommander, NimbleTerm, Image Viewer start; title bar
   icons.
7. Screenshot (Fn+J) in two apps, one of them Media Player.
8. Keep the card as it is after the checks: v0.2.0 will be offered to it as an online
   update (Options > General > System update).

## Owner's results (2026-12-09/10, the device, v0.2.0-rc1)

- All checks pass except Bluetooth audio: pairing and playing are still unreliable, also
  with Wi-Fi off (sometimes no connection, sometimes connected but silent). Added to B30;
  ships as a known issue, no fix for v0.2.0.
- Store update of the four apps: every one "left out: it needs libc6" (B36). Fixed in
  Store 0.2.9 for v0.2.0; on the RC the apps installed one by one from the Store.
