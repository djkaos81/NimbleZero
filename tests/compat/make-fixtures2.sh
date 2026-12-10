#!/bin/sh
# Fixture disk for tests/compat/packages*.script: three local repositories.
#   usage: make-fixtures2.sh PKGDIR M5_INDEX_PACKAGES M5_POOL_DIR OUT.img
# PKGDIR: output of scripts/make-packages.py (deps/ and apps/ with Packages + .deb); M5_POOL_DIR: .deb files of the M5Stack apps the tests install (kanstl, airfiles,
# cardputer-zero-iptv) at the versions in that index.  Needs dpkg-deb, mtools, dosfstools.
set -e
P=$1; M=$2; POOL=$3; O=$4; W=$(mktemp -d)
mkdir -p "$W/deps" "$W/apps" "$W/m5" "$W/hello/DEBIAN" "$W/hello/usr/bin" "$W/hello/usr/share/applications"
cp "$P"/deps/*.deb "$P/deps/Packages" "$W/deps/"; cp "$P"/apps/*.deb "$W/apps/" 2>/dev/null || true
printf '#!/usr/bin/python3\nimport PIL, numpy\nprint("hello from python", numpy.__version__)\n' > "$W/hello/usr/bin/nz-hello"; chmod 755 "$W/hello/usr/bin/nz-hello"
printf '[Desktop Entry]\nType=Application\nName=Hello\nExec=nz-hello\nTerminal=true\n' > "$W/hello/usr/share/applications/nz-hello.desktop"
printf 'Package: nz-hello\nVersion: 1.0\nArchitecture: arm64\nMaintainer: test\nDepends: python3, python3-pil, python3-numpy\nNZ-Title: Hello\nDescription: Test app that needs Python\n' > "$W/hello/DEBIAN/control"
dpkg-deb --root-owner-group -Zxz -b "$W/hello" "$W/apps/nz-hello_1.0_arm64.deb" >/dev/null
( cd "$W/apps" && f=nz-hello_1.0_arm64.deb && { cat ../hello/DEBIAN/control; echo "Filename: $f"; echo "Size: $(stat -c %s $f)"; echo "SHA256: $(sha256sum $f | cut -d' ' -f1)"; echo; cat "$P/apps/Packages"; } > Packages )
cp "$M" "$W/m5/Packages"; cp "$POOL"/*.deb "$W/m5/"
rm -rf "$W/hello" "$O"; truncate -s 96M "$O"; mkfs.vfat -n NZTEST "$O" >/dev/null
mcopy -s -i "$O" "$W/deps" "$W/apps" "$W/m5" ::
rm -rf "$W"; echo "$O"
