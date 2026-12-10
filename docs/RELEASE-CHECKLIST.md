# Release checklist

What to do before every NimbleZero release (and, shortened, before a public test build).
Written 2026-11-28 from what v0.1.0 and the dev builds of the next version needed. Tick
the boxes in a copy for each release; leave nothing implied. **No item about the device
is done until the owner reports the result**: an emulator run is not a device test, and a
note must say which one was done.

## 1. Scope and decisions

- [ ] Every owner decision for this version is written down (`NEXT-VERSION-PLAN.md`, or
      the release's plan) and done, or moved to a later version with a note.
- [ ] Open bugs reviewed (`BUG-LIST.md`): fixed, or listed in `KNOWN-ISSUES.md` with what
      the user sees and any way around it.
- [ ] Contributions: open pull requests on the three public repositories answered; merged
      ones are also in the private tree (the public history is a separate squashed one).
- [ ] Version number chosen (`vX.Y.Z`; package set `X.Y`); no `-dirty` in the build.

## 2. Source

- [ ] SDK: `scripts/sync-sdk.sh --check <NimbleZero-SDK>` reports no difference; STYLE.md
      status line names every change of this version with its date.
- [ ] Native apps on the current kit: `nzui/` of every app in NimbleZero-apps is the SDK's
      (compare file by file); apps that are not are listed in the release notes.
- [ ] Buildroot patches in `buildroot-patches/` all listed in its README, each applies
      (`build.sh` applies them; a version bump has its hash file).
- [ ] Static checks of the project's own code, no new findings:
      `shellcheck -S warning` on the shell scripts, `cppcheck --enable=warning` on the C
      files, all C built with `-Wall -Wextra` by the target compiler without warnings.
- [ ] No secrets, no generated images, no restricted firmware in Git
      (`git ls-files | xargs du -ch | tail -1`; look at anything over 1 MB).
- [ ] `store-version` raised if anything of the Store changed (`nz-store`,
      `nz-store-backend`, `nz-store-lib.sh`).

## 3. Build

- [ ] Clean build of `nz_full_defconfig` from the tagged commit (`make clean`, then the
      build); log kept. On a small disk: build directories may be emptied with
      `scripts/prune-build.sh`, but then put licence files back
      (`scripts/restore-licences.py`) before `make legal-info`, never prune Python's build
      directory, and fix libtool archives in staging that name build paths.
- [ ] `make show-info` saved; package set cut with `scripts/make-packages.py ...
      --previous <both packages branches as published, fetched just now>`; read
      `changed.txt`, `kept.txt`, `carried.txt` (a carried package nobody makes any more:
      decide whether it stays).
      Read its "link not in Buildroot's file list" lines: each moves a link from the base
      into a package; one that moves a link the previous image had in its base needs a new
      image before that package is published (B25).
- [ ] Every published package of the set installs on the new image: no file of it is in
      the image's `nz-firmware.list` (`dpkg --nz-check` on the device, or compare the
      package contents with the list).
- [ ] Base image built with `NZ_BASE_REMOVE=<packaged-files.txt>`.
- [ ] `tests/check-image.py` passes on the image; `tests/check-kernel-config.sh` passes.
- [ ] Image size and base size compared with the previous release (big jumps explained).

## 4. Licences and sources

- [ ] `make legal-info`; `scripts/check-licenses.py out/full --json ...` passes (no package
      without a licence, nothing "nonfree", firmware listed with its terms).
- [ ] Every new package's licence read once by a person (not only the tool's field):
      fonts (OFL Reserved Font Names), firmware, data files, anything "unknown".
- [ ] Sources for every package that is new or changed since the last publication: in
      `source-info/` of the set, or as release assets when too large for Git (100 MB per
      file); `source-info/README.md` names them with SHA-256 and the release that holds
      them; that release exists and the files download.
- [ ] Image release: full source archive (legal-info `sources/`, our tree at the tag,
      Buildroot patches) attached to the release.
- [ ] Unofficial / not an M5Stack product statement in README, About screen, release notes.

## 5. Emulator tests (record in `docs/results/<release>/`)

