# Test image next-dev9 (2026-11-22): online system update

**Emulator-tested only** (the download was tested against a local folder, not GitHub).

Files in `images`:

- `nimblezero-dev9.nzu` - dev9 as an update file. A device on dev8 gets to dev9 with
  it, without flashing.
- `nimblezero-next-dev9.img.xz` - dev9 as an image, for a card that is not on dev8 yet
  (flashing erases the card).
- `dev9-server/` - a folder with the newer version (`nimblezero-dev9-update.nzu`,
  v0.1.0-40-gfe3c9e7) and its announcement (`index`). Nothing is published for this test
  (owner decision): the PC plays the update server over Wi-Fi.

New in dev9: Options > System update; `nz-admin system check` and `system update`; the
update file and its checksum are announced in a small text file per channel.

## 1. From dev8 to dev9 without flashing

On the PC, in the folder with the file:

    scp -O nimblezero-dev9.nzu zero@<address>:/home/zero/

On the device:

    sudo nz-admin system install /home/zero/nimblezero-dev9.nzu
    sudo nz-admin system restart

After the restart `sudo nz-admin system status` should show the other slot running,
`last=ok`, and `version=v0.1.0-39-gc106808`. Settings and apps are as before.
`rm /home/zero/nimblezero-dev9.nzu` afterwards.

## 2. Online update from the device (PC as the server)

On the PC (same Wi-Fi as the device), in a terminal in the folder `images\dev9-server`:

    python -m http.server 8000

(`py -m http.server 8000` if `python` is not found. Allow it on private networks if
Windows asks.) Find the PC's address with `ipconfig` (IPv4 address of the Wi-Fi adapter).

On the device, over SSH, tell the updater to use the PC (this lasts until the next
restart; it is a test switch, a normal device asks GitHub):

    echo 'http://<PC address>:8000/' | sudo tee /run/nz/sysupdate-test
    sudo nz-admin system check

Expected from the check: `current=v0.1.0-39-gc106808`, `available=v0.1.0-40-gfe3c9e7`,
`bytes=34242560`. Then on the device itself: Launcher > Options > System update.

Expected:

1. "Running: v0.1.0-39-gc106808", "Checking...", then a menu titled "New: v0.1.0-40-..."
   with "Download and install  32 MB" and "Not now".
2. Enter: "Keep the device on..." and progress lines (Downloading with per cent,
   Writing system, Checking system, Writing start files, Checking start files,
   Installed). A few minutes in all.
3. A menu "Update installed": "Restart now" / "Later". Restart now.
4. After the restart: Options > About shows v0.1.0-40-gfe3c9e7. (To see "This is the
   latest version.", set the test switch again as above and open System update.)

Also worth trying:

- "Later" at step 3, then Options > System update again: it shows the waiting update
  with "Restart now / Later / Forget this update".
- Stop the server on the PC (Ctrl+C) and open System update: a message that the server
  cannot be reached.
- After the update, without the test switch (it is gone after the restart), System
  update asks GitHub, where nothing is published yet: it should say that the server
  cannot be reached... which is the honest answer for now.
- The same from the command line: `sudo nz-admin system check`.

## Still open from dev8

- Step 4 (cold start stays in the new slot) and step 5 (way back after a slot that
  cannot start) of NEXT-DEV8-TEST.md, if not done yet. The commands of step 5 work the
  same on dev9; the partition to damage is the system partition of the slot that is
  NOT running: `/dev/mmcblk0p5` when `running=B`, `/dev/mmcblk0p6` when `running=A`.
