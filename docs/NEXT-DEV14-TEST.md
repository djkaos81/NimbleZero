# Test image next-dev14 (2026-11-25): Store, Options and Services in the style guide's look

**Emulator-tested only.** Replaces dev13: it contains everything of dev12 and dev13
(video memory, Store list fix; their checks apply unchanged).

Files: `nimblezero-dev14.nzu` (update file), `nimblezero-next-dev14.img.xz` (image;
flashing erases the card). Version `v0.1.0-60-gb7a3bc6`.

## What changed

Owner decisions of 2026-11-25:

- **Style guide:** the title bar holds the app's name only. Sections are a row of tabs of
  their own under the title bar (`STYLE.md`, section "Tabs").
- **Store:**
  - title `Store`; under it the tabs `NimbleZero`, `M5Stack`, `Dependencies`; Tab goes to
    the next one;
  - the right column shows the **version** (was: the number of packages an install would
    download). Installed apps show their version, or `update` when the Store has a newer
    one. M5Stack's own apps (launcher, Compass, ...) have no version in their list and
    show `latest`;
  - the **summary** of the selected app is on the grey line above the list. A summary
    longer than the screen rests for a second and then moves sideways;
  - an app's page has the app's name as its title; what would also be downloaded is
    listed with sizes;
  - installing, removing and updating show a progress screen with the current step and
    end with a message (`Hello is installed`, or what went wrong) and `Press a key`. The
    full output of the tools is in `/tmp/nz-store.log`. Removing asks first.
- **Options, Services, System update** use the same list program and have the same look:
  battery and clock in the title bar, 13 rows, values in light blue, help for the selected
  row above the list, key hints only in the footer. Z / C now move by one screenful (was
  8 rows). Services: switching SSH and setting the clock end with a message screen.

Not changed yet (they still print text on the console): Wi-Fi setup, and in Options the
password, "Erase all data", "About" and the download of a system update. The launcher
itself, Diagnostics and Snake are not on the kit either.

## Update

    scp -O nimblezero-dev14.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev14.nzu
    sudo nz-admin system restart

## What to check

1. Store: the three tabs, Tab goes round; the M5Stack list has no rows of description
   text; versions at the right.
2. Select an app with a long summary (pocket-lorascan, m-pocket): the grey line moves
   after a second and starts again when you move on.
3. Install and remove an app: progress screen, then the message. Battery and clock are
   in the title bar (the emulator has no battery, so the battery symbol is unseen so far).
4. Options and Services: look and keys; Options > Video memory still works
   (`NEXT-DEV12-TEST.md`, section 2).
5. The screen switches off after the time set in Options while a list is open, and the
   first key only wakes it. Not testable in the emulator.

Emulator: `tests/compat/store-list.script` (M5Stack's list of 2026-11-23, install of a
test app through the screens), `tests/compat/video-memory-ui.script`,
`tests/slots/ui-update.script`; screenshots in `docs/results/next-dev14`.
