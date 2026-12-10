# Test image next-dev11 (2026-11-23): app compatibility phase 3

**Emulator-tested only.** Files in `images`: `nimblezero-dev11.nzu` (update file) and
`nimblezero-next-dev11.img.xz` (image; flashing erases the card).

New:

- **Python 3.13** (was 3.14), the version of Debian 13. Apps that ship modules compiled
  for Debian's Python now load them.
- The real `ip` command in the system (BusyBox's lacks options apps use).
- New packages: ALSA sound service plugins, mpg123, libopenmpt, libusb, libuv, yaml-cpp,
  cJSON; Python modules for hardware (serial, spidev, smbus, smbus2, pyudev, netifaces),
  for networks (aiohttp, websockets, websocket-client, zeroconf), mutagen, pip with venv.
- M5Stack's list grew from 136 to 163 apps between 2026-11-22 and -23. Of the 163,
  **98 can be installed** (`M5-APPS.md`). On yesterday's 136 the count was 76.

## 1. Update

From dev9 or dev10, the same way as before:

    scp -O nimblezero-dev11.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev11.nzu
    sudo nz-admin system restart

`sudo nz-admin system status` then shows `version=v0.1.0-50-g466a412`.

**Then open the Store once and accept the update of the installed packages.** Until
then Python programs do not work: the system now expects Python 3.13, the installed
Python package is 3.14 (or, coming from dev9, the one of the old set). Only the packages
that changed are downloaded (coming from dev10: Python, pygame, Python cryptography,
ffmpeg and a few libraries).

## 2. What to look at

- `python3 -V` says 3.13.16 after the Store update.
- Apps that became installable with this step: meshterm, meshcore-zero (Python 3.13),
  zerodesk (aiohttp), lofibox-cardputer-zero (mpg123, mutagen), mod-player (libopenmpt),
  icomzero, mimo-talk (ALSA plugins), zerosend, ns-con, wallpaper (ip),
  launcherespflasher (pip), wifi-manager.
- Apps from phase 2 again (they now run on Python 3.13): sudokuzero, amiibo-sim, telega.
- None of these apps was started in the emulator; that is the test.

## 3. Things to know

- libgpiod 2 (Debian's libgpiod3; three apps) cannot be built yet: it needs newer kernel
  headers in the compiler toolchain than ours has.
- Fixed on the way: M5Stack's list can write a long dependency list over several lines;
  the Store read only the first. One app (flint) was shown as installable and is not.
- The Store still compares names only; version restrictions are checked by dpkg at
  install time, with a message.
- Still open from earlier: online update test (dev9), cold start and way back (dev8).

## 4. Found on hardware, 2026-11-25

- The system update to dev11 works on the owner's device (slot B,
  `last=ok: v0.1.0-50-g466a412`). Whether it was done from the file or online was not
  reported.
- **The Store update of packages from set 0.2.0~dev3 stopped half-way** ("nz-ffmpeg
  depends on nz-lib-libogg ... not installed"). Cause: libogg and libvorbis were files
  of nz-ffmpeg in the earlier sets and are packages of their own in 0.2; the new packages
  did not declare that they take the files over, and dpkg refused them. The emulator test
  had used made-up older packages in which no file moved.
- Fixed in the repository the same day, no new system image needed: nz-lib-libogg and
  nz-lib-libvorbis 0.2.2 carry `Replaces: nz-ffmpeg (<< 0.2.2)`. `make-packages.py` now
  compares with every earlier published set (`--history`) and declares moved files itself.
- Repair of a device where the update stopped (emulator-tested, `tests/compat/moved-2-repair.script`):

      sudo nz-admin store install nz-lib-libvorbis
      sudo dpkg --configure -a

- New tests with the real packages of 0.2.0~dev3: `tests/compat/moved-1-update.script`,
  `moved-2-repair.script` (logs in `docs/results/next-dev11/moved-files`).
