# Test image next-dev22 (2026-11-28): phase 4, subsystems

**Emulator-tested only.** Replaces dev21; contains everything of dev12 to dev21.
Version `v0.1.0-98-g7b13f33`. First image from a clean build with the newer toolchain.

Files: `nimblezero-dev22.nzu` (update file), `nimblezero-next-dev22.img.xz` (image;
flashing erases the card), `dev22-server/index` (for the online update test).

**Package set 0.2 with phase 4 is published** (2026-11-28, both `packages` branches;
download through the Store's addresses checked). Its added sources are two release
assets still to be uploaded (see "Publishing" below).

## What changed

- **Toolchain**: Bootlin bleeding-edge 2025.08-1, gcc 15.1 (was 14.3); glibc stays 2.41,
  so apps built for the SDK's notes still run. Kernel with nftables.
- **Bluetooth**: BlueZ 5.79 as the package `nz-bluez` (with D-Bus, `nz-lib-dbus`).
  Services has a third row, **Bluetooth**: on/off switches the radio (rfkill) and the
  service; off stays off after a restart. Without BlueZ the row says so and does nothing.
  `nz-admin bluetooth on|off|status`. Python: `nz-python3-bleak`, `nz-python3-dbus`
  (dbus and gi).
- **Camera**: Raspberry Pi's libcamera 0.8 (the version M5Stack's camera apps are linked
  against), rpicam-apps 1.15 (`rpicam-still`, `rpicam-vid`, `rpicam-hello` ...),
  picamera2 0.3.39 (without its DRM and Qt previews), OpenCV 4.13 with ffmpeg, V4L2,
  JPEG and PNG, and the Python module cv2.
- **Media and radio**: mpv 0.40, GStreamer 1.24 (base, good, libav plugins), SDL2_mixer
  2.8.1, SoX, FluidSynth, PortAudio; RTL-SDR with rtl_433, HackRF, FFTW.
- **Network tools**: tcpdump, nmap, arp-scan, nftables, ebtables, brctl, iwconfig,
  lldpd, dnsmasq (dnsmasq and lldpd do not start at boot); Wireshark's tshark; scapy;
  Wi-Fi audit tools (aircrack-ng, reaver, hcxtools, hcxdumptool).
- **GPIO**: libgpiod 2 with its tools, Python gpiod, RPi.GPIO, gpiozero.
- **Phase 3 leftovers**: OpenSSH client in the base system (`ssh`, `scp`, `sftp`,
  `ssh-keygen`; the server stays Dropbear; `scp` to the device keeps working),
  `libtinfo.so.6` and `libncurses.so.6` for Debian apps, tmux, git, dosfstools, acl,
  setcap, fbset, dtc, usb_modeswitch, sshpass, kbd, rfkill, Tesseract (English), ZBar,
  yt-dlp, pypinyin, PyMuPDF (old interface only), Noto Color Emoji, more Python modules
  (yaml, psutil, wcwidth, h2, h11, aiofiles, cachetools, jsonschema, markdown-it).
- Base-image names now carry versions in their Provides (an app that needs
  `libasound2 (>= 1.0.18)` installs; before, dpkg left such an app unconfigured).
- **M5Stack's list: 185 of 243 apps can be installed (was 148).** Still missing, mostly:
  systemd (8 apps), NetworkManager (8), X11/Wayland/GPU stacks, Node.js, VLC, librime,
  aiortc, raspi-utils, pyte, multimon-ng; see `docs/results/next-dev22/m5-drift.tsv`.
- Package set 0.2: 92 packages new or changed (clean build), 3 kept, 7 carried over.
  `nz-lib-libidn2` moved into the base system (curl and wget use it now); the old
  package is carried over unchanged so that systems that have it keep a valid index.

## Emulator results (`docs/results/next-dev22/`)

- `tests/compat/phase4.script` with fixture disk (`make-fixtures4.sh`): 40/41; the one
  failure was the test itself (it read a version that dbus-python does not record);
  corrected and rerun: 26/26. BlueZ and D-Bus install and start, `bluetoothctl` reaches
  the service (the emulator has no radio), the Services row switches it; libcamera 0.8
  and rpicam-apps start, picamera2 and cv2 import; mpv and GStreamer play generated
  sound to a null output; rtl_433, hackrf_info, tcpdump, nmap, nft, tshark run; GPIO
  tools see the emulated chips; five M5Stack apps that need the new packages installed
  from M5Stack's index (airsim-cardputer, asciicam, cz-peers, rtl-sdr-receiver, zerosdr).
- Regression: `sftp.script` 32/32, `pipewire.script` 34/34, `nz-player.script` 27/27.

## What to check on the device

1. Update from dev21 with `nimblezero-dev22.nzu` (or flash the image); the launcher,
   footer symbols, Wi-Fi/Bluetooth icons and key repeat as in dev19-dev21.
2. `ssh zero@<address>` and `sftp zero@<address>` from the PC still work; `scp file
   zero@<address>:` too (scp is now OpenSSH's).
3. Store > Dependencies > BlueZ; then Services > Bluetooth
   on, and `bluetoothctl` then `show` (is there a controller?) and `scan on`. This is the
   first test of the Bluetooth chip with this system.
4. If a camera is connected: `rpicam-hello --list-cameras`,
   `rpicam-still -o /tmp/t.jpg`.
5. install one or two M5Stack apps that could not be
   installed before (for example zerosdr, cz-peers, asciicam) and start them.

## Publishing

- Done: set 0.2 in NimbleZero-dependencies (95 files, `source-info/` with licences, build
  configuration and package definitions) and Snake 0.2.2 in NimbleZero-apps.
- To do (owner; this environment cannot create releases): a release `sources-0.2` in
  NimbleZero-dependencies with `nimblezero-0.2-sources-2026-11-28-part1.tar` and
  `-part2.tar` (sources of the 124 new or changed packages, 631 MB; SHA-256 in
  `0.2/source-info/README.md`, which links to that release).
