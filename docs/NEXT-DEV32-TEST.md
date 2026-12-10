# Test image next-dev32 (2026-11-30): pairing, from the first log

**Emulator-tested only** (no Bluetooth controller in the emulator; bluetoothctl is
replaced by a stand-in that prints what bluetoothctl 5.79 prints). Replaces dev31;
contains everything of dev12 to dev31. Version `v0.1.0-138-g41fc9ba`. Package set 0.2:
unchanged.

Files: `nimblezero-dev32.nzu` (update file), `nimblezero-next-dev32.img.xz` (image;
flashing erases the card), `dev32-server/index` (for the online update test).

## What the dev31 log showed (owner, 2026-11-30)

The log was from a **Galaxy Watch8 Classic**, not a keyboard:

- The pairing sent its own `agent KeyboardDisplay` before bluetoothctl had reached the
  Bluetooth service: "Failed to register agent object", then "No agent is registered" for
  `default-agent`. bluetoothctl registered its own agent a moment later (same kind), so
  the pairing still went ahead, but it was a race.
- The watch used **numeric comparison**: both sides show a number and the user accepts on
  the watch. The Cardputer answered yes, but never showed the number, so the screen gave
  no hint that something had to be done on the watch.
- The services were read, then the link dropped (reason 1, timeout) and the pairing ended
  with AuthenticationCanceled: most likely nobody accepted on the watch. Galaxy watches
  generally pair only with a phone through Samsung's app, so this may never work with a
  watch.
- The explanation on the message screen was longer than a line and was cut off.

## What changed

- The pairing waits (up to 10 s) for bluetoothctl's own agent ("Agent registered") and
  does not register one itself; only if none appears does it ask for one (`agent on`).
- Numeric comparison: the progress screen shows **"Accept there if it shows N"**.
- Failure messages are two short lines that fit the message screen, for example
  "Cancelled: not accepted on the device?" / "Some pair only with their phone app.", or
  "Cancelled: was N typed there?" / "Type it on the device, then Enter.".
- The log (`/tmp/nz-bt-pair.log`) is unchanged apart from the result line.

## Emulator results (`docs/results/next-dev32/`)

`bt-devices.script` 48/48 on the delivered image (`g41fc9ba`); new check P5 (a
number to compare is shown; the cancel message says to accept on the device; the agent is
not registered twice; every message line fits).

## What to check on the device

1. Update with `nimblezero-dev32.nzu` (from dev31 or dev30).
2. **The keyboard**: pairing mode, then Options > Connections > Bluetooth devices > Add a
   device.... Type the number shown on the Bluetooth keyboard, then its Enter key. Please
   send `/tmp/nz-bt-pair.log` and the keyboard's model, whatever happens.
3. Optional, the watch: when "Accept there if it shows N" appears, accept on the watch.
   If it still cancels, the watch probably pairs only with its phone app.
