#!/bin/sh
# Fixture disk (ext4) for tests/compat/phase4.script.
#   usage: make-fixtures4.sh PKGDIR M5_INDEX_PACKAGES M5_POOL_DIR OUT.img
# /deps /apps   PKGDIR of scripts/make-packages.py (the new package set)
# /m5           M5Stack's index and the .deb files of POOL (apps that need phase 4 packages)
# Needs mke2fs with -d (e2fsprogs 1.43 or newer); no root.
set -e
P=$1; M=$2; POOL=$3; O=$4; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/deps" "$W/apps" "$W/m5"
cp "$P"/deps/*.deb "$P/deps/Packages" "$W/deps/"
cp "$P"/apps/*.deb "$P/apps/Packages" "$W/apps/" 2>/dev/null || true
cp "$M" "$W/m5/Packages"; cp "$POOL"/*.deb "$W/m5/"
kb=$(du -sk "$W" | cut -f1)
rm -f "$O"; truncate -s $(( (kb * 12 / 10 + 65536) / 1024 ))M "$O"
mke2fs -q -t ext4 -L NZTEST -d "$W" "$O"
echo "$O"
