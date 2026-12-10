# Test image next-dev15 (2026-11-25): Store polish, the Store's own update

**Emulator-tested only.** Replaces dev14; contains everything of dev12 to dev14.

Files: `nimblezero-dev15.nzu` (update file), `nimblezero-next-dev15.img.xz` (image;
flashing erases the card). Version `v0.1.0-63-gff7907b`, Store 0.2.0.

## What changed (owner decisions of 2026-11-25)

- **The summary of the selected row is the line above the footer** (was under the title),
  in the Store, Options and Services. Style guide updated.
- **An app's page keeps the title "Store".** The app's name is the first line of the page.
- **No console between screens.** Each screen of the Store stays until the next one is
  drawn (Tab between sections, opening a page, install). In the emulator the pictures
  taken right after Tab show Store screens; whether a flash is still visible on the real
  display is for the hardware test.
- **The Store updates itself.** Every system image brings the current Store. The same
  Store is also in the apps repository as the package `nz-store`, which is not listed.
  When the Store starts and the repository has a newer one, it asks: "Store x is
  available / Update the Store now / Later". The update is installed into
  `/opt/nz-store` (never over the system's files) and the Store starts again as the new
  one. After a system update whose own Store is as new or newer, the installed one is
  removed and the system's is used again. A Store made for a newer system is not offered
  to an older one.
- **M5Stack app titles:** M5Stack's list has no title for an app, only the package name
  and a description, so the list keeps the package names. (M5Stack's own apps, which come
  from another list, do have titles: "M5 Launcher", "Compass", ...)

## Found on hardware: no sound in Flight Club and M5Stack's Piano

Cause (confirmed with the owner's output: `nz-libpulse` installed, `pactl info`:
connection refused): **no sound service was installed.** These apps play through the
sound service; they ask only for the client tools (`pulseaudio-utils`), and our package
for those (`nz-libpulse`) does not bring a service with it. The Media Player has sound
because it uses the sound chip directly.

**Fixed 2026-11-25, in the repositories, no new image** (owner: PipeWire is the default):

- `nz-libpulse` 0.2.2 says that it wants a sound service (`NZ-Wants: nz-pipewire |
  nz-pulseaudio`). Of M5Stack's 163 apps, 13 accept only PipeWire and none needs
  PulseAudio itself.
- Store 0.2.1 (published as `nz-store`; a device on dev15 is asked to update its Store
  when the Store starts) installs what a package wants: PipeWire, unless PulseAudio is
  installed. It also notices installed software that lacks what it wants and offers it
  together with the package updates, so a device that already has the client library
  gets PipeWire with the next update.
- Not a plain dependency because both services need the client library themselves (its
  `pactl` sets the volume), and two packages that depend on each other cannot be
  installed one after the other. Stores before 0.2.1 ignore the new field and behave as
  before.
- PipeWire starts at full volume and takes the volume set in Options (in the package
  since dev6; the 40 % seen on dev4 has not been checked again on hardware).

On the device, after the update to dev15: open the Store, accept the Store update, then
accept "Updates" (it lists PipeWire under "Installed software needs"). Then Flight Club
and Piano should have sound. Emulator: `tests/compat/sound-service.script`, 37 of 37.

## Update

    scp -O nimblezero-dev15.nzu zero@<address>:/home/zero/
    sudo nz-admin system install /home/zero/nimblezero-dev15.nzu
    sudo nz-admin system restart

## What to check

1. Store: summary line above the footer; an app's page; Tab between the sections with no
   flash of the console; install and remove.
2. Options and Services: help line above the footer.
3. The Store's own update: the repository now has Store 0.2.1, this image has 0.2.0, so
   the Store asks when it starts. First run of this on hardware.
4. After the Store update and "Updates": PipeWire is installed; sound in Flight Club and
   Piano; sound in the Media Player still works; Options > Volume changes the loudness.

Emulator: `tests/compat/store-update.script` (repository with a Store 0.2.99),
`store-list.script`, `video-memory-ui.script`; screenshots in `docs/results/next-dev15`.
The System update screens were last run on dev14.
