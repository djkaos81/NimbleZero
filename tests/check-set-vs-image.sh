#!/bin/sh
# Does every package of a set install on an image?  dpkg's guard on the device refuses a
# package that contains a file of the system image (nz-firmware.list); this finds such
# packages before devices do (bug B25).
#   usage: check-set-vs-image.sh IMAGE DIR...      (DIR: directories with .deb files)
#   exit 0: none collides; 1: a list of package and file
set -e
img=$1; shift; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
# system slot A: the first Linux partition of the image
start=$(sfdisk -d "$img" | awk -F'[=,]' '/type=83/ { print $2 + 0; exit }')
dd if="$img" of="$W/sys" bs=512 skip="$start" count=786432 status=none
debugfs -R "cat /var/lib/dpkg/info/nz-firmware.list" "$W/sys" 2>/dev/null | sort -u > "$W/inv"
[ -s "$W/inv" ] || { echo "no nz-firmware.list in $img" >&2; exit 2; }
bad=0; n=0
for d; do for f in "$d"/*.deb; do
	n=$((n + 1))
	dpkg-deb -c "$f" | awk '$1 !~ /^d/ { p = $6; sub(/^\./, "", p); print p }' | sort -u > "$W/files"
	# a directory both have is fine (the guard skips directories that are directories)
	comm -12 "$W/files" "$W/inv" > "$W/hit"
	if [ -s "$W/hit" ]; then bad=1; echo "$(basename "$f"):"; sed 's/^/  /' "$W/hit"; fi
done; done
[ $bad = 0 ] && echo "$n packages, none contains a file of the system image"
exit $bad
