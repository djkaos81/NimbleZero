# Test image next-dev26 (2026-11-29): the Store checks versions; Bluetooth offers its package

**Emulator-tested only.** Replaces dev25; contains everything of dev12 to dev25.
Version `v0.1.0-120-g2d85ab6`. Package set 0.2 unchanged (nothing published).

Files: `nimblezero-dev26.nzu` (update file), `nimblezero-next-dev26.img.xz` (image;
flashing erases the card), `dev26-server/index` (for the online update test).

## What changed

- **Store 0.2.5 checks version requirements.** Until now the Store matched dependencies
  by name only, and dpkg stopped an install whose version requirement was not met. Now:
  - something installed counts only at a version that meets the requirement;
  - otherwise a package of the list that meets it is installed (or updated);
  - otherwise the app is listed as not available, with the requirement, for example
    "Not available: python3 (<< 3.14)".

  Version order is Debian's (the same answer as dpkg for 1296 test pairs). M5Stack's list
  of 2026-11-28: 185 of 243 apps can be installed, as before; the separate check the
  compatibility report used agrees app by app.
- **Services > Bluetooth without its package** asks "Bluetooth needs the package nz-bluez.
  Download 2.4 MB and install it?" (the size includes what it needs). Enter installs it
  the way the Store does and switches Bluetooth on; Esc changes nothing. Without Wi-Fi the
  message says why it was not installed.
- Services' footer uses the key symbols (↵ ⎋).
- **B24** (screenful of "info file ... not associated" warnings from dpkg, dev9): not
  reproduced on this image, also not after installs and removals. Please check on the
  device: `dpkg -l > /dev/null` should print nothing.

## Emulator results (`docs/results/next-dev26/`)

- `resolver.script` 43/43 on the delivered image (new; fixture `make-fixtures-resolver.sh`,
  with nz-bluez and its four libraries from the published set): the list names the
  requirement an app cannot meet; an app that needs libv (>= 2.0) brings the library
  that provides 2.0, not the one with 1.0; libc6 (>= 2.41) met, (<< 2.30) refused; a choice
  of two met by the second; B24 checks before and after installs; Services: the
  question with 2.4 MB, Enter installs nz-bluez with dbus, glib, expat and libffi,
  bluetoothd runs, "Bluetooth is on", the row shows on.
- On the image before the last two changes to the Bluetooth question (`g7dc72e7`, same
  Store code): `upgrade-partial` 41/41, `store-update` 38/38, `phase4` 45/45.
- Host: the resolver's version order against `dpkg --compare-versions`, 1296 pairs, with
  the device's busybox awk (under qemu-user), mawk and gawk: no difference. All 102
  packages of both published indexes resolve with versions as without (same install
  lists).
- Found and fixed during these runs: `dpkg-query` takes no octal escapes in its format
  (the first build saw nothing installed); the question's second line had the size twice.

## What to check on the device

1. Update with `nimblezero-dev26.nzu` (from dev25, or dev24).
2. `dpkg -l > /dev/null` prints nothing (B24).
3. Services > Bluetooth, if nz-bluez is not installed (remove it in the Store's
   Dependencies tab first if it is and nothing needs it): the question, then Enter. With
   Wi-Fi: it installs and Bluetooth is on. Try once without Wi-Fi too: a message, nothing
   half-installed (`sudo dpkg --audit` prints nothing).
4. Store: the M5Stack tab lists the apps that cannot be installed with what they need,
   now with versions where that is the reason.
5. Anything from the dev25 note not done yet (the update list, libgme, Media Player).
