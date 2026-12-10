# Test image next-dev2 (2026-11-20): packages, new Store, PipeWire or PulseAudio

`images/nimblezero-next-dev2.img.xz` (replaces next-dev1). **A development build, emulator-tested only; nothing
in it has run on a device.** It is the base image: launcher, Options, Services, Wi-Fi
setup, Store, terminal, diagnostics. No Python, ffmpeg, sound service, SDL2, M5Stack
runtime or Snake: those are packages now, downloaded by the Store from the `packages`
branches of NimbleZero-dependencies and NimbleZero-apps.

Flash it over the card that has next-dev1 (or v0.1.0); your data partition is kept.

**New in dev2:** ffmpeg 7.1 with the library names of Debian 13, so the current Cardputer
TV (`cardputer-zero-iptv` 0.3.1) can be installed; Media Player (nz-player) in "NimbleZero
apps", built for this set; the Store offers to update packages left from dev1.

**Coming from dev1 with packages installed:** open the Store. It should say that some
installed packages have another version and offer "Update them now". Take it (about 20-35
MB, depending on what you installed). Until then ffmpeg and anything using it are still the dev1 ones.

If it does not start or misbehaves after installing something: put the card in the PC and
create an empty file `nz-no-packages` on `NZBOOT`. The next start ignores all installed
packages (they are not deleted). Delete the file to get them back.

## 1. Start and Store

1. It starts to the launcher. Snake is not in the list.
2. Connect Wi-Fi, open the Store. It says "downloading the lists" and opens
   "NimbleZero apps" (Snake, Media Player).
3. Tab: "M5Stack apps". Tab: "Dependencies". Tab: back to the first. How long does each
   section take to appear?
4. Install Snake. Start it from the launcher.

## 2. Sound, first with PulseAudio

1. Store > Dependencies > PulseAudio. The page lists what else is downloaded; Enter.
2. Store > M5Stack apps > `cardputer-zero-iptv` (Cardputer TV; M5Stack's list has no
   display names). The page should list the M5Stack app runtime, ffmpeg and others under
   "Will also download". It is a different program from the one you compared before
   (0.3.1, rewritten; the old 0.1.36 is gone from M5Stack's server).
3. Play something. Note the sound lag, as before.
4. Recorder, Music if you like. For these two (M5Stack's official apps) install **ffmpeg**
   from Dependencies first: the Store cannot see their requirements before the download
   and would stop with "unmet dependencies".
5. Over SSH: `pactl info | grep 'Server Name'`, `free -m`, `top -bn1 | head -15` while idle.

## 3. Switch to PipeWire

1. Store > Dependencies > PulseAudio > Remove. Then PipeWire > Install. No restart needed.
2. Same app, same video: is the lag smaller, the same, larger? Any crackling or drop-outs?
3. Recorder: record and play back.
4. Options > Volume still works?
5. Over SSH: `pactl info | grep 'Server Name'` (expected: "PulseAudio (on PipeWire 1.2.8)"),
   `pactl list short sinks`, `free -m`, `top -bn1 | head -15`, and
   `cat /tmp/nz-pipewire.log`.
6. Restart with the POWER switch: sound still works without doing anything?

## 4. If you have time

- Media Player from "NimbleZero apps": does it play as on v0.1.0, with PulseAudio and with
  PipeWire?
- After the restart: are Snake and the other installed apps still there?
- Flash the same image again: everything installed should still be there (packages live on
  the data partition now).

## Known gaps in this build

- M5Stack's official apps (Music, Recorder, Files, ...) do not pull their dependencies
  automatically; index apps such as Cardputer TV do.
- No first-use choice between a minimal and a recommended install yet; everything is
  installed by hand in the Store.
- The Store's update offer covers packages of the NimbleZero repositories only, all at
  once; M5Stack apps are updated one by one from their pages. It does not yet hold back an
  M5Stack app's update whose dependencies cannot be met (planned).
- Bluetooth and camera are switched off in the PipeWire settings.
- The first start may take a few seconds longer than v0.1.0 (seen in the emulator, cause
  not established).
