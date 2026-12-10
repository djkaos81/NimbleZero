#!/bin/sh
# Fixture disk (ext4) for the test of files that moved from one package to another.
#   usage: make-fixtures-moved.sh NEWDEPS NEWAPPS BEFOREDEPS OLDDEPS OLDAPPS OUT.img
# /deps /apps      the package set as it is published now (directories with Packages)
# /before/deps     the set as published before the fix (apps: link)
# /old/            the .deb files of an earlier set, as a device still has them installed
set -e
W=$(mktemp -d); mkdir -p "$W/deps" "$W/apps" "$W/before/deps" "$W/old" "$W/m5"
cp "$1"/*.deb "$1/Packages" "$W/deps/"; cp "$2"/*.deb "$2/Packages" "$W/apps/"
cp "$3"/*.deb "$3/Packages" "$W/before/deps/"; ln -s ../apps "$W/before/apps"
cp "$4"/*.deb "$5"/*.deb "$W/old/"
rm -f "$6"; mke2fs -q -t ext4 -d "$W" "$6" 400M
rm -rf "$W"; echo "$6"
