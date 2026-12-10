#!/bin/sh
# Fixture disk (ext4) for upgrade.script: a batch update in which some packages cannot be
# updated.  usage: make-fixtures-upgrade.sh OUT.img
# /old/      version 1 of five test packages (the script installs them first)
# /deps /apps  the repositories, listing version 2:
#   nz-up-good  2  fine; needs nz-up-extra (new, comes along)
#   nz-up-lib   2  contains /usr/bin/nz-pick, a file of the system image: the guard refuses it
#   nz-up-app   2  (apps) needs nz-up-lib (>= 2): left out with it
#   nz-up-gone  2  (apps) listed, but its file is not there: the download fails
#   nz-up-same  1  not changed
# /m5        an empty index
set -e
O=$1; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/old" "$W/deps" "$W/apps" "$W/m5"; : > "$W/m5/Packages"
mk() {   # mk DIR NAME VERSION DEPENDS TITLE [SYSTEMFILE] -> the .deb in DIR; prints its stanza
	d=$W/tmp; rm -rf "$d"; mkdir -p "$d/DEBIAN" "$d/opt/$2"
	echo "$2 $3" > "$d/opt/$2/VERSION"
	[ -z "$6" ] || { mkdir -p "$d$(dirname "$6")"; echo fake > "$d$6"; }
	printf 'Package: %s\nVersion: %s\nArchitecture: arm64\nMaintainer: test\n' "$2" "$3" > "$d/DEBIAN/control"
	[ -z "$4" ] || printf 'Depends: %s\n' "$4" >> "$d/DEBIAN/control"
	printf 'NZ-Title: %s\nDescription: test package %s\n' "$5" "$2" >> "$d/DEBIAN/control"
	f=$2_$3_arm64.deb; dpkg-deb --root-owner-group -Zxz -b "$d" "$1/$f" >/dev/null
	cat "$d/DEBIAN/control"; echo "Filename: $f"; echo "Size: $(stat -c %s "$1/$f")"; echo "SHA256: $(sha256sum "$1/$f" | cut -d' ' -f1)"; echo
}
for n in nz-up-good nz-up-lib nz-up-gone nz-up-same; do mk "$W/old" $n 1 "" "Up $n" >/dev/null; done
mk "$W/old" nz-up-app 1 "nz-up-lib" "Up app" >/dev/null
{ mk "$W/deps" nz-up-good 2 "nz-up-extra" "Good library"
  mk "$W/deps" nz-up-extra 1 "" "Extra library"
  mk "$W/deps" nz-up-lib 2 "" "Bad library" /usr/bin/nz-pick
  mk "$W/deps" nz-up-same 1 "" "Same library"; } > "$W/deps/Packages"
{ mk "$W/apps" nz-up-app 2 "nz-up-lib (>= 2)" "Up app"
  mk "$W/apps" nz-up-gone 2 "" "Gone app"; } > "$W/apps/Packages"
rm "$W/apps/nz-up-gone_2_arm64.deb"
rm -rf "$W/tmp"
rm -f "$O"; mkfs.ext4 -q -d "$W" "$O" 16M
