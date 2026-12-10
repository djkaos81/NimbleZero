# Test image next-dev27 (2026-11-29): the launcher says when packages have updates

**Emulator-tested only.** Replaces dev26; contains everything of dev12 to dev26.
Version `v0.1.0-122-g60bf485`. Package set 0.2 unchanged.

Files: `nimblezero-dev27.nzu` (update file), `nimblezero-next-dev27.img.xz` (image;
flashing erases the card), `dev27-server/index` (for the online update test).

## Why

After updating to dev25/26 the sound stopped: the installed PipeWire package was from
before, and nothing said that an update for it was waiting in the Store (owner's report,
2026-11-29). Owner's decision: a notice after a system update (option 1); package updates
as part of the system update (option 2) only if mismatches keep happening.

## What changed

- On the **first start of a new system version**, the launcher checks in the background:
  it waits for the network (up to three minutes), fetches the Store's lists and counts
  what the Store's update would install. If there is anything, the footer says
  **"Updates for N packages: open the Store"**. The notice stays until the Store is opened
  (the Store then shows the list as usual). Later starts of the same version check
  nothing. Without a network the check is tried again at the next start. A freshly
  flashed card only records its version.
- `/usr/lib/nz/nz-update-check` does the check; the version it last saw is in
  `~/.local/state/nz/system-serial`.

## Emulator results (`docs/results/next-dev27/`)

- `update-notice.script` 35/35 (new; fixture `make-fixtures-upgrade.sh`): the first start
  records the version and shows nothing; the same version again: nothing; a new version
  with five packages to update: the notice in the footer, still there after other keys,
  gone once the Store is opened (which offers the updates), nothing at the next start.
- `screenshot.script` 40/40 (launcher footer messages unchanged).
- The first run of the new script failed 6 checks because the test restarted the
  launcher the wrong way (the console falls back to a login prompt when the launcher
  ends); corrected in the script.

## What to check on the device

1. Update with `nimblezero-dev27.nzu` (from dev26 or earlier), with Wi-Fi on.
2. Within a minute or two of the launcher appearing, if any installed package has a newer
   version in the Store: the footer shows the notice. Open the Store: it offers them.
3. Restart the device: no notice. The check runs once per system version; the Store
   itself still offers pending updates every time it starts.
