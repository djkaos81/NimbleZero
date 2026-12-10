# System slots and system update

Status: built and tested in the emulator (next-dev8, 2026-11-22). **On hardware (owner's
report of 2026-11-22, one Cardputer Zero, balenaEtcher): dev8 started from slot A; the
update file was installed and `nz-admin system restart` brought the device up in slot B,
confirmed (`running=B`, `default=B`, `firmware-partition=3`, `firmware-tryboot=1`,
`last=ok`).** So the firmware follows `autoboot.txt` and does the one-time try start.
Not yet reported from hardware: a cold start staying in slot B, and the way back when
the new slot cannot start. Owner decisions of 2026-11-22: two system
slots, checksum only, a flashed card starts empty.

## Card layout

| partition | contents |
|---|---|
| p1 FAT `NZBOOT` | `bootcode.bin`, `autoboot.txt` (which slot starts), `wifi.conf`, `nz-*` marker files, boot logs |
| p2 FAT `NZSLOT` | slot A: firmware, `config.txt`, `cmdline.txt`, kernel, device trees |
| p3 FAT | slot B: the same (empty in the image) |
| p5 ext4 | slot A: system, mounted read-only |
| p6 ext4 | slot B: system (empty in the image) |
| p7 ext4 `NZDATA` | data: settings, files, installed packages. Created at the first start |

p5-p7 are logical partitions (p4 is the extended partition around them). Slots are 64 MiB
+ 384 MiB each; the base system uses about 21 MB + 120 MB.

Writing an image to a card always gives empty data: the image carries the partition
table with the data partition marked "needs formatting".

In dev8 only, p1 also holds a complete copy of slot A's start files with `nz.fallback=1`
on the kernel command line: if the firmware does not follow `autoboot.txt`, the device
still starts and `nz-sysupdate status` says so.

## How a slot is chosen

`autoboot.txt` on p1, read by the Raspberry Pi firmware:

    [all]
    tryboot_a_b=1
    boot_partition=2
    [tryboot]
    boot_partition=3

A normal start uses `[all]`. A restart requested with the argument `0 tryboot` uses
`[tryboot]` once; any later start, including after a power cut, uses `[all]` again.
`nz-slot` rewrites the file as one sector in place (no FAT changes).

## Update

`nz-sysupdate install FILE` (also `nz-admin system install FILE`):

1. reads the manifest of the update file (sizes, SHA-256 of both parts);
2. writes the system to the other slot's system partition, reads it back from the card
   and compares the SHA-256; the same for the start files;
3. sets the kernel command line of that slot to its own system partition;
4. points `[tryboot]` at that slot and records "waiting" on the data partition.

`nz-sysupdate restart` restarts once into the new slot. When that start reaches the end
of the start scripts (`S97nz-sysupdate`), the slot is made the default. If the device
comes up in the old slot instead, the update is reported as failed and forgotten. The
running slot and the data partition are never written by the update.

Update file (`nimblezero-update.nzu`, built by `post-image.sh`): a tar archive of
`manifest`, `boot.xz` (slot partition image) and `root.xz` (system partition image).
About 34 MB for the base system.

## Online update (dev9)

`nz-sysupdate check` reads a small text file, the index of the device's channel, from
`https://raw.githubusercontent.com/djkaos81/NimbleZero/updates/<channel>`:

    format=1
    version=...
    serial=...      counts up with every commit; a version is offered only if this is
                    higher than SERIAL in the running system's /etc/nz-release
    bytes=...       size of the update file
    sha256=...      its checksum
    url=...         where it is (must be under github.com/djkaos81 or
                    raw.githubusercontent.com/djkaos81)

Channel: `stable` for a system built from a release tag, `dev` for any other build;
`/data/etc/nz/update-channel` overrides. `nz-sysupdate download` downloads the file to
`/data/cache/sysupdate` (a broken download continues where it stopped), compares size
and SHA-256 with the index, checks that the file is the announced version, installs it
as above and deletes the download. It refuses below 15 % battery unless charging.

Options > System update shows the running version, checks, offers "Download and
install" with the size, and after installing "Restart now / Later". An installed update
that waits can be started or forgotten there.

Publishing an update: upload `nimblezero-update.nzu` (release asset), then
`scripts/make-update-index.sh nimblezero-update.index URL` and commit the result as the
channel's file in branch `updates`.

Installed packages live on the data partition; after an update the package layer is
checked against the new system as before (`rebase` in `S12nz-data`).

## Not done yet

- Whether the first partition still needs its own copy of `start.elf` (kept for now).
- Package sets after an update: the Store offers changed packages as before; an update
  that changes the package set while the device is offline leaves old packages in use.
- The first partition's files (`bootcode.bin`) are not updated.
- "Reached the end of the start scripts" is the only health check.
- Safe-mode instructions (rename `config-safe.txt`) now apply to the slot partitions.
