# Test image next-dev28 (2026-11-29): downloads that survive a poor connection

**Emulator- and host-tested only.** Replaces dev27; contains everything of dev12 to dev27.
Version `v0.1.0-125-gb53c6b6`. Package set 0.2 unchanged.

Files: `nimblezero-dev28.nzu` (update file), `nimblezero-next-dev28.img.xz` (image;
flashing erases the card), `dev28-server/index` (for the online update test).

## Why

On the device several packages of one Store update failed to download (PipeWire among
them) and worked after a couple of retries (owner, 2026-11-29). The downloads used
`curl --retry 3`, which does not retry a connection that drops mid-file, did not continue
a partial file (it was deleted), and had no stall detection.

## What changed

- **Every Store download** (installs, updates, M5Stack apps, and the Bluetooth install
  from Services, which goes through the Store) now:
  - continues a partial file where it stopped instead of starting over;
  - ends a transfer that stalls (under 1 KB/s for 30 s) and continues it;
  - tries up to eight times, waiting for the network in between (it gives up after a
    minute without any network);
  - keeps the partial file when it gives up, so the next attempt (or the next Store run)
    continues it;
  - checks the whole file against the list's checksum at the end; a kept part that does
    not match is downloaded once more from the start.
- The Store's lists: three retries.
- **System update** (Options > System update): the same continuing tries around its
  download (it already kept a partial file between runs); its index: three retries.
- Store 0.2.6.

## Results

- Host, `tests/net/fetch-test.sh`: the Store's download code with the device's own curl
  (8.20, under qemu-user) against a test server that cuts connections, stalls, and
  ignores range requests. All six cases end with the right file; the server's log shows
  each retry continuing from where the connection broke (300 000, 600 000, 900 000
  bytes...), a part kept by an earlier run continued, and "not found" not retried. The
  system update's download loop: the same with the cutting server.
- Emulator (`docs/results/next-dev28/`): `upgrade-partial` 41/41, `resolver` 43/43
  (includes the Bluetooth install from Services), `store-update` 38/38,
  `slots/online-resume` 4/4 (a kept part of the system update continued, a wrong one thrown away). The emulator has no network, so these check that nothing
  else changed; the network behaviour is the host test's.

## What to check on the device

1. Update with `nimblezero-dev28.nzu`.
2. Install something large from the Store (for example nz-python3, about 13 MB) on a weak
   Wi-Fi signal, or interrupt Wi-Fi in the middle from a PC over SSH
   (`sudo nohup sh -c 'ip link set wlan0 down; sleep 20; ip link set wlan0 up' &`; the SSH
   session drops with it and comes back): the progress
   screen shows "Connection lost; continuing..." and the install finishes.
3. The same with Wi-Fi left down: after about a minute the package is reported as not
   downloaded; start the install again with Wi-Fi up: it continues where it stopped.
