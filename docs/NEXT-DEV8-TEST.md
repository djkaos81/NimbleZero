# Test image next-dev8 (2026-11-22): two system slots, update from a file

Files: `images/nimblezero-next-dev8.img.xz` (the image) and
`images/nimblezero-dev8-update.nzu` (an update: the same system, one commit newer, so the
version differs). **Emulator-tested only**, and the emulator has no Raspberry Pi firmware:
the harness did what the firmware is documented to do. Whether the firmware in the
Cardputer Zero does it is exactly what this test is for.

**Flashing dev8 erases the whole card** (settings, apps, files). That is the rule from
now on; new versions are meant to arrive through the update. Design: `SYSTEM-UPDATE.md`
in the repository's `docs`.

## 1. Does it start at all?

Flash, start, set a password and Wi-Fi (SSH is needed below). Then over SSH:

    sudo nz-admin system status

Expected: `running=A`, `default=A`, and **no** line starting with `firmware=started from
the first partition`.

- If that `firmware=` line is there: the firmware ignored `autoboot.txt` and used the
  safety copy on the first partition. Stop here and send me the output.
- If the device does not start at all: reflash dev7 and tell me what the screen and LED did.
- `firmware-partition=` / `firmware-tryboot=` lines, if present, are useful: send them.

## 2. Install the update

Copy the update file to the device (from the PC, in the folder with the file; `-O` is
needed with current Windows/macOS `scp`):

    scp -O nimblezero-dev8-update.nzu zero@<address>:/home/zero/

Then on the device:

    sudo nz-admin system install /home/zero/nimblezero-dev8-update.nzu
    sudo nz-admin system status

The install writes and re-reads about 450 MB: expect one to three minutes. Expected at
the end: `Installed. Restart to start ...`, and in the status `pending=B ...`.

## 3. Restart into it

    sudo nz-admin system restart

Expected: the device restarts and comes up normally. Then:

    sudo nz-admin system status
    cat /etc/nz-release

Expected: `running=B`, `default=B`, `last=ok: ...`, and a `VERSION=` that ends in
`g930cf27` (the image itself is `g8b3b161`). Settings, Wi-Fi and installed apps are as
before.

**If instead `running=A` and `last=failed: ...`:** the one-time "try" start is not done
by this firmware. Send me the status output. To learn whether plain slot switching
works, install again (step 2) and then:

    sudo nz-sysupdate restart --no-try

This makes slot B the default without a way back by itself; if the device then does
not start, the card has to be reflashed.

## 4. Stays there

Switch off with the power switch, switch on: `running=B` still.

## 5. The way back (the real point of two slots)

Install the same update again (it goes into slot A now), then damage it on purpose and
try to start it:

    sudo nz-admin system install /home/zero/nimblezero-dev8-update.nzu
    sudo dd if=/dev/zero of=/dev/mmcblk0p5 bs=1M count=16
    sudo nz-admin system restart

Expected: the device does not come up (dark or stuck screen). Wait half a minute, then
switch it off and on with the power switch. It must start the working system (slot B)
and show "The system update did not start. The previous version is running." during the
start; `sudo nz-admin system status` then has `running=B` and `last=failed: ...`.

## Also worth a look

- Install a few apps before step 2; they should work after step 3 (the package layer is
  checked against the new system at that start, which takes a few seconds once).
- First start after flashing: "First start: preparing storage..." as before.
