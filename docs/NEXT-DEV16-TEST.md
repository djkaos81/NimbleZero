# Test image next-dev16 (2026-11-26): M5Stack apps that restart the M5 launcher, relative Exec

**Emulator-tested only.** Replaces dev15; contains everything of dev12 to dev15. The
system's Store is 0.2.1 (the one a dev15 device got through the Store's own update).

Files: `nimblezero-dev16.nzu` (update file), `nimblezero-next-dev16.img.xz` (image;
flashing erases the card). Version `v0.1.0-67-g7681b6b`.

## Confirmed on hardware with dev15 (owner, 2026-11-26)

- The Store's own update works (0.2.0 to 0.2.1).
- With PipeWire installed, Flight Club and M5Stack's Piano have sound.

## Found on hardware with dev15, fixed here

Installing **CZ Weather** (czweather 1.2.1):

1. **M5Stack's launcher started during the installation and fought NimbleZero's launcher
   for the screen** (until a restart). The app's install script ends with
   `systemctl --user restart APPLaunch.service`. On M5Stack's system that makes the
   running launcher read its app list again. Our stand-in for `systemctl` started the
   launcher although it was not running, and as root.
   Now: that unit is started only when the M5 launcher is the chosen launcher (the same
   test that decides who gets the screen at start). `try-restart` restarts only what is
   running. `--user` from an install script means the user of the screen, so a running
   M5 launcher is restarted as that user and not started a second time.
2. **CZ Weather did not start: exit status 127.** Its launcher entry says
   `Exec=bin/czweather`, relative to M5Stack's launcher directory. NimbleZero's launcher
   now starts entries from `/usr/share/APPLaunch/applications` in `/usr/share/APPLaunch`
   unless the entry names a directory itself. One other app in the pool has such an
   entry (run-kanstl).

Also: dpkg no longer warns "info file ... not associated to any package" on every
install (leftover files in the image from earlier builds).

## Update

    scp -O nimblezero-dev16.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev16.nzu
    sudo nz-admin system restart

CZ Weather can stay installed; it starts after the update.

## What to check

1. CZ Weather starts from NimbleZero's launcher and shows the forecast (in the emulator,
   without a network, it starts and shows its "no connection" screen).
2. Install another M5Stack app while NimbleZero's launcher is the chosen one: the M5
   launcher does not appear.
3. If you use the M5 launcher (Options > Launcher at start: M5): installing an app from
   the Store makes it read its list again, and there is still only one of it. In the
   emulator this ran with a stand-in for M5Stack's launcher, not the real one.

Emulator: `tests/compat/m5-app-install.script`, `store-update.script`; results in
`docs/results/next-dev16`.

## Reported from hardware with dev16 (owner, 2026-11-26)

- CZ Weather works.
- Sample of M5Stack apps: **mod-player works; flagpi ("Semaphore") works; Zero Desk works**,
  with quirks because it is written for M5Stack's environment (not specified further);
  **Zero Music works**, but longer song titles are displayed wrongly.
  Noted, not to be fixed now (owner): the Zero Music title display.
- Still untested from the sample: wallpaper, telega, zerosend, lofibox-cardputer-zero,
  cardputer-remote, mimo-talk.
