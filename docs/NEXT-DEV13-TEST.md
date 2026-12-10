# Test image next-dev13 (2026-11-25): Store list

**Emulator-tested only.** Replaces dev12: it contains everything of dev12 (video memory,
see `NEXT-DEV12-TEST.md`, whose checks apply unchanged) plus one fix.

Files: `nimblezero-dev13.nzu` (update file), `nimblezero-next-dev13.img.xz` (image;
flashing erases the card). Version `v0.1.0-57-g060b376`.

## The fix

Found on hardware (dev11/dev12): the Store's M5Stack list showed rows made of description
text ("ole on your phone, where a QR code o", ".", ...) after some apps.

Cause: since dev11 the Store joins the lines that continue a field of M5Stack's index
(needed for long dependency lists). That also joined the long text under a description
into one line of up to several hundred characters; the list program reads lines of at
most 255 characters and took the rest of such a line as further rows.

Now: the description is its first line (the summary) again, and the list program drops
the rest of a line that is too long instead of showing it as rows.

## Update

    scp -O nimblezero-dev13.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev13.nzu
    sudo nz-admin system restart

## What to check

- Store > M5Stack apps: scroll through the list; every row is an app name with a version
  or "+N" (the number of packages that would be downloaded with it). The rows after
  nook-cardputerzero, octet, piano-zero, landevil, lofibox-cardputer-zero and m-pocket
  were the ones affected.
- The bottom line shows the summary of the selected app, cut at the width of the screen
  (39 characters). Not changed here.
- Then the checks of `NEXT-DEV12-TEST.md`, section 2.

Emulator: `tests/compat/store-list.script` with M5Stack's list of 2026-11-23 (163 apps),
screenshots in `docs/results/next-dev13`.
