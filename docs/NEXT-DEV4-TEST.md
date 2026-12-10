# Test image next-dev4 (2026-11-22)

`images/nimblezero-next-dev4.img.xz` (replaces dev3; package set `0.2.0~dev2` as before).
**Emulator-tested only.** One change against dev3:

- **Removing Media Player failed** on the device with "cannot remove '/opt': Read-only file
  system" (report of 2026-11-22). Media Player is the only package in `/opt`; when it
  goes, the package tool tries to remove the then-empty `/opt`, which is one of the
  places the package layer is attached to. `/opt` (with `/usr /etc /lib /bin /sbin`) is now
  recorded as belonging to the system, so it is left alone. Emulator: Media Player and an
  M5Stack app install and are removed by the Store, database consistent afterwards.

Everything in `NEXT-DEV3-TEST.md` still applies (tests, the power-switch test).

## Starting fresh

Deleting the partitions on a PC and flashing again does **not** erase the data partition:
its contents stay on the card, the image puts the partition back at the same place, and
the first start recognises a NimbleZero data partition and keeps it (that is the "your
data survives a reflash" feature). To erase:

- an empty file `nz-reset-data` on `NZBOOT` before the start, or
- Options > Erase all data.

## If dev3 is on the card with the failed removal

`sudo touch /opt/.keep` in the Terminal, then remove Media Player in the Store again.
(Not needed after flashing dev4 with `nz-reset-data`.)
