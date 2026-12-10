#!/bin/sh
# Runs on the final rootfs copy just before the filesystem image is created
# (after Buildroot has created the users and applied permissions).
T="$1"
if [ -x "$T/sbin/ldconfig" ] && [ -x "$T/usr/bin/dpkg" ]; then
	# Debian multiarch library directories, so libraries shipped inside .deb packages resolve
	# (Buildroot refuses an /etc/ld.so.conf in the persistent target directory.)
	printf '/usr/local/lib\n/usr/lib/aarch64-linux-gnu\n/lib/aarch64-linux-gnu\n' > "$T/etc/ld.so.conf"
fi
# Accounts.  root has no usable password; "zero" has none until the first boot asks for
# one.  The password file must be writable on a read-only system partition, so it lives
# on the data partition: /etc/shadow -> /data/etc/shadow, seeded from /etc/shadow.dist
# by S12nz-data.
if [ -f "$T/etc/shadow" ] && [ ! -L "$T/etc/shadow" ] && [ -e "$T/etc/inittab" ]; then
	sed -i 's|^root:[^:]*:|root:*:|; s|^zero:[^:]*:|zero:!:|' "$T/etc/shadow"
	mv "$T/etc/shadow" "$T/etc/shadow.dist"; chmod 600 "$T/etc/shadow.dist"
	ln -s /data/etc/shadow "$T/etc/shadow"
fi
# PulseAudio runs as one system service (S50pulseaudio).  It only accepts clients whose user
# is in the group pulse-access; without this every program got "Access denied" (hardware
# report on rc10: Cardputer TV, "PulseAudio outdev ... Context failed").  Apps run as zero
# (both launchers start them as that user); root is added for programs run with sudo.  A client must also never start a
# private second service next to the system one.
if grep -q '^pulse-access:' "$T/etc/group" 2>/dev/null; then
	for u in pulse zero root; do
		grep -q "^pulse-access:[^:]*:[^:]*:\(.*,\)\?$u\(,.*\)\?$" "$T/etc/group" || \
			sed -i "s/^\(pulse-access:[^:]*:[^:]*:.\+\)$/\1,$u/; s/^\(pulse-access:[^:]*:[^:]*:\)$/\1$u/" "$T/etc/group"
	done
fi
if [ -d "$T/etc/sudoers.d" ]; then chown 0:0 "$T"/etc/sudoers.d/* 2>/dev/null; chmod 0440 "$T"/etc/sudoers.d/* 2>/dev/null; fi
[ -d "$T/home/zero" ] && chown -R 1000:1000 "$T/home/zero"

# Base image: the same build without the files that went into installable packages
# (scripts/make-packages.py writes the list).  The package database is written again so
# that it describes what is left: a library that is now a package must not be recorded
# as part of the system, or the guard in front of dpkg would refuse the package.
# No Python byte-code caches in the image: the build compiles every module once (.pyc
# beside it); a __pycache__ directory comes only from running Python inside the target
# directory on the build host (tests). Left in the base after a package's files were cut
# out, it made the package's directory look present: seed-dpkg declared the package
# provided by the image, dpkg never installed it, and the import failed (picamera2 and
# gi, 2026-12-02: asciicam "cannot import name 'Picamera2' ... (unknown location)").
find "$T/usr/lib" -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null
if [ -n "${NZ_BASE_REMOVE:-}" ]; then
	[ -f "$NZ_BASE_REMOVE" ] || { echo "post-fakeroot: $NZ_BASE_REMOVE not found" >&2; exit 1; }
	n=0
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		rm -f "$T/$f"; n=$((n+1))
		d=$(dirname "$T/$f"); while [ "$d" != "$T" ] && rmdir "$d" 2>/dev/null; do d=$(dirname "$d"); done
	done < "$NZ_BASE_REMOVE"
	sed -i 's/^VARIANT=.*/VARIANT=base/' "$T/etc/nz-release"
	TARGET_DIR="$T" "${BR2_EXTERNAL_NZ_PATH}/package/nz-compat/files/seed-dpkg.sh" \
		"${BR2_EXTERNAL_NZ_PATH}/package/nz-compat/files/provided.map" || exit 1
	echo "post-fakeroot: base image, $n packaged files left out"
fi
exit 0
