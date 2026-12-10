# Test image next-dev34 (2026-11-30): Wi-Fi switch, Bluetooth keyboards

**Emulator-tested only** (the emulator has no Wi-Fi and no Bluetooth controller).
Replaces dev33; contains everything of dev12 to dev33. Version `v0.1.0-145-gca32eb6`.
Package set 0.2: unchanged since dev33 (`nz-bluez` 0.2.2).

Files: `nimblezero-dev34.nzu` (update file), `nimblezero-next-dev34.img.xz` (image;
flashing erases the card), `dev34-server/index` (for the online update test).

## Owner's results on dev33 (2026-11-30)

- Logitech MX Mechanical Mini (Bluetooth LE): with Wi-Fi on, the link dropped with
  "connection timeout" 1 to 7 s after the passkey appeared. **With Wi-Fi disconnected it
  paired**, but the keyboard did not work.
- Wi-Fi could not be switched off without forgetting the network.
- Options > Connections showed "Wi-Fi network none" while connected.

## What changed

- **Bluetooth LE keyboards and mice**: bluetoothd passes their keys to the kernel through
  `/dev/uhid`; its module was never loaded on this system, so a paired LE keyboard could
  not type. Switching Bluetooth on (and every start with Bluetooth on, and every pairing
  and connect) now loads it.
- **LE link timeout 5 s** (kernel default 0.42 s) for new connections: Wi-Fi and
  Bluetooth share the radio of this chip; the short timeout is the likely reason links
  dropped while Wi-Fi was on. Untested on the device: with Wi-Fi on, does pairing now
  succeed?
- **Options > Connections** now has six rows:
  1. **Wi-Fi**: on/off (Enter switches). The value says "connected to NAME", "not
     connected" or "no network chosen yet". Off stops Wi-Fi and blocks its radio; the
     saved network is kept and used again when switched on, also after a restart.
  2. **Wi-Fi network**: the saved network's name (it showed "none": Options runs as the
     user `zero` and could not read the root-only file that holds the passphrase; the
     name now comes from `nz-admin status`). With Wi-Fi off it says to switch it on first.
  3. Wi-Fi country, 4. Bluetooth, 5. Bluetooth devices, 6. Bluetooth audio (as before).
- `nz-admin wifi on|off|status`; `nz-admin status` has `wifi`, `wifi-saved`, `wifi-ssid`.
- The pairing log's first line per attempt also gives the LE link timeout and whether
  `/dev/uhid` exists.

## Emulator results (`docs/results/next-dev34/`)

On the delivered image (`gca32eb6`), one emulator at a time:

- `bt-devices` 53/53 (new: U1 uhid loaded, W1 Wi-Fi switch and setting, the saved network
  kept, W2 the network in use from `iw`; screenshot `bt-1-connections.png`).
- `bt-audio` 40/40, `phase4` 45/45 (row numbers updated).
- `resolver` 42/43: B2 expected the old download size (2.4 MB); it now says 2.6 MB because
  `nz-bluez` 0.2.2 is larger (btmon). The test now expects 2.6 MB; not rerun.
- An earlier run was void: two emulators ran at once by mistake (and the first build
  did not include the new Options, because nz-apps was not rebuilt).
- Also found: dev32 and dev33 still had dev31's Options (nz-apps was not rebuilt then
  either), so their pairing failure message was "Not paired" plus the hint line. dev34 has
  the two-line message.

Not testable here: Wi-Fi itself, the radio, a real keyboard.

## What to check on the device

1. Update with `nimblezero-dev34.nzu`.
2. Options > Connections: the Wi-Fi row says "connected to <your network>"; Wi-Fi network
   shows its name.
3. Wi-Fi row, Enter: off. The network row still shows the name. Enter again: on; it
   reconnects by itself (allow ~10 s).
4. Keyboard, **Wi-Fi on**: Bluetooth devices > the keyboard > Forget (it is paired from
   the last test), then Add a device..., pair, type the number on it, Enter. Then type in
   the Terminal with it.
5. If pairing fails with Wi-Fi on, switch Wi-Fi off with the new row and pair; does it type
   now?
6. Send `/tmp/nz-bt-pair.log` (and `/tmp/nz-bt-pair.log.btmon` if it failed).
