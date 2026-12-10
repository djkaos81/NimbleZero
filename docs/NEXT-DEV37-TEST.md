# Test image next-dev37 (2026-12-02): camera permissions

**Emulator-tested only** (no camera in the emulator). Replaces dev36; contains everything
of dev12 to dev36. Version `v0.1.0-157-g95afcf7`. Package set 0.2: unchanged since dev35.

Files: `nimblezero-dev37.nzu` (update file), `nimblezero-next-dev37.img.xz` (image;
flashing erases the card), `dev37-server/index` (for the online update test).

## Owner's report (2026-12-02)

- A camera app says "MIPI-CSI camera unavailable".
- B30 (Bluetooth audio stutters with Wi-Fi connected) is recorded as an open bug; the
  owner could not get the coexistence test working.

## Suspected cause and change

libcamera (behind rpicam-apps, picamera2 and M5Stack's camera apps) allocates its picture
buffers from the DMA heaps, `/dev/dma_heap/*`. On this system they were root's alone, so
an app running as `zero` cannot open the camera even when the sensor is found. Raspberry
Pi OS gives them to the `video` group; `70-nz-compat.rules` now does the same
(`SUBSYSTEM=="dma_heap", GROUP="video", MODE="0660"`; `zero` is in `video`).

Owner's diagnostic output on dev36 (2026-12-02): the sensor and the drivers are there
(`imx219` and `bcm2835_unicam_legacy` loaded, the I2C mux, `/dev/media0-3` and the video
nodes `root:video 0660`), and `/dev/dma_heap/*` were `root:root 0600`, as suspected.
`rpicam-hello` is not installed on that card (package `nz-rpicam-apps`). Whether the heap
permission was the only obstacle is for the device test to show.

## Emulator results (`docs/results/next-dev37/`)

Boot checks 28/28 with the new K0: the heaps (`linux,cma`, `default_cma_region`,
`system`) are `root:video 0660`, and `zero` can open them for reading and writing.
`tests/compat/phase4.script` carries K0 from now on.

## What to check on the device

1. Update with `nimblezero-dev37.nzu`.
2. `ls -l /dev/dma_heap/`: group `video`, `crw-rw----`.
3. Store > Dependencies > rpicam-apps (`nz-rpicam-apps`), then
   `rpicam-hello --list-cameras` (without sudo): it should list the imx219.
4. `rpicam-still -o ~/t.jpg` (without sudo); look at the picture.
5. The camera app that said "MIPI-CSI camera unavailable".
