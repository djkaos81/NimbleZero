# Test image next-dev24 (2026-11-28): screens on the kit, nimblezero.local, time zone

**Emulator-tested only.** Replaces dev23; contains everything of dev12 to dev23.
Version `v0.1.0-110-g4577d77`. Package set 0.2: `nz-lib-portaudio` 0.2.2 and
`nz-snake` 0.2.3 published on 2026-11-28; everything else as before.

Files: `nimblezero-dev24.nzu` (update file), `nimblezero-next-dev24.img.xz` (image;
flashing erases the card), `dev24-server/index` (for the online update test).

## What changed (owner's decisions of 2026-11-28 on the review)

- **The last console screens are on the kit** (title bar, lists, footer, the same keys
  as everywhere else):
  - Wi-Fi setup: a menu (Choose a network / Reconnect / Forget), the scan with a
    progress bar, networks listed as strong/good/fair/weak, "Other network..." for a
    hidden one, the passphrase as `*`, connecting with a progress bar, Forget asks first.
  - Options: Password (typed as `*`, current one first), About (a list: address,
    `nimblezero.local`, battery, versions), Erase all data (a confirm, then type ERASE),
    System update (download with a progress bar), Video memory, Launcher.
  - First start: "Set a password" or Skip, the password twice, then the **time zone**
    (region, then zone; Esc keeps UTC).
  - Diagnostics: tabs Status / Hardware / Keys / Display / Log. On the Keys tab every key
    is a test; Esc goes back to Status, Q or Esc twice leaves.
  - Snake.
- **Font test is no longer in the launcher** (`nz-fonttest` still runs from a shell).
- **The device answers to `nimblezero.local`** (mDNS, `mdnsd`): `ssh zero@nimblezero.local`
  from a PC on the same network. It announces only the name, no services. Not testable
  in the emulator.
- Services shows `nimblezero.local` when the device has no address yet.
- Security: `nz-admin set-password --first` could replace an existing password without
  asking for it (zero may run nz-admin without sudo's password); it now always asks.
- Store set: `nz-lib-portaudio` 0.2.1 could not be installed (dpkg refused its Provides
  version); 0.2.2 fixes it.
- Kit and SDK (pushed): `nzk_secret` (password field); `nz-pick --input` and `--secret`
  for scripts; Snake example on the kit.

## Emulator results (`docs/results/next-dev24/`)

All on the delivered image:

- `tests/compat/kit-screens.script` 40/40: mdnsd runs, Font test hidden, Options >
  About / Password (current one asked; too short refused on the screen) / Erase (asks
  first), the Wi-Fi app against a stand-in for `wpa_cli` (menu, networks, passphrase as
  `*`, result), Diagnostics tabs. The first start with the password typed on the
  keyboard and the time zone list is in every run.
- `screenshot.script` 40/40, `sftp.script` 36/36, `pipewire.script` 34/34.
- Fixed in the tests during these runs: `sftp.script` used `set-password --first` to
  replace the password, which dev24 no longer allows (B22); the Options steps in
  `kit-screens.script` now page to the last row instead of counting 13 key presses (the
  emulated keyboard lost three of them in one run).
- Not testable in the emulator: `nimblezero.local` (no multicast on QEMU's network;
  mdnsd logs "Network is unreachable"), a real access point, the battery.

## What to check on the device

1. Update from dev23 with `nimblezero-dev24.nzu`. The launcher has no Font test;
   Services is the 6th entry.
2. **Wi-Fi app**: Choose a network: the progress bar while scanning, the list, the
   passphrase as `*`, the progress bar while connecting, the result. Then Forget (asks
   first) and Reconnect. Try "Other network..." with a hidden network if you have one.
3. **From a PC on the same Wi-Fi**: `ping nimblezero.local`, `ssh zero@nimblezero.local`
   (with SSH on). Windows needs Bonjour or Windows 10 1803+; Linux needs avahi/nss-mdns.
   Note if the name answers late after Wi-Fi connects.
4. **Options**: About (address and name), Password (wrong current one → message; short
   one → message), System update > check online, Erase all data: only to the confirm and
   the ERASE prompt, then Esc.
5. **Diagnostics**: each tab; the Keys tab shows every key including Fn combinations;
   Esc on Keys goes back, Q leaves.
6. **First start with the time zone**: flash the image on the test card (or Options >
   Erase all data), set a password, choose a time zone; afterwards the clock shows local
   time once network time has run.
7. Snake: Q and Esc leave; the score is in the title bar.
8. From dev23's list, if not done yet: Fn+J screenshots; Bluetooth; SSH/SFTP from a PC.
