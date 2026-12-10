# NimbleZero

A small Linux system for the **M5Stack Cardputer Zero** (Raspberry Pi Compute Module 0),
built with Buildroot. It starts in about 7 seconds to a keyboard launcher, runs unmodified
M5Stack Cardputer Zero app packages, and drives the LCD at its full refresh rate without
tearing.

**Unofficial firmware. Not an M5Stack product, and not endorsed by M5Stack or Raspberry Pi
Ltd.** Licence of the project's own code: GPL-2.0 (`COPYING`). No warranty.

## Status: v0.2.0

Tested by one person on real devices (a Cardputer Zero, and a Cardputer Zero Lite for
v0.1.0), plus an emulator test suite. Treat it as an early version.

- **Use a spare microSD card.** Keep the card your device came with untouched, so you can
  always go back to the stock firmware by swapping cards. NimbleZero never writes to
  anything but the card it runs from.
- What is new, and what was verified on a device: `docs/RELEASE-NOTES.md`.
- What does not work: `docs/KNOWN-ISSUES.md`.

## Install

1. Download `nimblezero-v0.2.0.img.xz` from this repository's Releases page and check it
   against the `.sha256` file.
2. Write it to a spare microSD card (4 GB or larger) with Raspberry Pi Imager ("Use
   custom"), balenaEtcher or `dd`. **Writing the image erases the whole card.**
3. Optional: on the card's `NZBOOT` partition, rename `wifi.conf.example` to `wifi.conf`
   and put your network in it. You can also set up Wi-Fi later from the device.
4. Put the card in the Cardputer Zero and switch it on.

The first start prepares the card and asks on the LCD for a password for the user `zero`
(typed twice, 6 characters or more; it is the password for SSH and `sudo`) and for your
time zone.

The image is a small base system: launcher, Options, Wi-Fi, the Store and system tools.
Everything else (apps, Python, ffmpeg, the sound service, Bluetooth, camera software,
fonts) comes from the Store, which installs it with what it needs.

**Updating:** Options > System update downloads a newer version and installs it next to
the running one; if the new version does not start, the device goes back to the old one.
Your settings, files and installed packages are kept. From v0.1.0 there is no update
path: flash v0.2.0 (this erases the card).

## Using it

- **Launcher keys:** F / X up and down, Z / C page up and down, Enter starts, O opens
  Options. The arrow keys with Fn work too. Ctrl+Alt+Backspace closes a hanging app.
  Fn+J saves a screenshot in `~/Screenshots`.
- **Options** (Tab changes the section): General (brightness, screen-off time, volume,
  time zone, East Asian text, launcher, video memory, password, system update, about,
  erase), Connections (Wi-Fi on/off and network, Wi-Fi country, Bluetooth and its devices,
  sound output), Services (SSH, SFTP, network time).
- **Store:** three sections, NimbleZero apps, M5Stack apps and Dependencies. It shows what
  an app needs before installing, and offers updates of what is installed.
- **Bluetooth:** keyboards, mice, game controllers, headphones and speakers; pair them in
  Options > Connections > Bluetooth devices. Headphones take over the sound when they
  connect. Bluetooth audio stutters while Wi-Fi is connected (`docs/KNOWN-ISSUES.md`).
- **SSH and SFTP:** `ssh zero@<address>` (the address is shown under Options > About).
  `root` cannot log in; use `sudo`.
- **Power switch:** always safe. The system partition is read-only; your files are in
  `/home/zero`. To change a system file: `sudo nz-rw <command>`.
- **Logs:** each start writes `nz-logs/boot-N.txt` to `NZBOOT`, readable on a PC. Attach
  the newest one to a bug report.

## If something goes wrong

| Problem | What to do |
|---|---|
| Screen dark or garbled after flashing | On a PC, create an empty file `nz-display-original` on `NZBOOT`. The display then uses the vendor's settings (slower, with tearing). Please report it with the boot log. |
| Still nothing | Rename `config-safe.txt` to `config.txt` on `NZBOOT` (see `docs/BOOT.md`). |
| Forgot the password, or want a clean start | Create an empty file `nz-reset-data` on `NZBOOT`: the next start erases settings and `/home`. |
| Back to stock | Put the original card back in. |

## What is in it

- Raspberry Pi kernel 6.18 with M5Stack's board drivers; glibc 2.41; BusyBox init (no
  systemd).
