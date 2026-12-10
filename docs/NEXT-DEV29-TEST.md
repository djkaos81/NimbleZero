# Test image next-dev29 (2026-11-30): Options with tabs; Bluetooth devices

**Emulator-tested only; Bluetooth pairing never ran against a real device** (the
emulator has no Bluetooth controller; a stand-in for `bluetoothctl` played the devices).
Replaces dev28; contains everything of dev12 to dev28. Version `v0.1.0-129-gea2e896`.
Package set 0.2 unchanged.

Files: `nimblezero-dev29.nzu` (update file), `nimblezero-next-dev29.img.xz` (image;
flashing erases the card), `dev29-server/index` (for the online update test).

## What changed (owner's request of 2026-11-30)

- **Options has three tabs**; Tab moves on:
  - **General**: brightness, screen off, volume, time zone, East Asian text, launcher at
    start, video memory, boot log, password, system update, about, erase all data.
  - **Connections**: Wi-Fi network, Wi-Fi country, Bluetooth (on/off; offers the
    package when it is missing), Bluetooth devices.
  - **Services**: SSH server, SFTP, clock from the network, set the clock now.
- **The launcher's Services entry is gone** (its settings are the Services tab). Key O
  still opens Options.
- **Bluetooth devices** (Connections, with Bluetooth on):
  - the paired devices, each "connected" or "paired";
  - **Add a device...**: put the device in pairing mode, Enter; a 12-second search, then
    the devices found; Enter pairs. A keyboard may show "Type 482913 on the device, then
    Enter": type the number on the Bluetooth keyboard. A device that asks to confirm a
    number is answered yes. After pairing the device is trusted (reconnects by itself) and
    connected.
  - Enter on a paired device: Connect or Disconnect, Forget (asks first).
- First start: "SSH is on: ssh zero@nimblezero.local".

**What Bluetooth devices can do once connected:** keyboards, mice and game controllers
(the kernel has the HID drivers). **Not headphones or speakers yet:** PipeWire is built
without Bluetooth audio. They pair and connect, but sound does not go to them.

## Emulator results (`docs/results/next-dev29/`)

On the delivered image:

| Script | Result | What it covers |
|---|---|---|
| `bt-devices` (new) | 43/43 | the tabs; Bluetooth devices with a stand-in `bluetoothctl`: the search, pairing a keyboard with its passkey on screen, trusted and connected, Disconnect, Connect, Forget (asks first); Tab through all three tabs; no Services entry in the launcher |
| `kit-screens` | 40/40 | General: About, Password, Erase |
| `resolver` | 43/43 | Connections: Bluetooth without its package, install, on |
| `sftp` | 36/36 | Services: SFTP switch |
| `upgrade-partial`, `store-update`, `update-notice` | 41/41, 38/38, 35/35 | the Store from the launcher (now its 7th entry) |

`phase4` 45/45 and `screenshot` 40/40 ran on the build before the last two fixes
(`g3473f45`), which changed only the Bluetooth screens' titles and the screen between tabs.

Found and fixed during the runs: after the Bluetooth screens the device list kept the
title "Add a device"; between two tabs the text console showed for a moment while the
next tab gathered its values (Options now keeps the picture, as the Store does).

## What to check on the device

1. Update with `nimblezero-dev29.nzu`. The launcher has no Services entry.
2. Options: Tab goes General → Connections → Services → General; each row works as
   before.
3. Connections > Bluetooth devices > Add a device..., with a Bluetooth keyboard, mouse
   or game controller in pairing mode:
   - does it appear in the list, under its name;
   - pairing: a passkey to type (keyboards), the result message;
   - it works afterwards (type, move, press buttons);
   - switch the device off and on: does it reconnect by itself;
   - Disconnect, Connect, Forget.
4. If pairing fails: the message's second line, and
   `sudo bluetoothctl devices; sudo bluetoothctl info <address>` over SSH.
5. Headphones (optional): they should pair and connect; no sound expected.
