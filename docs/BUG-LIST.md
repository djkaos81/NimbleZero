# Bug list

Evidence tags: **hw:unit1** = reported by the owner on the one tested unit; **emu** = QEMU
raspi3b only (not hardware evidence). History and details: `KNOWN-ISSUES.md`.
Commands were renamed from `cz-*` to `nz-*` in rc8; older reports used the `cz-` names.

## Open

| # | Severity | Bug | Evidence | Status |
|---|---|---|---|---|
| B3 | medium | AdvanceWebUI (M5 app index) downloads but does not start. | hw:unit1 (rc7) | open; cause unknown. Since rc8 a graphical app's output is in `/tmp/nz-app.log` when started from the NimbleZero launcher: start it there and read that file. |
| B7 | low | Vendor audio driver logs `failed to set PGAL/PGAR Select` at load. Speaker and microphone work. | hw:unit1 | open; cosmetic unless a routing problem appears. |
| B8 | low (emulator only so far) | M5 launcher segfaults intermittently when entering some pages; timing-dependent. Not seen on hardware. | emu | open; not root-caused. |
| B9 | low | 55 of the 101 apps of the M5 app index cannot be installed (rc10; rc9: 69, rc8: 83). They need CJK fonts, pygame, systemd, a Wayland desktop, PipeWire, NetworkManager, BlueZ, Node.js or other Debian packages. The Store lists them with what is missing. | emu (rc10, index copy of 2026-11-19) | open; an add-on repository is planned for a future version. |
| B11 | medium | SDL2 has no display driver in this image, so an index app that opens an SDL window (for example `tic80-c0`, which asks for KMS/DRM) installs but cannot show anything. The Store lists it as installable. | emu (rc10: SDL2 reports the video drivers `dummy` and `evdev` only) | open. Needs the GPU stack (Mesa with GBM/EGL) or a framebuffer bridge; not small. |
| B13 | low | `fontpreview` (index app) installs, then exits with code 1 at start. Its own log: "Noto CJK UI fonts are missing or unreadable". It needs the Noto CJK fonts for its interface but does not declare them as a dependency, so the Store lists it as installable. | hw:unit1 (exit code 1); emu (same exit code, log read) | open. Goes away with CJK fonts, which are planned for a future version (owner decision). Until then the Store could carry a short list of apps known not to start. |
| B14 | medium | Recorder (official M5 app): recording appears to work and a file is saved, but it cannot be played back. | hw:unit1 | open; cause unknown, details requested (what happens on playback, size of the saved file, `/tmp/nz-app.log`). Not reproducible in the emulator (no sound card). |
| B15 | low | Cardputer TV: sound lags the picture more than on the stock firmware (where it also lags, at a much lower frame rate). | hw:unit1 | open; owner attributes it to the app for now. Not investigated. |

## Fixed after v0.1.0

