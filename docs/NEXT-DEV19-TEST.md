# Test image next-dev19 (2026-11-27): key symbols, Wi-Fi and Bluetooth in the title bar

**Emulator-tested only.** Replaces dev18; contains everything of dev12 to dev18.
Version `v0.1.0-83-g373a169`. Kit from NimbleZero-SDK `199a70a`.

Files: `nimblezero-dev19.nzu` (update file), `nimblezero-next-dev19.img.xz` (image;
flashing erases the card), `dev19-server/index` (for the online update test).

## What changed

- **Footers show keys as symbols**: `↵:open  ⇥:next  ⎋:back`. Letter keys stay letters.
  Every screen gets this: launcher, Store, Options, Services, System update.
- **Title bar**: one cell between the battery level and the clock. **Wi-Fi** and
  **Bluetooth** icons left of the battery:
  - not shown at all when that radio is off;
  - Wi-Fi on but not connected: grey fan with an x; connected: white arcs for the signal
    (dot only = weak, up to three arcs = excellent), the missing arcs grey;
  - Bluetooth on: grey rune; connected: white rune with a dot at each side.
- **The launcher** now draws its title bar, rows and footer with the kit, so it looks
  like every other screen (charging shows the bolt, not a `+`).
- Help line above the footer for the kit's Options screen (apps that use the kit).

## Emulator results

- `tests/compat/east-asian-text.script`: 30/30 (Options, footers with symbols, font test).
- The emulator has no battery, Wi-Fi or Bluetooth, so only the clock shows there. The
  icons were checked in the desktop simulator with test values
  (`docs/results/next-dev19/sim-*.png`).

## What to check on the device

1. **Wi-Fi icon**: connected, does the number of arcs match the signal (move away from
   the router)? Switch Wi-Fi off in Options (if offered) or `ip link set wlan0 down`:
   the icon must disappear. Not connected (wrong network): grey fan with x.
2. **Bluetooth**: the image has no Bluetooth service yet. The icon shows if the kernel
   has an adapter (`ls /sys/class/bluetooth`) that is not blocked (`rfkill`); please tell
   me whether it appears.
3. **Battery and clock**: one character of space between them; while charging the bolt.
4. **Footers**: are the symbols readable on the screen at arm's length?
