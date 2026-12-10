# Test image next-dev35 (2026-11-30): sound output, title bar icons

**Emulator-tested only** (no Bluetooth controller and no sound card in the emulator;
headphones are played by a PipeWire null sink named like Bluez's). Replaces dev34;
contains everything of dev12 to dev34. Version `v0.1.0-149-g6390116`.

Package set 0.2: **`nz-pipewire-bluetooth` 0.2.2** (the output switching; only
`S51nz-sink-volume` changed), **`nz-snake` 0.2.4** (new title bar). Both published with
this image. The Store offers them as updates.

Files: `nimblezero-dev35.nzu` (update file), `nimblezero-next-dev35.img.xz` (image;
flashing erases the card), `dev35-server/index` (for the online update test).

## Owner's decisions (2026-11-30)

Pairing and keyboards work on dev34. Then:
- audio devices switch automatically;
- the Bluetooth audio row in Connections is overhauled (it only said whether the service
  was installed);
- the Bluetooth icon turns orange while an audio device is connected;
- the Bluetooth and Wi-Fi icons more readable;
- hands-free headset mode (headset microphones): a future version.

## What changed

- **Automatic switching** (`nz-pipewire-bluetooth` 0.2.2): when Bluetooth headphones or a
  speaker connect, they become the output and what is playing moves to them. When they
  go, PipeWire falls back to the speaker by itself. One system volume, as before (owner
  decision 2026-11-22): a new output gets it.
- **Options > Connections > Sound output** (row 6, was "Bluetooth audio"): the value is
  where sound plays now ("Speaker" or the device's name). Enter lists:
  - the outputs in use now ("in use" marks the current one; Enter plays there);
  - paired headphones and speakers that are not connected ("Enter connects"; once
    connected they become the output by themselves);
  - "Add headphones or a speaker..." (the pairing screen).

  Without `nz-pipewire-bluetooth` it offers to install it, as before.
- `nz-admin audio outputs` / `nz-admin audio output SINK`; `nz-admin status` has
  `output=`; `nz-admin bluetooth devices` has a fifth column: audio, input or other.
- **Title bar** (all apps built with the kit: the launcher, Options and the other menus,
  Diagnostics, Snake; other apps when they are next rebuilt): the Wi-Fi and Bluetooth icons
  are larger pixel icons drawn by the kit, no longer font glyphs (Wi-Fi 13x9, Bluetooth
  6x9 pixels). On but not connected: a light blue that shows on the blue bar (was grey).
  Bluetooth with an audio device connected: **orange**. SDK and STYLE.md updated
  (nimblezero-sdk `a9257e0`).

## Emulator results (`docs/results/next-dev35/`)

On the delivered image, one emulator at a time: `bt-devices` 54/54 (new K1: the kind of
each device), `bt-audio` 46/46 (new: A8 the outputs list; O1-O5 the speaker named
"Speaker", headphones become the output and the sound moves, by hand back to the speaker,
headphones gone, an unknown output refused), `resolver` 43/43.
`title-icons-simulator.png`: the title bar in the desktop simulator, 4x (top to bottom:
audio connected and full signal; connected and weak signal; both on, not connected;
Wi-Fi on only). `bta-5-outputs.png`: the outputs list.

Tests waited longer for Options to open: `nz-admin status` takes about 3.5 s under the
emulator (each process start costs ~0.2 s there); on the device it is far faster. Earlier
runs that day were void: a leftover emulator kept running in the background.

## What to check on the device

1. Update with `nimblezero-dev35.nzu`, then the Store's updates (`nz-pipewire-bluetooth`
   0.2.2).
2. Title bar: are the Wi-Fi and Bluetooth icons easy to read? (Send a screenshot, Fn+J.)
3. Play something (Media Player), then switch the headphones on. Expected: they connect,
   the sound moves to them, the Bluetooth icon turns orange.
4. Options > Connections > Sound output: the row names the headphones; Enter, choose
   Speaker: the sound moves back; choose the headphones again.
5. Switch the headphones off: the sound returns to the speaker, the icon turns white or
   light blue again.
6. Problems: `/tmp/nz-sink-volume.log`.
