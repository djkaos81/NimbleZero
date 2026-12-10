#!/bin/sh
# Adds a newer Store (package nz-store, for any system) to the apps repository of a
# fixture disk made by make-fixtures3.sh.
#   usage: make-fixtures-store.sh FIXTURES.img OUT.img [VERSION]
# VERSION: default 0.2.99 (a made-up one); "real" for the version of this source tree.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd); W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp --sparse=always "$1" "$2"
v=${3:-0.2.99}; [ "$v" = real ] && v=$(sed -n 1p "$here/external/package/nz-apps/files/store-version")
NZ_STORE_VERSION=$v sh "$here/scripts/make-store-package.sh" "$W" 1 >/dev/null
debugfs -R "cat /apps/Packages" "$2" > "$W/Packages" 2>/dev/null
{ echo; cat "$W/nz-store.stanza"; } >> "$W/Packages"
debugfs -w -R "rm /apps/Packages" "$2" >/dev/null 2>&1
debugfs -w -R "write $W/Packages /apps/Packages" "$2" >/dev/null 2>&1
debugfs -w -R "write $W/nz-store_${v}_all.deb /apps/nz-store_${v}_all.deb" "$2" >/dev/null 2>&1
debugfs -R "ls -l /apps" "$2" 2>/dev/null | grep -c nz-store