| # | Bug | Fix | Verified |
|---|---|---|---|
| B10 | "Network info" runs as the normal user and cannot query the Wi-Fi daemon, so its Wi-Fi section says "not running". | It reads the link with `iw`, which needs no privileges: SSID, frequency, signal and rate, or "not connected" / "Wi-Fi not started". | hw: a Cardputer Zero running v0.1.0 (not one of the project's units). |
| B16 | A `wifi.conf` written by hand from `wifi.conf.example` has no `ctrl_interface` line, so `wpa_supplicant` started without a control socket and the Wi-Fi app showed "not connected" while `wlan0` was associated and had an address. | `S45nz-net` adds the line when it is missing. | hw: same device; after a reboot with such a file, `wpa_cli` reports `COMPLETED` and the Wi-Fi app shows the network. |
| B17 | The Store menu showed "index from" with no date, and "Permission denied" above it: `nz-store-backend` runs as root with umask 077, so the file that records when the index was refreshed (`/data/cache/nz-store/refreshed`) was created readable by root only, and the menu runs as the normal user. | The backend makes that file readable by everyone (mode 644) when it writes it. | hw: a Cardputer Zero running v0.1.0; after a refresh the menu shows "index from 2026-11-23 05:01". |
| B18 | The Store listed apps such as `coinflip` as installable, but installing them failed with "unmet dependencies (not provided by this firmware): libpng16-16", although the image's `libpng16-16t64` provides that name. In the `apt-get` shim, `dpkg-query` answers "not-installed" with exit status 0 for a name it has only seen in another package's Depends, so the Provides check was never reached; that check also missed a package that provides a single name, and read `+` and `.` in names as regex characters. | The shim checks Provides whenever the name is not installed itself (or is installed at a version that does not satisfy), and compares names whole. A versioned dependency is met only by a versioned Provides that satisfies it (Debian Policy 7.5), as dpkg does. New lifecycle tests T6 (a package that depends only on provided names), T6b and T6c (versioned dependencies on provided names). | hw: a Cardputer Zero running v0.1.0; T6, T6b and T6c pass; the Store installs and removes `coinflip`; a nonexistent dependency is still refused (T5). |

## Fixed in rc11, waiting for a hardware test

| # | Bug | Fix | Verified |
|---|---|---|---|
| B12 | **PulseAudio refused every program** ("Access denied"; Cardputer TV: `PulseAudio outdev ... Context failed`, `Could not write header`). The sound service runs system-wide and only accepts members of the group `pulse-access`; `zero` and `root` were not in it. The rc8-rc10 release test started a private second service by hand and so never tested the real path. | `zero` and `root` are in `pulse-access`; clients no longer start a second service; the release test now uses the system service as both users and plays through ffmpeg with the app's arguments. On an rc10 card: `sudo nz-rw sed -i 's/^\(pulse-access:x:[0-9]*:pulse\)$/\1,zero,root/' /etc/group`. | hw:unit1 report of the failure (rc10); fix: emu, and hw:unit1 with rc11 (2026-11-19: "cardputer tv works now", sound heard, `pactl` shows PulseAudio in use). |

## Fixed in rc8, waiting for a hardware test

| # | Bug | Fix | Verified |
|---|---|---|---|
| B1 | **Card stopped booting** after removing or upgrading a running program and then using the POWER switch (`Orphan file not empty on read-only fs`, kernel panic). Seen after `dpkg -r applaunch` on rc7. | (1) After a package operation, programs still running from replaced or removed files are restarted or closed, so the system partition is read-only again at once. (2) The system partition is created without ext4's `orphan_file` feature, so even a forced read-only with a deleted file still open no longer blocks the next start. | emu: reproduced on rc7 with a deterministic test (kernel panic at the next boot); the same test on the rc7 image with only `orphan_file` removed boots; rc8 passes tests B1-B5 of `release.script` and boots afterwards (`second-boot.script`). hw:unit1 with rc11 (2026-11-19): M5 launcher removed with `dpkg` from the terminal on the device, POWER switch used, device started again. |
| B2 | System partition stayed writable after a package operation while a program held deleted files. | Same as B1 (1); a program that cannot be closed (the caller itself) is named in the message and the kernel log. | emu |
| B4 | With the M5 launcher installed, the diagnostic screen was drawn on top at boot. | No diagnostic at start. | emu |
| B5 | USB serial gadget loaded although a PC detects nothing (port is charge-only by its label). | Gadget and its console removed. | emu |
| B6 | No camera capture tool. | `v4l2-ctl` (v4l-utils) and ffmpeg are in the image. A camera app comes in the next version. | emu: programs present; no camera in the emulator. |

## To-do list (not bugs)

- Local time: on hardware (rc10) the clock is set from the network and showed UTC because
  no zone had been chosen (the owner had not noticed Options > Time zone). Still to
  confirm on hardware: after choosing a zone, the launcher's clock follows it. Consider
  asking for the zone at first boot.
- Display (see `DISPLAY.md`): solved on hw:unit1 with rc10 + test kit (61.8 frames/s, no
  tearing; the unexplained 7-8 ms per frame was the read-back from the write-combined
  picture buffer) and built into rc11. Still to do: the
  no-sync fallback (never run on hardware); unit 3; long runs, heat and battery
  consumption with the faster panel link; GPU/GLES for apps (bug B11) is separate.
- Emulator test bed: the emulated SD controller stalls on single-sector reads of the FAT
  partition after start-up, and the emulated keyboard loses key presses now and then.
  Both are worked around in the tests, not solved.

- Clean rebuild from the tagged source on the owner's PC.
- Boot log off by default (it stays on in the first release; Options switches it).
- Battery / idle measurement on stock firmware and on this OS (`measure.sh`).
- Camera app and Bluetooth: next version.
- Test the third unit and a second card (unit 2, a Lite, ran rc11 on 2026-11-19).
- `compat_systemd` is still the rc1 build.
