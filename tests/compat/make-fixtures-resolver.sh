#!/bin/sh
# Fixture disk (ext4) for resolver.script.  usage: make-fixtures-resolver.sh DEPS_DIR OUT.img
#   DEPS_DIR: the published set's 0.2/ of NimbleZero-dependencies (Packages and .deb files)
# /deps   nz-bluez and what it needs, with their entries of the published index, plus
#         two test libraries: nz-vlib-a (Provides libv (= 1.0)), nz-vlib-b (libv (= 2.0))
# /apps   test apps with version restrictions:
#         nz-vapp-ok    libv (>= 2.0)            -> needs nz-vlib-b
#         nz-vapp-high  libv (>= 3)              -> cannot be installed: "libv (>= 3)"
#         nz-vapp-libc  libc6 (>= 2.41)          -> the base has it
#         nz-vapp-old   libc6 (<< 2.30)          -> cannot be installed: "libc6 (<< 2.30)"
#         nz-vapp-or    libv (>= 9) | libv (>= 1.0)  -> the second alternative
# /m5     an empty index
# /tools  fake-bluetoothctl (bt-devices.script)
set -e
D=$1; O=$2; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/deps" "$W/apps" "$W/m5"; : > "$W/m5/Packages"
for p in nz-bluez nz-lib-dbus nz-lib-expat nz-lib-libglib2 nz-lib-libffi; do
	awk -v RS= -v ORS='\n\n' -v p="$p" '$0 ~ "(^|\n)Package: " p "\n"' "$D/Packages" >> "$W/deps/Packages"
	f=$(awk -v RS= -v p="$p" '$0 ~ "(^|\n)Package: " p "\n"' "$D/Packages" | sed -n 's/^Filename: //p')
	cp "$D/$f" "$W/deps/"
done
mk() {   # mk DIR NAME VERSION DEPENDS PROVIDES TITLE
	d=$W/tmp; rm -rf "$d"; mkdir -p "$d/DEBIAN" "$d/opt/$2"; echo "$2 $3" > "$d/opt/$2/VERSION"
	printf 'Package: %s\nVersion: %s\nArchitecture: arm64\nMaintainer: test\n' "$2" "$3" > "$d/DEBIAN/control"
	[ -z "$4" ] || printf 'Depends: %s\n' "$4" >> "$d/DEBIAN/control"
	[ -z "$5" ] || printf 'Provides: %s\n' "$5" >> "$d/DEBIAN/control"
	printf 'NZ-Title: %s\nDescription: test package %s\n' "$6" "$2" >> "$d/DEBIAN/control"
	f=$2_$3_arm64.deb; dpkg-deb --root-owner-group -Zxz -b "$d" "$1/$f" >/dev/null
	cat "$d/DEBIAN/control"; echo "Filename: $f"; echo "Size: $(stat -c %s "$1/$f")"; echo "SHA256: $(sha256sum "$1/$f" | cut -d' ' -f1)"; echo
}
{ mk "$W/deps" nz-vlib-a 0.2.1 "" "libv (= 1.0)" "Library v1"
  mk "$W/deps" nz-vlib-b 0.2.1 "" "libv (= 2.0)" "Library v2"; } >> "$W/deps/Packages"
{ mk "$W/apps" nz-vapp-ok 1 "libv (>= 2.0)" "" "App needs v2"
  mk "$W/apps" nz-vapp-high 1 "libv (>= 3)" "" "App needs v3"
  mk "$W/apps" nz-vapp-libc 1 "libc6 (>= 2.41)" "" "App needs libc 2.41"
  mk "$W/apps" nz-vapp-old 1 "libc6 (<< 2.30)" "" "App needs old libc"
  mk "$W/apps" nz-vapp-or 1 "libv (>= 9) | libv (>= 1.0)" "" "App with a choice"; } > "$W/apps/Packages"
mkdir -p "$W/tools"; cp "$(dirname "$0")/files/fake-bluetoothctl" "$W/tools/"
rm -rf "$W/tmp"; rm -f "$O"; mkfs.ext4 -q -d "$W" "$O" 32M
