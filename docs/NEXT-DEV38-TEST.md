# Test image next-dev38 (2026-12-02): picamera2 (asciicam)

**Emulator-tested only** (no camera in the emulator). Replaces dev37; contains everything
of dev12 to dev37. Version `v0.1.0-164-g6da956a`. Package set 0.2: unchanged.

Files: `nimblezero-dev38.nzu` (update file), `nimblezero-next-dev38.img.xz` (image;
flashing erases the card), `dev38-server/index` (for the online update test).

## Owner's report (2026-12-02, dev37)

asciicam: `picam: cannot import name 'Picamera2' from 'picamera2' (unknown location)`;
the other camera app works.

## Cause

The system images since dev22 carried Python byte-code caches (`__pycache__`) of
picamera2 and gi (PyGObject), made when Python was run inside the build's target
directory for a host-side test on 2026-11-28. When the packages' files were cut out of
the base, the caches stayed, so the image still had a `picamera2` directory.
`seed-dpkg` took that as "the image provides python3-picamera2" (and python3-gi), dpkg
therefore never installed `nz-python3-picamera2`, and Python found only an empty
namespace: "unknown location".

## Change

- The image is built without `__pycache__` directories (`post-fakeroot.sh`).
- `seed-dpkg` does not count byte-code caches when it decides whether the image provides
  something.

## Emulator results (`docs/results/next-dev38/`)

Boot checks 28/28 with the new K1: no caches of picamera2 or gi, the image does not claim
python3-picamera2 or python3-gi, `import picamera2` fails until the package is installed.
`tests/compat/phase4.script` carries K1.

## What to check on the device

1. Update with `nimblezero-dev38.nzu`.
2. Store > Dependencies: install picamera2 (`nz-python3-picamera2`) if the Store does not
   offer it with the updates (asciicam asked for it, but dpkg believed it was there).
3. `asciicam` (or `asciicam --source picam`): the camera picture as ASCII art.
