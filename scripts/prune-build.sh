#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Free disk during a long build: empty the build directories of packages that are
# completely installed, keeping Buildroot's stamp and file-list files.
# Never touches the kernel or the toolchain (other packages build against them).
B=${1:?usage: prune-build.sh OUTPUT_DIR/build}
for d in "$B"/*/; do
  n=$(basename "$d")
  case "$n" in linux|linux-*|toolchain*|host-gcc*|host-binutils*|buildroot-*|python3-[0-9]*) continue;; esac  # python3: target Python packages build with _PYTHON_PROJECT_BASE=$(PYTHON3_DIR)
  [ -f "$d/.stamp_installed" ] || continue
  [ -f "$d/.pruned" ] && continue
  find "$d" -mindepth 1 -maxdepth 1 ! -name '.*' -exec rm -rf {} +
  touch "$d/.pruned"
done
# libtool archives in staging may name a library by its path in the build directory
# (dependency_libs); point those at the installed copy in staging.
S=$(dirname "$B")/host/aarch64-buildroot-linux-gnu/sysroot
grep -rl "$B/" --include='*.la' "$S" 2>/dev/null | while read -r f; do
  sed -i -E "s#$B/[^ ']*/(lib[^/ ']*\.la)#$S/usr/lib/\1#g" "$f"
done
