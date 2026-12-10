# Test image next-dev30 (2026-11-30): Bluetooth audio

**Emulator-tested only; no Bluetooth headphones have played anything yet** (the emulator
has no Bluetooth controller and no sound card). Replaces dev29; contains everything of
dev12 to dev29. Version `v0.1.0-134-g33206ab`. Package set 0.2: `nz-pipewire-bluetooth`
0.2.1 published on 2026-11-30 (new); nothing else changed.

Files: `nimblezero-dev30.nzu` (update file), `nimblezero-next-dev30.img.xz` (image;
flashing erases the card), `dev30-server/index` (for the online update test).

## What changed (owner, 2026-11-30: "add Bluetooth audio")

- **New package `nz-pipewire-bluetooth`** ("Bluetooth audio" in the Store's Dependencies):
  PipeWire's Bluetooth plugin. Codecs: **SBC** (every A2DP device has it), **SBC-XQ** (a
  higher bit rate, where the headphones accept it); for headsets **mSBC** and CVSD
  (microphone and phone calls). Not built: AAC (its encoder's licence is not free), aptX
  and LDAC.
- **Options > Connections > Bluetooth audio**: "on" when installed; otherwise Enter
  installs it (with its size). Installing Bluetooth itself while PipeWire is the sound
  service brings it along ("Bluetooth and its audio: 2 packages").
- After the install PipeWire restarts once to load the plugin (the Store does this for
  any package that adds a PipeWire plugin or setting).
- **One volume everywhere**: headphones that connect get the volume set in Options (they
  would otherwise start at full volume). Options > Volume then sets the headphones'
  volume while they are the output.
- WirePlumber sends sound to the headphones when they connect and back to the speaker when
  they disconnect.

## Emulator results (`docs/results/next-dev30/`)

On the delivered image (`g33206ab`):

- `bt-audio.script` 40/40 (new; fixture: nz-pipewire, nz-bluez, nz-pipewire-bluetooth
  and what they need, from the cut set): the Connections row and the question with the
  size; installed; PipeWire restarted with the plugin loaded in WirePlumber; no Bluetooth
  errors in the log apart from UPower's (not on this system: the plugin would read a
  battery level from it); the volume follower: a new output gets the system volume
  (30 %), at volume 0 it is muted; with Bluetooth switched off PipeWire still starts and
  plays; removing the package leaves PipeWire working.
- `pipewire.script` 38/38; `resolver` 43/43 and `bt-devices` 43/43 (before the last two
  fixes, which touched only the Bluetooth audio package).
- Found and fixed during the runs: the Store waited forever after the install (the volume
  follower kept the Store's output open); WirePlumber loads only what a profile
  *requires* (an "optional" Bluetooth feature was never loaded).
- Not testable here: pairing headphones, sound over Bluetooth, the codec chosen, headset
  profiles.

## What to check on the device

1. Update with `nimblezero-dev30.nzu` (from dev29). PipeWire must be the sound service
   (the default).
2. Options > Connections > Bluetooth audio: Enter, install. Afterwards the row says "on".
3. Bluetooth devices > Add a device..., with headphones or a speaker in pairing mode:
   pair. Then play something (Media Player, an M5Stack app):
   - does the sound come from the headphones;
   - is the volume the one set in Options, and does Options > Volume change it;
   - switch the headphones off: does the sound return to the speaker;
   - switch them on again: do they reconnect and take over.
4. Over SSH, while they play: `pactl list short sinks` (a `bluez_output...` line) and
   `pactl list sinks | grep -i codec` (SBC or SBC-XQ).
5. Headset microphone (optional): `pactl list cards` shows the profiles; with
   `pactl set-card-profile <card> headset-head-unit` the Recorder may record from it. The
   Cardputer Zero's Bluetooth chip may not carry headset audio at all; please report what
   happens.
6. If there is no sound: `/tmp/nz-pipewire.log`, `/tmp/nz-sink-volume.log`, and
   `sudo bluetoothctl info <address>`.
