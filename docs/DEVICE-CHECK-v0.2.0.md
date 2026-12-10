# Device checks still unreported before v0.2.0 (gathered 2026-12-02)

From the "What to check on the device" lists of dev22-dev37. Left out: what the owner
has reported working (Bluetooth on, pairing and keyboards, Bluetooth audio and switching,
Wi-Fi switch and names, screenshots everywhere including Media Player, camera, the
launcher's update notice after the PipeWire mismatch, Store updates since dev25) and B30
(known issue). Answer per line: works / does not / not tried.

## A. Network and remote access
1. `ssh zero@<address>`, `sftp zero@<address>`, `scp file zero@<address>:` from a PC.
2. `ping nimblezero.local` and `ssh zero@nimblezero.local` from a PC (Windows needs Bonjour
   or 10 1803+; Linux avahi/nss-mdns). Does the name answer soon after Wi-Fi connects?
3. Wi-Fi app: scan progress, list, passphrase shown as `*`, connect result; Forget (asks
   first), Reconnect; "Other network..." with a hidden network if you have one.
4. Wi-Fi country is kept after choosing a network again; Network info shows the link.

## B. Options and system
5. Brightness and Volume lists open on the current value.
6. About shows address and name; Password: a wrong current one and a too-short one each
   give a message.
7. Erase all data: only as far as the confirm and the ERASE prompt, then Esc.
8. **System update > check online** (the online path has never been reported on the
   device) and, if possible, the way back after a failed start.
9. First start after a fresh flash or Erase: password, then time zone; the clock shows
   local time once network time has run.

## C. Store and downloads
10. `dpkg -l > /dev/null` prints nothing.
11. M5Stack tab: apps that cannot be installed say what they need, with versions where
    that is the reason.
12. Download resume: install something large (nz-python3) and drop Wi-Fi for 20 s in the
    middle; "Connection lost; continuing..." and the install finishes. With Wi-Fi left
    down: reported as not downloaded after about a minute; the next try continues.
13. Bluetooth from Options when nz-bluez is missing, without Wi-Fi: a message, nothing
    half-installed (`sudo dpkg --audit` prints nothing).

## D. Apps and screens
14. Diagnostics: each tab; the Keys tab shows every key including Fn combinations; Esc on
    Keys goes back, Q leaves.
15. Snake: Q and Esc leave; the score is in the title bar.
16. Media Player: a VGM or SPC file plays (libgme).
17. One or two M5Stack apps that need the phase 4 packages (zerosdr, cz-peers, asciicam)
    install and start.
18. Title bar: are the new Wi-Fi and Bluetooth icons easy to read (dev35)?
19. Bluetooth keyboard: switched off and on again, does it reconnect by itself?
20. Optional: `rpicam-still -o ~/t.jpg` without sudo (nz-rpicam-apps), and look at it.

## Results (owner, 2026-12-02, dev37)

Works: 1, 3 (hidden network not tried), 4, 5, 6, 9, 10, 11, 13, 14, 15, 16, 18.
Not tried: 7, 19. 8: to be tested live with the release.

- 2: `ping nimblezero.local` from the PC: "Temporary failure in name resolution". Open: the
  PC side (a Linux or WSL shell without mDNS cannot resolve .local names) or the device's
  responder; to check from Windows itself and with `pidof mdnsd` on the device.
- 12: "still getting a lot of packages that fail to download or update and need to be
  retried". Open: the Store's log (`/data/cache/nz-store/upgrade.log`) says which step
  failed.
- 17: asciicam: picamera2 (its first choice) did not open the camera, so it fell back to
  OpenCV, which was not installed (it is optional in asciicam's package, not a missing
  dependency); with OpenCV installed by hand: "RuntimeError: camera read failed" (OpenCV
  reads /dev/video0, the sensor's raw output, which needs libcamera). Open: why picamera2
  fails (`asciicam --source picam` shows its error).
