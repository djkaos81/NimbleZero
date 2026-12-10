# Test image next-dev10 (2026-11-22): app compatibility phases 1 and 2

**Emulator-tested only.** Files in `images`: `nimblezero-dev10.nzu` (update file) and
`nimblezero-next-dev10.img.xz` (image; flashing erases the card).

New: package set `0.2` with fonts for Chinese/Japanese/Korean text (Noto Sans CJK
regular, medium, bold), Droid Sans Fallback, pygame, Python cryptography, libfmt 10;
software that was already there is now known under the names apps ask for; every
package has its own version; Store safeguards. M5Stack's list of 2026-11-22: 76 of 136
apps can be installed (63 before). The full table: `M5-APPS.md`.

## 1. Update from dev9

    scp -O nimblezero-dev10.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev10.nzu
    sudo nz-admin system restart

Then `sudo nz-admin system status`: `last=ok`, `version=v0.1.0-43-g6d113dc`.

**Right after this update, open the Store once and accept the update of the installed
packages.** Until then, anything written in Python does not work. Reason: dev10 reads
the new package set, and part of Python (its compiled modules) moved from the system
image into the Python package, where it belongs. The old Python package does not have
those files. This happens once, at this step.

The update downloads every installed package again, also once. From now on a package is
downloaded again only when it changed.

## 2. What to look at

- Store > Dependencies: "Noto Sans CJK fonts", "Droid Sans Fallback font", "pygame",
  "Python cryptography", "libfmt" are listed.
- Store > M5Stack apps: the list under "Can be installed" is longer. Apps that became
  installable with this set, good candidates for a first look:
  sudokuzero, flagpi, hamlog, zsynth (pygame); xianjian1-zero, zero-music (CJK font);
  telega (libfmt, CJK font); amiibo-sim, nfcqsl (cryptography); cardputer-player,
  geminilive (names only).
- An app's page lists what will be downloaded with it before you confirm.
- Whether the apps start and work is exactly what the emulator could not show: none of
  them was started there.

## 3. Things to know

- The CJK fonts are a 34 MB download (57 MB installed); they come only with apps that
  ask for them.
- Three apps (kesha-llm, meshcore-zero, meshterm) ask for Python older than 3.14.
  Debian 13 has Python 3.13, this system 3.14. They are listed as installable by the
  Store (it compares names only) but the install stops with a message. Decision needed
  for phase 3: build Python 3.13 to match Debian 13.
- Still open from earlier: online update test (dev9), cold start and way back (dev8).