- [ ] Release tests: `tests/run-release-tests.sh` (first boot with password, power-switch
      behaviour, second boot, erase). Since v0.2.0 (base image, package layer, a flash
      wipes the card) its first and third boot check v0.1.0 behaviour in part: the built-in
      Python/ffmpeg/PulseAudio (P, M, L), keeping data across a reflash (F1, F2), the Store
      with the 2026-11-18 index (T) and removing running system files (B1-B5: with the
      package layer, `nz-rw rm` under /usr most likely leaves a whiteout on the data partition (not checked), not an
      orphan on the system partition). Those failures are expected until the script is
      rewritten; the second boot and the erase must pass.
- [ ] Store and packages: `store-list`, `store-update`, `store-versions`, `packages*`,
      `opt-remove`, `moved-1-update`, `moved-2-repair`, `upgrade`, `upgrade-partial`,
      `libgme`; `tests/check-set-vs-image.sh` with both published sets.
- [ ] Sound: `pipewire`, `pipewire-boot2`, `sound-service`, `volume-noservice`.
- [ ] Text and screens: `fonttest`, `east-asian-text`, `display`, `launcher-input`,
      `video-memory-ui`.
- [ ] Network and services: `sftp`; subsystems: `phase2`, `phase3`, `phase4` (with
      `make-fixtures4.sh` fixtures); apps: `nz-player`, `m5-app-install`, `m5-iptv`.
- [ ] Data partition: `second-boot`, `after-reflash`, `after-erase`, `damage-*`,
      `bigcard-*`; system update: `tests/qemu-slots.py`.
- [ ] Every failure explained: a product bug (fixed and rerun) or a test mistake
      (corrected, rerun, and said so in the notes).
- [ ] M5Stack drift check with today's index: `scripts/m5-drift.sh`; `M5-APPS.md` and
      `packages/m5-drift.tsv` updated; the count goes into the release notes.

## 6. Device tests (owner; `HARDWARE-TEST-CHECKLIST.md`)

- [ ] Fresh flash on a separate test card (never the original card).
- [ ] Update from the previous release with the `.nzu` file and online (Options > System
      update), and the way back after a failed start.
- [ ] First start, password, launcher, Options, Services, Store install and removal.
- [ ] Wi-Fi from the app and from `wifi.conf`; SSH and SFTP from a PC; Network info.
- [ ] Sound (speaker, volume), key repeat, screenshot key, brightness, screen-off,
      battery and clock in the title bar.
- [ ] What is new in this release (for this version: Bluetooth controller and scan,
      camera if attached, a few M5Stack apps that need the new packages).
- [ ] Results written into the release's test note with the device, card and image.

## 7. Documents

- [ ] `RELEASE-NOTES.md`: what is new, what changed for users, known issues, what was
      tested where (emulator vs device), upgrade path, checksums.
- [ ] `KNOWN-ISSUES.md`, `BUG-LIST.md` (moved items in "Fixed"), `HARDWARE.md`,
      `BUILD.md` (toolchain), `APP-DEVELOPMENT.md` and the SDK README (C library version).
- [ ] `START-HERE.md` and the README's install steps checked against the real image (file
      names, partition names, user name, keys).
- [ ] Project documents in claude.ai updated from the repository copies.

## 8. Publishing

- [ ] Package sets: `.deb` files, `Packages` and `source-info/` pushed to the `packages`
      branches of NimbleZero-dependencies and NimbleZero-apps; downloads checked through the
      addresses the Store uses (`raw.githubusercontent.com/djkaos81/...`), index equal to
      the local one.
- [ ] NimbleZero-apps: every app that links a library of the set rebuilt against it
      (ffmpeg and friends change their sonames); the Store's own package `nz-store`
      published if devices should get the new Store before the system update.
- [ ] Main repository: public commit (squashed, no test logs), tag, GitHub release with
      `nimblezero-vX.Y.Z.img.xz`, the `.nzu` update file, `SHA256SUMS.txt`, the source
      archive; the owner creates the release (this environment cannot).
- [ ] Update index for the channel (`updates` branch, `scripts/make-update-index.sh`)
      pointing at the release's `.nzu`; checked with Options > System update on a device.
- [ ] SDK: release noted in its README ("Versions"), tag if the kit changed.
- [ ] Downloaded once from the public release and the checksum compared.

## 9. After the release

- [ ] Watch the issue trackers for the first reports; triage into `BUG-LIST.md`.
- [ ] Next version's plan started with the items moved out of this one.
