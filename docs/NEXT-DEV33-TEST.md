# Test image next-dev33 (2026-11-30): pairing log and HCI trace

**Emulator-tested only** (no Bluetooth controller in the emulator). Replaces dev32;
contains everything of dev12 to dev32. Version `v0.1.0-140-g355d722`. Package set 0.2:
**`nz-bluez` 0.2.2** (adds `btmon`; nothing else in it changed), published 2026-11-30.

Files: `nimblezero-dev33.nzu` (update file), `nimblezero-next-dev33.img.xz` (image;
flashing erases the card), `dev33-server/index` (for the online update test).

## What the keyboard log showed (owner, 2026-11-30, dev31, Logitech MX Mechanical Mini)

- Bluetooth LE; the pairing showed the passkey **995705** ("Type ... on the device").
- The keyboard's services were read, then the link dropped: `disconnected with reason 1`
  = **connection timeout** (the radio link was lost), then `AuthenticationCanceled`. A
  keyboard that cancels itself ends with "terminated by remote" (reason 3) instead.
- The Galaxy Watch (dev31) dropped the same way at the same point. Two devices failing
  alike points at the Cardputer's side: radio (Wi-Fi and Bluetooth share one radio in this
  chip), the link to the Bluetooth chip, or connection parameters. Not yet known which.
- Bluetooth is attached the standard Raspberry Pi way (BCM43438 on the PL011 UART at
  3 Mbaud, kernel serdev driver), so the UART is less likely than the radio.

## What changed

- `/tmp/nz-bt-pair.log` keeps the **last 5 attempts** (older form dropped). Each attempt:
  `==== date pair ADDRESS`, the Wi-Fi state, every line with the second it was seen
  (`[+12s]`), what was answered (`>> yes`, `>> PIN ...`), the result.
- **`/tmp/nz-bt-pair.log.btmon`**: an HCI trace (btmon) of the last attempt. It shows
  every packet between the system and the Bluetooth chip, including the real reason for a
  disconnect and the keyboard's key-press notifications during passkey entry.
- `nz-bluez` 0.2.2 contains `btmon` (its description always listed it; it was not built).
  The Store offers it as an update.

## Emulator results (`docs/results/next-dev33/`)

`bt-devices.script` 49/49 on the delivered image (`g355d722`); new check P6 (the log keeps 5 attempts, timed,
with the answers and the Wi-Fi state; btmon is installed and traced the last attempt).

## What to check on the device

1. Update with `nimblezero-dev33.nzu`, then the Store's updates (`nz-bluez` 0.2.2).
2. Pair the keyboard twice:
   - once with **Wi-Fi on**;
   - once with **Wi-Fi off** (Options > Connections > Wi-Fi network).
   Each time type the number on the keyboard, then its Enter.
3. Send `/tmp/nz-bt-pair.log` and `/tmp/nz-bt-pair.log.btmon` (the trace is of the last
   attempt only, so send it after each attempt if both fail).
4. If it pairs with Wi-Fi off but not on, that settles the cause (radio sharing).
