#!/bin/sh
# Fixture disk (ext4) for the Store tests of the package set "0.2".
#   usage: make-fixtures3.sh PKGDIR M5_INDEX_PACKAGES M5_POOL_DIR OLDPKGDIR OUT.img
# /deps /apps /m5      the three repositories (as make-fixtures2.sh): PKGDIR, a test app
#                      nz-hello, M5Stack's index with the .deb files of POOL
#   + in /m5: nz-ktest 1.0 (needs python3 only)
# /b/                  the same repositories "later": /b/m5 lists nz-ktest 2.0, which
#                      needs something that does not exist (deps and apps are links)
# /official/Compass.deb  stands for an app of M5Stack's own (not in the index): needs pygame
# /old/                packages as published earlier (OLDPKGDIR/deps and /apps; names in $OLDNAMES)
set -e
P=$1; M=$2; POOL=$3; OLD=$4; O=$5; W=$(mktemp -d)
mkdir -p "$W/deps" "$W/apps" "$W/m5" "$W/b/m5" "$W/official" "$W/old"
cp "$P"/deps/*.deb "$P/deps/Packages" "$W/deps/"; cp "$P"/apps/*.deb "$W/apps/" 2>/dev/null || true
mk() {   # mk DIR NAME VERSION DEPENDS TITLE -> DIR/NAME_VERSION_arm64.deb; prints its index stanza
	d=$W/tmp-$2; mkdir -p "$d/DEBIAN" "$d/usr/bin" "$d/usr/share/applications"
	printf '#!/bin/sh\necho "%s %s"\n' "$2" "$3" > "$d/usr/bin/$2"; chmod 755 "$d/usr/bin/$2"
	printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\nTerminal=true\n' "$5" "$2" > "$d/usr/share/applications/$2.desktop"
	printf 'Package: %s\nVersion: %s\nArchitecture: arm64\nMaintainer: test\n' "$2" "$3" > "$d/DEBIAN/control"
	[ -z "$4" ] || printf 'Depends: %s\n' "$4" >> "$d/DEBIAN/control"
	printf 'NZ-Title: %s\nDescription: test package %s\n' "$5" "$2" >> "$d/DEBIAN/control"
	f=$2_$3_arm64.deb; dpkg-deb --root-owner-group -Zxz -b "$d" "$1/$f" >/dev/null
	cat "$d/DEBIAN/control"; echo "Filename: $f"; echo "Size: $(stat -c %s "$1/$f")"; echo "SHA256: $(sha256sum "$1/$f" | cut -d' ' -f1)"; echo
	rm -rf "$d"
}
# nz-hello: a NimbleZero app that needs Python
d=$W/hello; mkdir -p "$d/DEBIAN" "$d/usr/bin" "$d/usr/share/applications"
printf '#!/usr/bin/python3\nimport PIL, numpy\nprint("hello from python", numpy.__version__)\n' > "$d/usr/bin/nz-hello"; chmod 755 "$d/usr/bin/nz-hello"
printf '[Desktop Entry]\nType=Application\nName=Hello\nExec=nz-hello\nTerminal=true\n' > "$d/usr/share/applications/nz-hello.desktop"
printf 'Package: nz-hello\nVersion: 1.0\nArchitecture: arm64\nMaintainer: test\nDepends: python3, python3-pil, python3-numpy\nNZ-Title: Hello\nDescription: Test app that needs Python\n' > "$d/DEBIAN/control"
dpkg-deb --root-owner-group -Zxz -b "$d" "$W/apps/nz-hello_1.0_arm64.deb" >/dev/null
( cd "$W/apps" && f=nz-hello_1.0_arm64.deb && { cat ../hello/DEBIAN/control; echo "Filename: $f"; echo "Size: $(stat -c %s $f)"; echo "SHA256: $(sha256sum $f | cut -d' ' -f1)"; echo; cat "$P/apps/Packages"; } > Packages )
rm -rf "$d"
cp "$POOL"/*.deb "$W/m5/"
{ mk "$W/m5" nz-ktest 1.0 "python3" "Kept Test"; cat "$M"; } > "$W/m5/Packages"
cp "$W"/m5/*.deb "$W/b/m5/"; rm -f "$W/b/m5/nz-ktest_1.0_arm64.deb"
{ mk "$W/b/m5" nz-ktest 2.0 "python3, libdoesnotexist7" "Kept Test"; cat "$M"; } > "$W/b/m5/Packages"
ln -s ../deps "$W/b/deps"; ln -s ../apps "$W/b/apps"
mk "$W/official" m5cardputerzero-compass 9.9 "python3, python3-pygame" "Compass" > /dev/null
mv "$W/official/m5cardputerzero-compass_9.9_arm64.deb" "$W/official/Compass.deb"
for n in ${OLDNAMES:-nz-snake nz-fonts-dejavu nz-lib-opus}; do cp "$OLD"/*/"$n"_*.deb "$W/old/" 2>/dev/null || true; done
rm -f "$O"; mke2fs -q -t ext4 -d "$W" "$O" 200M
rm -rf "$W"; echo "$O"
