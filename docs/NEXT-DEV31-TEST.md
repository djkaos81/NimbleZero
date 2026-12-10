# Test image next-dev31 (2026-11-30): keyboard pairing

**Emulator-tested only; no keyboard has been paired with this image yet** (the emulator
has no Bluetooth controller; bluetoothctl is replaced by a stand-in that prints what
bluetoothctl 5.79's agent prints). Replaces dev30; contains everything of dev12 to dev30.
Version `v0.1.0-136-g6434144`. Package set 0.2: unchanged.

Files: `nimblezero-dev31.nzu` (update file), `nimblezero-next-dev31.img.xz` (image;
flashing erases the card), `dev31-server/index` (for the online update test).

## What changed (owner, 2026-11-30: "Twice I tried to pair a keyboard and got
AuthenticationCanceled")

The likely cause: many keyboards pair the old way (Bluetooth 2.0 "legacy" pairing). For
those, bluetoothd chooses a 6-digit PIN itself and hands it to the agent to show
("PIN code: N"). The pairing screen looked only for "Passkey: N", so the number was never
shown, nothing was typed on the keyboard, and the keyboard gave up:
`AuthenticationCanceled`.

- The pairing screen now shows **"Type N on the device, then Enter"** for both kinds of
  number (Passkey and PIN code).
- When the keyboard asks for a PIN and bluetoothd chose none ("Enter PIN code:"), a random
  6-digit PIN is chosen and shown the same way.
- Every yes/no question is answered (before: only the first; headphones that ask twice
  would have stopped).
- A device that wants a number typed *on the Cardputer* ("Enter passkey") is refused with
  a reason; that needs a text field on the pairing screen (not built yet; rare for
  keyboards and headphones).
- Failures are explained: "cancelled by the device: was N typed on it, then Enter?",
  "the device refused the number", "the device took too long", "no answer; is it on, near
  and in pairing mode?".
- The whole exchange with bluetoothctl is kept in **`/tmp/nz-bt-pair.log`** (last
  attempt; readable without sudo).
- The wait is now 90 s (was 60 s), for typing the number.

## Emulator results (`docs/results/next-dev31/`)

`bt-devices.script` 47/47 on the delivered image (`g6434144`); 4 new checks:
a legacy keyboard's autopair PIN is shown; a keyboard asking for a PIN gets a random
6-digit one, shown; headphones asking yes/no twice are answered twice; a cancelled pairing
explains itself and leaves the log.

Not testable here: a real keyboard, the timing of a real pairing, which kind of pairing a
given keyboard uses.

## What to check on the device

1. Update with `nimblezero-dev31.nzu` (from dev30).
2. Put the keyboard in pairing mode, then Options > Connections > Bluetooth devices > Add
   a device..., choose it.
3. When "Type N on the device, then Enter" appears: type the digits **on the Bluetooth
   keyboard**, then its Enter key. Expected: "Paired and ready."; typing on the keyboard
   then reaches the Terminal or the Editor.
4. Whatever happens, please send `/tmp/nz-bt-pair.log` (and the keyboard's model). If no
   number appeared and it still failed, the log says which question the keyboard asked.
5. Switch the keyboard off and on: does it reconnect by itself?
