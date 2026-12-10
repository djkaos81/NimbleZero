#!/bin/sh
# Fixture disk (ext4) for tests/compat/store-upgrade-depends.script.
#   usage: make-fixtures-depends.sh PKGDIR OLD_DEB OUT.img
# /deps /apps   PKGDIR of scripts/make-packages.py (the current set)
# /extra        OLD_DEB: an older build of an app of /apps whose control has a Depends line
#               (nz-commander 0.3.0 from the apps repository's history, commit c703ad1)
set -e
P=$1; OLD=$2; O=$3; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/deps" "$W/apps" "$W/extra"
cp "$P"/deps/*.deb "$P/deps/Packages" "$W/deps/"
cp "$P"/apps/*.deb "$P/apps/Packages" "$W/apps/"
cp "$OLD" "$W/extra/"
kb=$(du -sk "$W" | cut -f1)
rm -f "$O"; truncate -s $(( (kb * 12 / 10 + 65536) / 1024 ))M "$O"
mke2fs -q -t ext4 -L NZTEST -d "$W" "$O"
echo "$O"
