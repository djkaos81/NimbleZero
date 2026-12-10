# Test image next-dev25 (2026-11-29): Store updates that do not stop at one package

**Emulator-tested only.** Replaces dev24; contains everything of dev12 to dev24.
Version `v0.1.0-114-g4d68ce8`. Package set 0.2 unchanged (nothing published for dev25).

Files: `nimblezero-dev25.nzu` (update file), `nimblezero-next-dev25.img.xz` (image;
flashing erases the card), `dev25-server/index` (for the online update test).

## Why (bug B25)

On dev24 the Store's update stopped with "dpkg (nz guard): refusing
nz-lib-libgme_0.2.6_arm64.deb ... /usr/lib/libgme.so, /usr/lib/libgme.so.0", and nothing
of the batch was installed.

- dev24's system image carried libgme's two links (`libgme.so`, `libgme.so.0`) although
  the library itself is in the package. The package cut takes Buildroot's list of which
  package installed which file, and that list has only files that changed during an
  install; rebuilding libgme with the media player's patches left the links as they were.
  The published package has the links, so the guard refused it. On dev24, Media Player
  therefore cannot load libgme. dev23 was not affected.
- The Store installed every update in one dpkg call, so one refused package stopped all.

## What changed

- **Store 0.2.4: you see what an update changes before you agree.** Below "Update now" and
  "Later" there is one row per package: its name, installed version → new version, or
  "new" for something that comes along. The line above the footer shows the package's
  name and download size. Enter on a package row does nothing.
- **One package no longer stops the others.** A package whose download fails, that the
  guard would refuse, or that needs one of those, is left out; the rest are installed.
  Afterwards a screen lists what was left out, with the reason on the line above the
  footer (the first one is selected). Left-out packages are offered again at the next
  start. `/data/cache/nz-store/upgrade.log` has dpkg's output and the list of what was left
  out.
- **The system image no longer has libgme's links**, so the published `nz-lib-libgme`
  installs. The package cut now moves any such link into the package of its file and says
  so; OpenCV's links stay in the system image on purpose (the published `nz-opencv` does
  not carry them).
- `tests/check-set-vs-image.sh IMAGE DIR...` checks every package of a set against an
  image. On dev25 it finds one more: `nz-lib-libidn2` 0.2.1 is still in the set although
  libidn2 has been in the system image since dev22 (nothing depends on it; the Store
  never needs to install it; only installing it by hand from the Dependencies tab would be
  refused). Not changed in this image: owner's call.

## Emulator results (`docs/results/next-dev25/`)

- `tests/compat/upgrade-partial.script` 41/41 (new; fixture `make-fixtures-upgrade.sh`):
  five test packages, of which one contains a system file, one needs that one, one cannot
  be downloaded; the plan and the list screen, Enter on a package row, the update installs
  the two that can be (one of them new), the other three stay at their version and are
  named with their reason, the system file is untouched, the log, running it again.
- `libgme.script` 32/32 on dev25: the published `nz-lib-libgme` 0.2.6 installs, its links
  lead to the library, a generated YM2151 VGM plays (peak above 1000; the same file with
  the key off is silent), removal leaves no link. **The same script on dev24 fails** with
  the guard's message from the device (control).
- `slots/from-dev24.script` 5/5: a dev24 card refuses the package, takes the dev25 update
  file, starts from slot B with Store 0.2.4, and then installs the package and plays.
- `store-update.script` 38/38 (the Store's own update still works).
- On the host: `nz-lib-libgme` 0.2.6 and this build's 0.2.7 both export
  `gme_voice_levels` and play the YM2151 file (qemu-user); the media session's point 4.

## What to check on the device

1. Update from dev24 with `nimblezero-dev25.nzu` (Options > System update > from a file,
   or the online test with `dev25-server/index`).
2. Start the Store. It should list the pending updates, including libgme (your installed version → 0.2.6)
   (or "new 0.2.6" if libgme was never installed) and the four apps the apps session
   published (NimbleCommander 0.3.0, Text Editor 0.2.0, Image Viewer 0.2.0, NimbleTerm
   0.2.0) if they are installed. Move through the rows: the line above the footer names
   each package and its size.
3. Update now. Expected: everything installs; "The packages are up to date".
4. Media Player: a VGM or SPC file plays (libgme is installed now).
5. If something is left out: the report screen, and `/data/cache/nz-store/upgrade.log`.
