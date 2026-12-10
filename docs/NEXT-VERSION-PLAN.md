# NimbleZero next version: packages, Store, PipeWire (plan)

Status: **in progress (2026-11-20). First working state in the emulator; nothing run on a device.** Owner decisions are marked
*decided*; everything else is a proposal.

## Decided by the owner

- `minimal` contains the interface (launcher, Options, Services), Wi-Fi setup, system-level
  utilities and configuration, **and the Store** (2026-11-20). Everything else is a package.
- The runtime for M5Stack app packages is a package.
- The Store has three sections; **Tab** changes the section:
  1. NimbleZero apps
  2. M5Stack apps
  3. Dependencies
- For an app in section 1 or 2 the Store checks whether its dependencies are installed or
  available in the repository. If they are available, it lists what will be downloaded
  and the user confirms with Enter.
- Dependencies can be installed and removed one by one in their own section.
- App lists are cached; they are downloaded again only when the Store is started.
- PipeWire is evaluated in this version; where the sound service belongs is decided after.

## Findings so far (2026-11-20, from the v0.1.0 build tree and Buildroot 2026.02.3)

- The Store today is two shell scripts (`nz-store`, 115 lines; `nz-store-backend`, 108
  lines) that already read a Debian-style `Packages` index (M5Stack's) and install with
  `dpkg`. The same format can serve the NimbleZero repositories; no new package manager.
- Buildroot records which package installed which file
  (`build/packages-file-list.txt`). In the v0.1.0 tree that list covers only 32 of 115
  packages (the tree was built in stages), so packages cannot be cut from it. A clean
  build gives a complete list.
- Largest items in the partial list: NumPy 26 MB, ffmpeg 21 MB, Python 11.5 MB, DejaVu
  fonts 9.6 MB (installed sizes).
- PipeWire in this Buildroot: 1.2.8, with WirePlumber 0.5.10 (needs Lua 5.3/5.4 and GLib;
  GLib is already in the image). Programs that use PulseAudio keep working through
  `pipewire-pulse`; the client library `libpulse` still comes from the PulseAudio package.
  Bluetooth audio needs BlueZ and SBC, so it belongs with the Bluetooth work.
- This environment can push branches to the three repositories but may not create
  releases or tags.

## Proposed design

### Packages

- Format: `.deb`, index: `Packages` (+ SHA-256), installed with the `dpkg` already in the
  image. `dpkg` and the Store move into the base.
- Built from one clean Buildroot build per OS version: a script groups Buildroot packages
  into installable packages by the file list, with the Debian names they stand for as
  `Provides` (today's `provided.map`). Examples: `nz-python3` (Python, Pillow, NumPy,
  evdev, qrcode, requests), `nz-ffmpeg`, `nz-sound` (PulseAudio or PipeWire), `nz-sdl2`,
  `nz-fonts-dejavu`, `nz-fonts-cjk`, `nz-m5-runtime`, `nz-camera-tools`.
- A package set belongs to one OS version (same C library and compiler); the repository
  has one directory per version and the Store reads the one matching the running system.
- Base and regular image use the same card layout, so a card can move between them.
- The regular image becomes "base + a fixed list of packages preinstalled", built from the
  same packages, so both are the same system by construction.

### Store

- Section 1 reads the index of NimbleZero-apps, section 3 the index of
  NimbleZero-dependencies, section 2 M5Stack's index and official list as today.
- Section 2 is usable only when `nz-m5-runtime` is installed; otherwise it offers to
  install it.
- Install page: name, version, size, then "Will also download: ..." with sizes, total,
  free space; Enter confirms, Esc cancels. A dependency that is neither installed nor in
  the repository: the app is listed as not installable, with the missing names (as today).
- Removing a dependency that an installed app needs is refused, naming the apps.
- At start the Store downloads the three lists (a few seconds); without a network it uses
  the cached lists and says how old they are. No download while browsing.

### Decided 2026-11-20 (after the first draft)

- **Packages live on the data partition**, not the system partition, and are laid over the
  system at start (overlay filesystem; `overlay.ko` is already in the image). The system
  partition is never made writable after flashing. Packages survive a reflash; after an OS
  update the Store compares installed packages with the new version's list and offers to
  update those that changed. A safe-boot switch starts without the overlay.
- **Package files are published in a branch** of NimbleZero-dependencies and
  NimbleZero-apps, served as plain files (binary files in Git accepted for this purpose).
- **Clean build approved.** Started 2026-11-20 as `nz_full_defconfig` (the regular image's
  configuration plus Lua, PipeWire, WirePlumber) in `out/full`.

Open design point: how the regular image carries its preinstalled packages (the data
partition does not exist in the image file). Candidate: they stay in the system partition
as ordinary, removable packages; removing or upgrading one then happens in the overlay.

### PipeWire evaluation

Build a test image with PipeWire + WirePlumber + `pipewire-pulse` next to the PulseAudio
one, and compare on hardware (owner): Cardputer TV sound lag (B15), Recorder (B14), Music,
start time, memory and idle CPU. Emulator can only check that programs connect.

## State on 2026-11-20 (emulator only)

Built and tested (`docs/results/next-dev1/`):

- Clean build `nz_full_defconfig` (regular image contents + Lua, PipeWire, WirePlumber): 2 hours.
- `scripts/make-packages.py` cuts it into a base and 25 packages (33 MB of `.deb` files);
  it fails the build when a base file needs a library from a package, or a package needs
  one that nothing provides. Optional features that tied packages together were switched
  off (`external.mk`): ffmpeg's SDL2 output and libv4l2 wrapper, D-Bus X11 launch, Pillow's
  X11 grab, libinput's Lua plugins, PipeWire's ffmpeg plugin, util-linux's lastlog/Python.
- Base image: the same build without the packaged files; about 118 MB of files.
- Main packages (installed size): Python 3 42 MB, ffmpeg 33 MB, DejaVu fonts 9.6 MB,
  PipeWire 9.1 MB, M5Stack app runtime 7.4 MB, camera tools 3.6 MB, PulseAudio 3.5 MB,
  SDL2 1.7 MB; 17 library packages are installed when something needs them.
- Package layer: `/data/packages`, laid over `/usr /etc /opt /lib /bin /sbin` and the
  package database at start (`S12nz-data`). Off with `nz.safe=1` or a file
  `nz-no-packages` on the boot partition.
- Store: three sections with Tab, dependency preview, lists downloaded at start and
  cached, removal refused while something needs the package.
- Tests: install an app with its dependencies (Python), remove, M5Stack app brings the
  runtime, PulseAudio from a package starts at boot, restart, changed system image
  (system files win, package database merged), safe start, Store driven with the
  keyboard on the emulated screen. All pass.

Seen and not explained: the first-start storage step took 10-14 s in these runs (limit of
the old test: 10 s). Either the busy build host or the new step; to be measured.

Not done: PipeWire test image and its start-up; publishing the packages branch; Store
check after an OS update ("update what changed"); Bluetooth, camera app, CJK fonts,
pygame, GPU; hardware checklist; the release tests still assume the old regular image.

Decided by the owner (2026-11-20, evening):

1. **One image.** No separate regular image. The user is offered a **minimal install** or
   a **recommended install** (the base plus a standard set of packages, downloaded).
2. **Base contents:** bash, coreutils, util-linux, procps, htop, nano, wget and the
   diagnostics stay in the base. **Snake becomes a package.**

State on 2026-11-20, late (emulator only; `docs/results/next-dev1/`):

- Snake is a package in NimbleZero-apps. The base keeps the rest.
- PipeWire package: pipewire, wireplumber and pipewire-pulse run as user `zero`, started
  by a start script, real-time priority granted directly (no RTKit), the PulseAudio socket
  at the place where programs look for the system's sound service. Programs of `zero` and
  of root connect without any setting. About 21 MB of memory for the three services in the
  emulator. PulseAudio and PipeWire exclude each other; switching in the Store works
  without a restart (services are started on install, stopped before removal).
- Package set `0.2.0~dev1` is published in the `packages` branches of
  NimbleZero-dependencies (25 packages, build information, licences, added sources) and
  NimbleZero-apps (Snake). Download through the public address checked.
- Test image `nimblezero-next-dev1.img.xz` (34 MB) with `NEXT-DEV1-TEST.md` is on the
  owner's PC. Not published.
- Build note: `make <pkg>-rebuild` empties Buildroot's file list for that package; use
  `<pkg>-dirclean` and build again before cutting packages.

To do from these: the first-use choice (where it appears, what the recommended set
contains, what happens without Wi-Fi), Snake as a package in NimbleZero-apps.

## M5Stack compatibility: how drift is handled (owner decision of 2026-11-20, night)

Found with the dev1 image on the device: Cardputer TV (`cardputer-zero-iptv`) was listed as
not installable. Its current version 0.3.1 links Debian 13's ffmpeg 7.1 libraries
directly; the version tested before (0.1.36, a Python program calling `ffmpeg`) has been
deleted from M5Stack's server. M5Stack's list changes without notice and keeps no old
versions.

Decided (fetching real Debian packages on demand was considered and rejected as against
the idea of a small system whose contents are known):

- Libraries for M5Stack apps are **built here, lean, and published in our repository**.
- **Debian 13 is the target for names and versions** of the libraries apps link, not for
  contents. The set is curated: a library is added when real apps need it and its size is
  reasonable. Apps that need systemd, NetworkManager or a desktop stack stay "not
  available", and the Store says why.
- **Drift check** `scripts/m5-drift.sh`: runs M5Stack's current list through the Store's own
  code against a package set and reports what can be installed, what is missing, and what
  changed since the last report (`packages/m5-drift.tsv`). To be run before every package
  set.
- Still to build: the Store never offers an update whose dependencies cannot be met, and
  keeps the installed package file so a working app can be installed again.

First step done (package set `0.2.0~dev2`, emulator): ffmpeg 7.1.5 instead of 6.1.5
(`buildroot-patches/`), libidn2, Debian names for the ffmpeg libraries and libevdev.
Cardputer TV 0.3.1 installs from the Store with its dependencies and starts; M5Stack's
list of 2026-11-20: 136 apps, 63 installable.

Also in dev2 (emulator; `docs/results/next-dev2/`):

- **Store update step.** At start the Store compares installed packages of the NimbleZero
  repositories with the lists and offers to bring all of them to the listed versions in
  one go. Tested: packages of set dev1 (ffmpeg 6.1, PulseAudio, Snake) on the dev2 image
  are updated together; ffmpeg 7.1 works afterwards, nothing of 6.1 is left.
- **Media Player (nz-player)**, published to NimbleZero-apps by other work on this project,
  was built against ffmpeg 6.1; that file cannot load on dev2. Its unchanged source
  (0.1.1) builds against ffmpeg 7.1 without warnings; that build is in set dev2 and plays
  a generated H.264/AAC file in the emulator with its headless test hooks. Consequence to
  keep in mind: an app that links ffmpeg must be built once per package set.
- Test image `nimblezero-next-dev2.img.xz` with `NEXT-DEV2-TEST.md` on the owner's PC;
  package set `0.2.0~dev2` published in both `packages` branches.

## PipeWire on the device (owner's report of 2026-11-22, one Cardputer Zero, image dev4)

- PipeWire from the package works; switching from PulseAudio in the Store works.
- **Cardputer TV (`cardputer-zero-iptv` 0.3.1): the sound lag is gone with PipeWire** (bug
  B15 was seen with PulseAudio and, less, on the stock firmware, which uses PipeWire).
- **Recorder works with PipeWire** (B14: with PulseAudio it recorded but did not play back).
- Media Player: no difference in latency between the two; it already ran at full speed
  without sound problems under PulseAudio.
- PipeWire was noticeably quieter: its session manager starts a new output at 40 %
  (`pactl get-sink-volume` confirmed 40 %); set to 100 % by hand. To fix in the package:
  start at 100 %, the volume is set in Options.
- Not reported: crackling or drop-outs, memory and idle load, Music, Options > Volume,
  behaviour after a restart.
- Deferred by the owner to a later round: the dev3 tests (power switch right after an
  install, the repair path).

## Order of work

1. Clean build with complete file lists (needs the owner's go; about 1.5-2 hours).
2. Packaging script; check that base + all packages reproduces the regular image's files.
3. Store with three sections, dependency preview, cache; emulator tests against a local
   repository.
4. PipeWire test image.
5. Publish packages (after question 1), hardware checklist.

## Reflashing and system updates (owner decision of 2026-11-22)

**Finding.** Installed apps were lost after each reflash with balenaEtcher on Windows
(hardware reports of 2026-11-21 and -22). The filesystem keeps the package layer's
directories in the last megabyte(s) of the data partition, the partition reached the end
of the card, and the end of the card is cleared when the image is written. Reproduced in
the emulator by clearing the last 5 MiB of a 16 GB card (`docs/results/next-dev7`).
Inferred, not measured: that the clearing is Etcher's `diskpart clean` step and that it
covers about the last megabyte (the bad block of the device's log lay 248 blocks, just
under 1 MiB, before the end).

**Stopgap (image dev7, emulator-tested only).** The data partition ends 64 MiB before the
end of the card; existing ones are shrunk once at start; full check after a reflash.

**Decision.** Keeping data across a full reflash depends on what a flashing program
happens to leave alone and is not how other systems work. The supported way to move to a
new version becomes an **online system update done by the device itself**; a reflash is
documented as "may erase your data" (it keeps trying to keep it).

**Design to settle before building (nothing built yet):**

- *Two system slots.* The card now has boot (64 MiB), system (768 MiB, about 120 MiB
  used in the base image), data. Splitting the system partition into two slots of
  384 MiB needs no change to where the data partition starts, so a card can move to the
  new layout with its data kept. The update is written to the slot that is not running;
  the running system is never modified.
- *Kernel and boot files* live in the one FAT partition today. Proposal: one directory
  per slot (`os_prefix`), and a small file naming the active slot.
- *Fallback when the new slot does not start.* Open: whether the firmware's one-time
  "try" start (`tryboot`) works on the CM0; this needs a check on the device. Without
  it: a counter kept by our own start scripts plus the existing safe-mode entry.
- *What is downloaded.* A compressed system image plus boot files from a GitHub release,
  with a signed or at least checksummed manifest (signing key: owner's decision).
  About 60-70 MB per update for the base system.
- *Where it appears.* Options > System update (and a hint in the Store when a newer
  system exists). Shows version and size before anything is downloaded; needs Wi-Fi and
  enough charge.
- *Packages after an update.* The package layer's `rebase` step already handles a changed
  system; package sets stay tied to a system version.
- *v0.1.0 cards* have one 768 MiB system partition and no updater: one last reflash is
  needed to reach the first version that can update itself.
- Emulator can test: slot writing, switching, interrupted download, interrupted write,
  fallback logic. Hardware only: the firmware's behaviour (`os_prefix`, `tryboot`).

### Decided by the owner (2026-11-22, after the proposal above)

- **Two system slots.**
- **Checksum only**, no signing key.
- **A flash wipes the whole card.** Once the online updater exists, keeping data across a
  reflash is not supported at all; only one method is maintained. Consequences: the first
  start after a flash always creates and formats the data partition; the "keep your data"
  adoption, the one-time shrink and the forced check after a reflash (dev3-dev7) are
  removed again; the card layout no longer has to keep the data partition's old start,
  so the firmware's documented A/B layout can be used (a small partition with
  `autoboot.txt`, one boot partition and one system partition per slot, data last).
- Found in the documentation, not checked on the device: the firmware's A/B switch
  (`autoboot.txt`, `tryboot_a_b`, `reboot "0 tryboot"`) is described for all models and
  Ubuntu enables it on every Pi it supports. Whether the CM0 in the Cardputer Zero and
  the firmware version in this build do it is the first thing to test on hardware.

### State on 2026-11-22, image dev8 (emulator only)

Built: the card layout with two slots, `nz-slot`, `nz-sysupdate` (update from a file, try
start, confirmation, fallback), a flashed card always starts with empty data; the
keep-data code of dev3-dev7 is removed. Description: `docs/SYSTEM-UPDATE.md`; results:
`docs/results/next-dev8`; hardware test: `docs/NEXT-DEV8-TEST.md`. The firmware's part
(autoboot.txt, tryboot) is emulated in the tests and unverified on the device.
Next (dev9): download from a release with checksum, Options > System update.

### State on 2026-11-22, image dev9

- dev8 on hardware (owner, one device): update from a file installed, try start into
  slot B confirmed (`firmware-partition=3`, `firmware-tryboot=1`). Cold start and the way
  back: not reported yet.
- dev9 (emulator only): online update - index per channel in branch `updates` of the
  public repository (not created yet), download with size and SHA-256 check, Options >
  System update. Results: `docs/results/next-dev9`; hardware test: `docs/NEXT-DEV9-TEST.md`.
- Owner decision: nothing is published for the dev9 test; the PC serves the update over
  Wi-Fi. Before a public (pre-)release of a dev build, its source has to be public too
  (the public repository is at v0.1.0).

## M5Stack app compatibility: roadmap (owner decisions of 2026-11-22)

Measure: M5Stack's list run through the Store's resolver (`scripts/m5-drift.sh`;
"can be installed" is not "was started"). List of 2026-11-22: 136 apps.

| Phase | Contents | Can be installed |
|---|---|---|
| before | | 63 |
| 1 names + 2 "big five" (set 0.2, image dev10) | Debian names for software already there; Noto Sans CJK, Droid Sans Fallback, pygame, Python cryptography, libfmt 10 | **76** (measured; one app, kvxputerzero, dropped out because its new version asks for libcamera, and three ask for Python 3.13) |
| 3 long tail | small libraries and Python modules (serial, spidev, smbus, aiohttp, websockets, zeroconf, gpiod, mpg123, yaml-cpp, iproute2, ncurses with libtinfo, ...) | estimate: about 95 |
| 4 subsystems | Bluetooth, camera stack, mpv/GStreamer, software radio, network tools, Python D-Bus/GObject | estimate: about 109 |
| not planned | systemd, NetworkManager, Wayland/X11/GTK desktop, Node.js, udisks | 27 apps |

Decided:

- **Dependencies are tracked by name** (`provided.map`: Debian name -> our package). No
  single package that carries everything.
- **CJK fonts:** Noto Sans CJK regular, medium and bold only (the three weights the 13
  apps open; they open them by Debian's file paths and expect Debian's collection files).
  No package with the other weights or the serif family.
- **Rust** in the build is accepted (Python cryptography; more apps are expected to want it).
- **Bluetooth** belongs to phase 4.
- **NetworkManager / nmcli:** not adopted for this version. Note for a future version:
  offer it as an optional package that takes over Wi-Fi when installed (as PipeWire
  replaces PulseAudio), or decide between "stay" and "replace entirely" after phase 3.
- **Drift:** (a) the Store never offers an installed app a version that cannot be
  installed, and keeps the package file of every installed M5Stack app; (b) every package
  has its own version, so a library can be added to the current set and devices download
  only what changed; (c) a public table of all apps, `docs/M5-APPS.md`, generated by the
  drift check.
- **Future, noted, not designed:** run the drift check and the package rebuilds
  automatically and regularly; the owner prefers GitHub Actions if that can be done.
  (The original brief excluded cloud CI for the OS build; this is a new wish for this
  one purpose and has to be reconciled when it is designed: sources must be public,
  the build takes hours on small runners, and publishing needs a token.)
- App testing: the owner tests a round of apps before the release; the community is
  expected to report.

### State on 2026-11-22, image dev10 / package set 0.2 (emulator only)

- Package set directory `0.2` (was one directory per test build). Versions `0.2.N` per
  package; `make-packages.py --previous DIR` keeps version and file of unchanged packages.
- New packages: nz-fonts-noto-cjk (34 MB download, 57 MB installed), nz-fonts-droid-fallback,
  nz-pygame (2.6.1, without docs, tests and the X11 clipboard module), nz-python3-cryptography
  (cryptography 46, bcrypt 5, cffi 2), nz-lib-fmt (10.1.1; Buildroot's 12 is changed by
  `buildroot-patches/0002`).
- Store: safeguards as decided; M5Stack's own apps (not in the index) are downloaded
  first and their dependencies resolved like any other app's.
- Seen in the pygame apps of the list: they select SDL's "dummy" video driver and write to
  /dev/fb0 themselves, so no SDL display driver is needed for them.
- Published 2026-11-22: set `0.2` in the `packages` branches of NimbleZero-dependencies
  (31 packages, `source-info/` with licences and the added sources) and NimbleZero-apps
  (Snake 0.2.1 and the five apps of `0.2.0~dev3`, same files). For the next publication,
  `make-packages.py --previous` takes a directory with `deps/` and `apps/` as published
  (the two `0.2/` directories).
- Measured after the fixes of this round: **76 of 136** apps can be installed. Three apps
  ask for `python3 (<< 3.14)` (Debian 13: Python 3.13; this build: 3.14). To decide for
  phase 3: build Python 3.13 to match Debian 13.
- To do in the Store: evaluate version restrictions in the resolver (today names only;
  dpkg stops such an install with a message).

### State on 2026-11-23, image dev11 / package set 0.2, second publication (emulator only)

- **Python 3.13.16** instead of 3.14 (owner decision: match Debian 13). Buildroot's
  python3 package is replaced by the one of Buildroot 2025.11.x with the current 3.13
  release (`buildroot-patches/0003`). Done by rebuilding Python and everything that
  depends on it in the existing build tree, not by a clean build.
- Phase 3, first part: real `ip` (base system), alsa-plugins, libusb, libuv, yaml-cpp,
  mpg123, libopenmpt, cJSON, Python modules (serial, spidev, smbus, smbus2, pyudev,
  netifaces; aiohttp, websockets, websocket-client, zeroconf; mutagen; pip, setuptools,
  venv), names for expat, libsndfile, libudev.
- M5Stack's list: 163 apps on 2026-11-23 (136 the day before). **98 of 163 can be
  installed.**
- Per-package versions at work: 21 packages new or changed, 24 kept with their files.
- Not possible yet: libgpiod 2.x (kernel headers of the toolchain are 5.4, it needs
  5.10). A newer toolchain means a clean build; to decide with phase 4.
- Left of phase 3 (each needs more than a switch): ncurses with separate libtinfo (changes
  the base system), openssh client (its scp collides with dropbear's), raspi-utils,
  python3-pyte and others not in Buildroot, SDL2_mixer 2.8.
- Found: a package installed files to /share (wrong prefix, Python mutagen); such a
  package could not be installed. The build now removes /share and refuses packages with
  files outside the package layer's directories.
- Found: a field of M5Stack's index may continue on following lines; the Store and the
  drift check read only the first line of such a Depends (one app today: flint). Fixed.

## Firmware settings (config.txt) with two slots (owner decisions of 2026-11-25)

Found on hardware: the media player's hardware video decoding needs 64 MB of video
memory; the image had 32. The owner's manual change was lost with a flash, and editing
`config.txt` on the first partition had no effect: each slot starts with the `config.txt`
on its own partition (2 or 3), and a system update replaces it.

Decided:

- **64 MB is the default** (`gpu_mem=64`).
- **Options > Video memory** (32 / 64 / 128; `nz-admin set video-memory`). The choice is
  kept on the data partition and written as a block at the end of the slot's `config.txt`
  (`nz-bootcfg`): for the running slot when it is changed, for the new slot by every
  system update. 16 is not offered (the firmware would want `start_cd.elf`, which is not
  on the card). Done in dev12.
- The `config.txt` on the first partition says at its top that changing it has no effect.

Noted for a future version (owner: "revisit those options in the options menu and build
out the user file"):

1. **More named settings in Options**, each with a small fixed set of values, stored and
   applied the same way: CPU speed (lower for battery, overclock), radios off (Bluetooth,
   Wi-Fi), camera sensor (other than imx219), display bus speed (the 100 MHz / 70 MHz
   panel overlays), USB port role (host / device).
2. **A user file for free-form lines** (overlays and parameters for add-on hardware):
   - a file such as `usercfg.txt` on the first partition (the one a PC shows);
   - at start the system compares it with the block in the running slot's `config.txt`;
     if they differ it rewrites the block and restarts once; the updater writes the same
     block into a new slot; Options' named settings become lines of the same mechanism;
   - lines that would break the start are not merged (`kernel=`, `arm_64bit=`,
     `cmdline=`, `initramfs`, ...), with a note in the log;
   - **open: the way back from a PC** when a line stops the start. The emergency copy on
     the first partition never has user lines; how the user makes the firmware use it
     from a PC needs a design and a hardware test.
   - Limit to state in the documentation: an overlay only works if the kernel has the
     driver; the image ships about 400 overlay files, the kernel is trimmed to the device.

Known and left as it is in dev12: the first partition's `config.txt` still carries the
older comment about renaming `config-safe.txt`, which is not on that partition.

## Store: look, own update, sound service (owner decisions of 2026-11-25)

Done in dev14/dev15 (emulator only):

- Store, Options, Services and System update follow the style guide (`STYLE.md`), which
  changed on three points: tabs are a row of their own under the title bar; the title bar
  keeps the app's name also on the page of one item; the help text of the selected row is
  the line above the footer.
- Store list: version at the right (was: number of packages to download).
- **The Store's own update.** Package `nz-store` in the apps repository (built by
  `scripts/make-store-package.sh`, fields `NZ-Hidden: yes`, `NZ-Needs-System: <serial>`),
  installed into `/opt/nz-store`; the system's `nz-store` and `nz-store-backend` hand over
  to it while its version (`store-version`) is higher than the system's
  (`/usr/lib/nz/store-version`). Raise `external/package/nz-apps/files/store-version`
  with every change of the Store, and publish the package when a Store should reach
  devices before the next system version.

Open:

- **Default sound service: decided 2026-11-25, PipeWire.** Found on hardware: apps that
  ask for the PulseAudio client tools got no sound service, so they were silent on a card
  where none was installed by hand. Of M5Stack's 163 apps (list of 2026-11-23) 13 accept
  only PipeWire, none needs the PulseAudio server itself, 28 need some sound service.
  Done in the repositories (no image): `nz-libpulse` 0.2.2 carries `NZ-Wants: nz-pipewire
  | nz-pulseaudio` (groups.conf key `wants`); Store 0.2.1 installs what a package wants
  after the package, and offers what installed packages still lack with the updates.
  PulseAudio stays as the alternative in the Dependencies tab.
- Still console text: Wi-Fi setup; in Options the password, "Erase all data", "About",
  the download step of a system update. Not on the kit: launcher, Diagnostics, Snake.
- The tab row and the help line above the footer are in the system's copy of the kit and
  in `nz-pick` only; the copies in NimbleZero-apps need the same changes.
- M5Stack app titles: not in M5Stack's index. Possible later: take the name from the
  app's launcher entry once it is installed.

## Text in other scripts (owner decisions of 2026-11-26/27)

- **Display only** of Chinese, Japanese and Korean text in native apps (file names, song
  titles, app summaries). No translation of our own texts, no input method.
- CJK characters: **Fusion Pixel 8px** (OFL 1.1; GB2312 complete, Big5 common characters
  complete, Hangul complete). Each CJK character is 8 pixels wide.
- Latin, Greek, Cyrillic: **one sans-serif font**, not mixed with serif (today's font8x8
  is serif-like). Proportional fonts are ruled out (NimbleCommander, editor, terminal work
  on a character grid). Candidates measured and rendered: BESCII, Unscii-8, font8x8's
  own extensions, Public Pixel, Press Start 2P, misc-fixed 5x7/5x8/6x9, Spleen, Galmuri7,
  Fusion Pixel's own Latin. Recommended: **misc-fixed 6x9** (public domain, complete
  coverage, same stroke weight as Fusion Pixel, 53 columns).
- **Key symbols for the footer** are drawn by us in the chosen style.
- **Decided on the device (2026-11-27, Font test of dev17): the 8x8 sans** for Latin,
  Greek and Cyrillic (converted from Press Start 2P, OFL 1.1; "Press Start 2P" is a
  Reserved Font Name, so our converted font needs its own name). The 40-column grid stays;
  CJK characters are 8 pixels wide too, so every character takes one cell. Box drawing
  and most arrows are not in it: from Fusion Pixel or drawn by us.
- CJK forms (owner asked what they are): Fusion Pixel comes in Japanese, Simplified
  Chinese, Traditional Chinese and Korean forms. Hangul and kana are identical in all
  four; they differ in how shared Han characters are drawn (ja vs zh-Hans: 961 of 14,717;
  zh-Hans vs zh-Hant: 5,909; ja vs ko: 6,350) and in the place of a few punctuation marks
  (Traditional centres 。 and ，). Simplified and Traditional characters that differ in
  meaning-carrying shape (电/電) are separate code points and show in every form. M5Stack's
  list of 2026-11-26: 5 of 210 entries contain Han characters, all Simplified; none kana or
  Hangul.
- **Decided 2026-11-27: the form is a setting**, as operating systems do it (plain text,
  file names and music tags carry no language; web pages use `lang`, systems fall back to
  the user's language): **Options > East Asian text: Japanese / Chinese (Simplified) /
  Chinese (Traditional) / Korean, default Japanese.** A line that contains kana is drawn
  in the Japanese form whatever the setting. All four forms are shipped (file size is no
  concern, owner).
- Not wanted (owner, 2026-11-27): a separate larger view for kanji on the line above the
  footer. The owner is weighing a larger system font in general instead.
- **Larger system font (owner, 2026-11-27): built for, not shipped yet.** The kit takes
  every measure from the font's cell, so a larger font later needs fonts, an Options
  setting and an app-by-app look at full screens (NimbleCommander: one pane), not a new
  layout code.
- **Done in dev18 (emulator):** one font file `/usr/share/nz/fonts/nz-8.nzf` (package
  nz-system-font; NimbleZero Sans 8 + key symbols + Fusion Pixel in four forms, 0.5 MB);
  UTF-8 text in nzui.h, the kit, the launcher and nz-pick (nz-pick wraps text rows
  itself); measures from the cell; Options > East Asian text; Store and Services cut no
  text by bytes; key symbols on the font test's last page (draft, footers unchanged).
- Next: the owner judges the text on the device and the key symbols; then the apps in
  NimbleZero-apps move to the new kit (their copies of `sdk/nzui`), after the owner
  approves the look.
- **Kit and style guide moved to the public NimbleZero SDK** (2026-11-27, MIT,
  github.com/djkaos81/NimbleZero-SDK); `sdk/` here is a copy (`scripts/sync-sdk.sh`).
- **`nzui_fonts.h` stays out of the SDK** (owner, 2026-11-27): its 8x8, 6x8 and 4x6 fonts
  are the Linux kernel's (GPL-2.0). Used only by NimbleTerm (all sizes, CP437 line
  drawing) and Text Editor ("Small" text). Both apps are to move to the system font and
  the current style guide anyway; their small sizes get decided then.

## Package set 0.2: packages made outside this build (2026-11-27)

- The nz-player work published `nz-lib-libgme` 0.2.1 (game-music-emu 0.6.5) and
  `nz-lib-libsidplayfp` 0.2.1 (libsidplayfp 2.16.1) into set 0.2, built outside
  Buildroot. A rebuild of the set would have dropped them: `make-packages.py` wrote only
  the packages of the build into `Packages`.
- Fixed two ways:
  1. **Both libraries are now Buildroot packages** (`external/package/libgme`,
     `libsidplayfp`; same versions and options: YM2612 by Nuked OPN2, so the library stays
     LGPL; libsidplayfp without libgcrypt, exSID, HardSID and USBSID). The next set has
     them as 0.2.2 with the same Provides (`libgme0`, `libsidplayfp6`), and their sources
     and licences go into `source-info` with everything else (the game-music-emu source
     was missing there). libsidplayfp's package also has libstilview, which comes with it.
  2. **`make-packages.py` carries over** every package of `--previous` that the build
     does not make (apps of NimbleZero-apps such as nz-player, nz-store, anything built
     elsewhere): index entry and file unchanged, listed in `carried.txt`.
- `--previous` must be the set as published now: refresh it from both `packages`
  branches before a rebuild (other sessions publish too).
- Not published: the 0.2.2 builds of the two libraries (untested on the device; 0.2.1
  works). They go out with the next publication of the set.
- Noted (owner, 2026-11-26): Zero Music shows longer song titles wrongly; not to be fixed
  now.

## Phase 4: subsystems (owner decisions of 2026-11-27; image dev22, emulator only)

Decided: clean build with the newer toolchain first; scope Bluetooth, camera, media and
SDR, network tools, D-Bus/GObject, with the phase 3 leftovers. The owner considers this
version complete once phase 4 is done.

- Toolchain Bootlin bleeding-edge 2025.08-1: gcc 15.1, glibc stays 2.41, kernel headers
  5.15 (libgpiod 2 needed 5.10). `buildroot-patches/0004`: libcamera from Raspberry Pi's
  fork v0.8.0+rpt20261104 (M5Stack's camera apps link libcamera.so.0.8), rpicam-apps
  1.15.0, SDL2_mixer 2.8.1; PipeWire without its libcamera plugin.
- What was added and how it is cut into packages: `groups.conf` (phase 4 block),
  `provided.map` (phase 4 block), test note `NEXT-DEV22-TEST.md`.
- Base system additions: OpenSSH client (its scp replaces Dropbear's, which was the old
  collision), libcap, acl, libidn2, libunwind (base programs link them in a clean
  build), `libtinfo.so.6` as a link to `libncurses.so.6` (ncurses without wide
  characters as before; `libncursesw6` is not provided, one app wants it).
- Found: names that the base image provides (`libasound2` from `libasound2t64`) had no
  version, so dpkg never accepted them for a versioned dependency; seed-dpkg now writes
  the version.
- M5Stack's list: 185 of 243 apps can be installed (148 before). Not covered by design
  this version: systemd, NetworkManager, X11/Wayland/GPU, Node.js (27 apps). Not done:
  VLC, smbclient, librime, aiortc, raspi-utils, pyte, multimon-ng/codec2, airspy,
  espeak-ng, ncursesw, libxml2 2.x of Debian (Buildroot has libxml2.so.16).
- **Published 2026-11-28** (owner's decision): the .deb files and `source-info` in the
  `packages` branches as before; the sources of the 124 new or changed packages (631 MB;
  Boost's archive is over GitHub's file limit for repositories) as two assets of a release
  `sources-0.2` of NimbleZero-dependencies, which the owner uploads.
- Build note (cloud build only): the clean build ran with build directories of finished
  packages emptied to fit the disk (`scripts/prune-build.sh`). Two
  things depend on build directories after a package is installed: target Python
  packages use Python's build directory, and some libtool archives in staging name
  libraries by their build path. `make legal-info` reads licence files from build
  directories, which were put back from the archives.

## Review of 2026-11-28: owner decisions and image dev24 (emulator only)

Decided (owner, 2026-11-28, on `REVIEW-2026-11-28.md`):

1. **Font test is hidden** from the launcher (`nz-fonttest` still runs from a shell).
2. **The remaining console screens move to the kit**: Wi-Fi setup; Options > Password,
   About, Erase all data, System update, Video memory, Launcher; the first start;
   Diagnostics; Snake. Done in dev24. New in the kit: `nzk_secret` (password field);
   new in nz-pick: `--input`, `--secret`.
3. **The device answers to `nimblezero.local`** (mDNS): mdnsd in the base system, no
   service records (it would announce SSH while SSH is off). Not testable in the
   emulator (no multicast on QEMU's user network).
4. **The first start asks for the time zone** after the password (region, then zone;
   Esc keeps UTC).

The five apps of NimbleZero-apps go to the current kit in the apps work (prompt given to
that session on 2026-11-28).

Found while doing this:
- `nz-lib-portaudio` 0.2.1 of the published set named Buildroot's version
  (`190700_20210406`) in Provides: dpkg cannot read such a package. 0.2.2 published
  (`19.7.0`); `make-packages.py` now refuses versions that are not Debian versions.
- `nz-admin set-password --first` replaced an existing password without asking for it
  (sudo lets zero run nz-admin without a password): it now always asks when there is one.
- libgme's definition with the nz-player work's patches (0.2.6, and ymfm) is now in this
  repository, so a rebuild of the set keeps them.

## Store 0.2.4 and 0.2.5 (2026-11-29; images dev25, dev26, emulator only)

- Owner's requirements after a dev24 update failed on the device (B25): one package's
  error must not block a batch update; the Store lists what a batch update changes before
  the user agrees. Done in Store 0.2.4 (dev25).
- Version restrictions in Depends are evaluated by the Store's resolver (Store 0.2.5,
  dev26), as dpkg does; this closes the to-do of 2026-11-22 above. M5Stack's list of
  2026-11-28 with set 0.2: 185 of 243 can be installed, the same as the separate version
  check (`m5-versions.py`) gave.
- Services offers Bluetooth's package (nz-bluez) when it is missing (owner's suggestion,
  2026-11-29) instead of a message pointing to the Store.
- Open (owner's decision of 2026-11-20, not built): the first-start choice between a
  minimal and a recommended install. Questions: what the recommended set contains, where
  the choice appears, what happens without Wi-Fi.
- After a system update the launcher says when installed packages have updates (owner's
  decision of 2026-11-29, after sound stopped on dev25/26 because PipeWire's package had
  not been updated). Package updates as part of the system update are kept in reserve
  for system-tied packages, if such mismatches keep happening. Done in dev27.
- Downloads continue instead of starting over, notice stalls and retry after a dropped
  connection (owner, 2026-11-29, after several packages of one Store update failed to
  download): every Store download (Bluetooth from Services included), nz-m5, and the
  system update. Store 0.2.6, dev28.
- Options with three tabs, General, Connections, Services; the launcher's Services entry
  goes; Bluetooth devices can be paired, connected and forgotten (owner, 2026-11-30).
  Bluetooth audio is not in this version (PipeWire without its Bluetooth plugin). dev29.
- Bluetooth audio (owner, 2026-11-30): package nz-pipewire-bluetooth (SBC, SBC-XQ, mSBC;
  no AAC, aptX, LDAC), installed from Options > Connections or with Bluetooth; a new output
  takes the system volume. Published 2026-11-30 for the device test. dev30.
- Keyboard pairing (B28, owner 2026-11-30): PIN codes shown and answered, every yes/no
  answered, failures explained, `/tmp/nz-bt-pair.log`. dev31.
  From the first log: no early agent, the comparison number shown, short messages. dev32.
  Pairing log of 5 attempts with times; btmon trace; nz-bluez 0.2.2 with btmon. dev33.
- Wi-Fi switch in Options > Connections; the network rows show the saved and the connected
  network (B29); LE keyboards work (uhid); 5 s LE link timeout. dev34.
- Sound output (owner, 2026-11-30, after keyboards and headphones worked on dev34):
  Bluetooth audio devices become the output when they connect, and what plays moves to
  them; Connections > Sound output (was "Bluetooth audio") chooses by hand, connects paired
  headphones and adds new ones; the Bluetooth icon is orange while an audio device is
  connected; larger Wi-Fi and Bluetooth icons drawn by the kit. nz-pipewire-bluetooth
  0.2.2, nz-snake 0.2.4. dev35.
- **Future version (owner, 2026-11-30):** hands-free headset mode (HFP/HSP): a headset's
  microphone as an input and its profile switch. mSBC and the roles are already in
  nz-pipewire-bluetooth; what is missing is choosing the profile and an input row.
- Apps outside the image (Terminal, Editor, NimbleCommander, Media Player, ...) show the
  new title bar icons when they are next rebuilt with SDK `a9257e0` or later.

## Release v0.2.0 (owner decisions of 2026-12-02)

- The next public version is **v0.2.0** (package set 0.2).
- **Minimal or recommended install at first start: deferred** to a later version.
- **B30** (Bluetooth audio and pairing unreliable while Wi-Fi is connected) ships as a
  known issue; the way around it: Options > Connections > Wi-Fi off.
- Public PR #3 (apt-get shim, versioned Provides) merged by the owner; PR #2 merged
  2026-11-30. Both still to be brought into the private tree.
- Media Player is a Store app: the image does not carry a fixed version. The release
  needs only that the version published at release time works with set 0.2; the player
  keeps its own releases.
- Device checks still unreported are gathered in `DEVICE-CHECK-v0.2.0.md`.
- M5Stack's list of 2026-12-08 with v0.2.0-rc1 and set 0.2: 242 of 333 can be installed.
  Five apps dropped out with new versions (cybercam wants ffmpeg with epoch 8:, filmbox
  EGL/GLES, kvxputerzero mtools, sondechase gzip, zerosdr libfaad2). Cheap candidates
  for after v0.2.0: names for what busybox already has (gzip, bzip2, xz-utils, mount),
  mtools, libfaad2.