- NimbleZero launcher, Options, Store, Wi-Fi setup, diagnostics, written for the 320x170
  LCD and the built-in keyboard; one system font with Chinese, Japanese and Korean text.
- `dpkg`, the package layer on the data partition, a runtime for M5Stack's `.deb` app
  packages (a small stand-in for the systemd services they expect, D-Bus).
- Two system slots for updates; OpenSSH client; SFTP server.
- Display path: 100 MHz panel clock, synchronised to the panel, 61.8 frames per second
  (`docs/DISPLAY.md`).
- From the Store: PipeWire (or PulseAudio), BlueZ and Bluetooth audio, Python 3.13 with
  many modules, ffmpeg 7.1, libcamera and rpicam-apps, OpenCV, SDL2, mpv, GStreamer,
  CJK fonts, and NimbleZero's own apps.

Not in it yet: GPU acceleration (OpenGL ES), headset microphones over Bluetooth.

## The NimbleZero repositories

| Repository | Content |
|---|---|
| **NimbleZero** (this one) | source of the system, documentation, and the released images with their source archives |
| **NimbleZero-dependencies** | libraries and runtimes that apps need and the base image does not carry; branch `packages`, set `0.2/` |
| **NimbleZero-apps** | apps written for NimbleZero (sources on `main`, packages on branch `packages`) |
| **NimbleZero-SDK** | the UI kit and style guide for native apps (MIT) |

## Build it yourself

```sh
./build.sh             # the released image (variant full); or: minimal
```

Buildroot 2026.02.3, Bootlin toolchain, all versions pinned; builds work offline once the
sources are downloaded. Details: `docs/BUILD.md`. Tests: `docs/TESTING.md`.

## Documentation

| File | Content |
|---|---|
| `docs/RELEASE-NOTES.md` | what this release contains, test results, what is not verified |
| `docs/KNOWN-ISSUES.md` | what does not work; history of hardware results |
| `docs/BUG-LIST.md` | open bugs and the to-do list |
| `docs/DISPLAY.md` | the display path, its switches, how to go back |
| `docs/BOOT.md` | boot chain, card layout, boot-partition files, recovery |
| `docs/M5-COMPAT.md` | what M5Stack software needs and how it is provided |
| `docs/APP-DEVELOPMENT.md` | writing apps: SDK, packaging |
| `docs/HARDWARE.md` | hardware facts and support matrix |
| `docs/HARDWARE-TEST-CHECKLIST.md` | the checks run on real devices |
| `docs/BUILD.md`, `docs/TESTING.md` | building and testing |

## Licences

Everything written for this project is GPL-2.0 (`COPYING`), including the SDK header
`nzui.h`: a program that includes it is a GPL-2.0 work; programs that do not use it are not
affected. Every other component keeps its own licence. The image carries all licence texts
and a package list in `/usr/share/licenses`; the same list is published with each release
(`*.licence-manifest.csv`), together with the source archives of every package.

The image contains a few binary-only files, redistributed unmodified under their vendors'
terms (texts included in the image and next to the download):

- Raspberry Pi boot firmware: Broadcom / Raspberry Pi licence (use on Raspberry Pi devices);
- Wi-Fi/Bluetooth firmware for the Compute Module 0's radio chips: Cypress, Synaptics and
  Broadcom licence agreements (use with those vendors' chips);
- BMI270 motion-sensor configuration data: Bosch Sensortec, BSD-3-Clause.

**No M5Stack application binaries are included.** The Store downloads them from M5Stack's
own servers onto your device when you ask for them.
