# Test image next-dev6 (2026-11-22): one system volume

`images/nimblezero-next-dev6.img.xz` (replaces dev5, which differs only in the Store fix
below), package set `0.2.0~dev3`. **Emulator-tested only**
(the emulator has no sound card: loudness, the chip's mixer and the scale are untested).

Flash over the dev4 card (data kept). Open the Store: it offers to update the installed
packages to the new set; take it (everything installed is downloaded again, because a
package set belongs to one image).

## Store fix in dev6

Reported 2026-11-22: with a newer Media Player installed by hand than the one in the
Store, the Store wanted to "update" (downgrade) it. Now an update is offered only when
the Store's version is newer; the app's page says "The Store has an older version".
Not covered: a package rebuilt for a new package set under the same version number is
not recognised as an update.

## What changed

Decided 2026-11-22: **one volume everywhere.**

- The system volume is the sound service's output volume (hearing-shaped scale).
- The sound chip's own mixer is set to a fixed level, 80 % of its range (what was "80 %"
  in Options before), and left alone. That level is what 100 % of the system volume is.
- `nz-volume` is the one command for it: `nz-volume` prints it, `nz-volume 60` sets it,
  `nz-volume up`, `down`, `mute`. Options > Volume uses the same setting and shows the
  value in effect, also after `pactl` was used.
- Default on a fresh device: 70 %.
- PipeWire starts a new output at full volume (was 40 %) and applies the volume itself,
  without touching the chip's mixer.
- Without a sound service the chip's mixer is used, scaled below the same fixed level.

Apps should not keep a volume of their own: volume keys in an app call `nz-volume up` /
`nz-volume down`. Media Player has not been changed for this yet (its own volume still
multiplies with the system volume; leave it at 100 %).

## To check

1. Options shows a volume right away (70 % on a fresh card, otherwise your saved value).
2. With PipeWire: 100 % in Options is as loud as "80 % in Options, pactl at 100 %" was on
   dev4, not louder. 50 % sounds like roughly half. Is 100 % loud enough as the maximum?
3. `pactl set-sink-volume @DEFAULT_SINK@ 30%`, then open Options: it shows 30 %.
4. `nz-volume up`, `nz-volume mute`, `nz-volume mute` in the Terminal behave as described.
5. Remove PipeWire, install PulseAudio: same checks. **Unknown:** PulseAudio may move the
   chip's mixer itself when its volume changes; if 100 % is much louder than under
   PipeWire, that is the reason. Send `amixer` output in that case.
6. Remove the sound service: Media Player (direct output) and Options > Volume still work
   and feel like the same scale.
7. After a restart the volume is what it was.
