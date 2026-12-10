#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# make-store-package.sh - the Store as the package nz-store for the apps repository.
#
# Every system image brings the Store.  The same files are also published as a package,
# so that a device gets a newer Store without a system update: the Store looks for it
# when it starts and asks (it is not listed as an app: NZ-Hidden).  It installs into
# /opt/nz-store, never over the system's files; nz-store and nz-store-backend hand over
# to it while its version is the higher one (nz-store-lib.sh).
#
#   usage: make-store-package.sh OUTDIR [NEEDS_SYSTEM]
# NEEDS_SYSTEM: the lowest system serial (SERIAL in /etc/nz-release) this Store works
# on; default: the serial of this source tree.  Writes OUTDIR/nz-store_<version>_all.deb
# and OUTDIR/nz-store.stanza (the entry for the Packages index).
# Raise external/package/nz-apps/files/store-version whenever one of the three files
# changes; publish-check: a published file with the same version must be identical.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
F=$here/external/package/nz-apps/files
out=${1:?usage: make-store-package.sh OUTDIR [NEEDS_SYSTEM]}
need=${2:-$(git -C "$here" rev-list --count HEAD)}
ver=${NZ_STORE_VERSION:-$(sed -n 1p "$F/store-version")}      # NZ_STORE_VERSION: for the test fixture only
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/p/DEBIAN" "$W/p/opt/nz-store" "$out"
install -m 0755 "$F/nz-store" "$F/nz-store-backend" "$W/p/opt/nz-store/"
install -m 0644 "$F/nz-store-lib.sh" "$W/p/opt/nz-store/"
echo "$ver" > "$W/p/opt/nz-store/store-version"; chmod 644 "$W/p/opt/nz-store/store-version"
find "$W/p" -exec touch -h -d "@${SOURCE_DATE_EPOCH:-$(git -C "$here" log -1 --format=%ct -- "$F")}" {} +
cat > "$W/p/DEBIAN/control" <<E2
Package: nz-store
Version: $ver
Architecture: all
Maintainer: NimbleZero <https://github.com/djkaos81/NimbleZero>
Installed-Size: $(du -sk "$W/p/opt" | cut -f1)
Section: admin
Priority: optional
NZ-Title: Store
NZ-Hidden: yes
NZ-Needs-System: $need
Description: The Store (update of the one the system brings)
E2
deb=nz-store_${ver}_all.deb
dpkg-deb --root-owner-group -Zxz --build "$W/p" "$out/$deb" >/dev/null
{ cat "$W/p/DEBIAN/control"; echo "Filename: $deb"; echo "Size: $(stat -c %s "$out/$deb")"; echo "SHA256: $(sha256sum "$out/$deb" | cut -d' ' -f1)"; } > "$out/nz-store.stanza"
echo "$out/$deb"
