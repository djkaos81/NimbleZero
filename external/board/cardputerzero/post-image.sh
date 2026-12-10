#!/bin/bash
# Assemble sdcard.img: FAT boot partition (firmware, kernel, DTBs, overlays) + ext4 rootfs.
set -euo pipefail
BOARD_DIR="$(dirname "$0")"
GENIMAGE_CFG="${BINARIES_DIR}/genimage.cfg"
GENIMAGE_TMP="${BUILD_DIR}/genimage.tmp"

install -m 0644 "${BOARD_DIR}/config.txt" "${BOARD_DIR}/cmdline.txt" "${BOARD_DIR}/config-safe.txt" "${BOARD_DIR}/cmdline-safe.txt" "${BINARIES_DIR}/rpi-firmware/"
# M5Stack board overlays built by the nz-drivers package
cp "${BINARIES_DIR}"/nz-overlays/*.dtbo "${BINARIES_DIR}/rpi-firmware/overlays/"
# marker files read by the first-boot scripts (see docs/BOOT.md)
: > "${BINARIES_DIR}/rpi-firmware/nz-debug"
cat > "${BINARIES_DIR}/rpi-firmware/wifi.conf.example" <<'W'
# Rename to wifi.conf to join a network on boot (wpa_supplicant syntax).
ctrl_interface=/var/run/wpa_supplicant
country=US
network={
	ssid="YourNetwork"
	psk="YourPassword"
}
W
cp "${TARGET_DIR}/etc/nz-release" "${BINARIES_DIR}/rpi-firmware/nz-release.txt"

# Slot partition: everything the firmware and the kernel need to start one system slot.
# The first partition additionally carries a complete copy (with nz.fallback=1 on the
# kernel command line): if a firmware does not follow autoboot.txt, the device still
# starts from there and says so (nz-sysupdate status).
SLOT=() COMMON=()
for i in "${BINARIES_DIR}"/*.dtb "${BINARIES_DIR}"/rpi-firmware/*; do
	f="${i#"${BINARIES_DIR}"/}"
	case "${f##*/}" in
	bootcode.bin|nz-debug|wifi.conf.example) COMMON+=( "$f" ) ;;
	cmdline.txt|config.txt) SLOT+=( "$f" ) ;;     # the first partition gets its own variants (below)
	config-safe.txt|cmdline-safe.txt) SLOT+=( "$f" ) ;;
	*) SLOT+=( "$f" ); COMMON+=( "$f" ) ;;
	esac
done
KERNEL="$(sed -n 's/^kernel=//p' "${BINARIES_DIR}/rpi-firmware/config.txt")"
SLOT+=( "$KERNEL" ); COMMON+=( "$KERNEL" "autoboot.txt" )
sed 's/$/ nz.fallback=1/' "${BINARIES_DIR}/rpi-firmware/cmdline.txt" > "${BINARIES_DIR}/cmdline-fallback.txt"
{
	echo "# NOTE: changing this file has no effect."
	echo "# This is the emergency copy on the first partition.  The device starts from one of"
	echo "# two system slots (partitions 2 and 3), each with its own config.txt, which a system"
	echo "# update replaces.  Video memory: Options > Video memory on the device."
	echo "#"
	cat "${BINARIES_DIR}/rpi-firmware/config.txt"
} > "${BINARIES_DIR}/config-fallback.txt"
# autoboot.txt: 256 bytes, padded with empty lines (rewritten in place by nz-slot)
printf '[all]\ntryboot_a_b=1\nboot_partition=2\n[tryboot]\nboot_partition=3\n' > "${BINARIES_DIR}/autoboot.txt"
while [ "$(stat -c %s "${BINARIES_DIR}/autoboot.txt")" -lt 256 ]; do printf '\n' >> "${BINARIES_DIR}/autoboot.txt"; done
sed -e "s|#SLOT_FILES#|$(printf '\\t\\t\\t"%s",\\n' "${SLOT[@]}")|" \
    -e "s|#COMMON_FILES#|$(printf '\\t\\t\\t"%s",\\n' "${COMMON[@]}")|" "${BOARD_DIR}/genimage.cfg.in" > "${GENIMAGE_CFG}"

# empty placeholder for the data partition (formatted on the device at first start)
rm -f "${BINARIES_DIR}/data.img"; truncate -s 16M "${BINARIES_DIR}/data.img"

ROOTPATH_TMP="$(mktemp -d)"
trap 'rm -rf "${ROOTPATH_TMP}"' EXIT
rm -rf "${GENIMAGE_TMP}"
genimage --rootpath "${ROOTPATH_TMP}" --tmppath "${GENIMAGE_TMP}" \
	--inputpath "${BINARIES_DIR}" --outputpath "${BINARIES_DIR}" --config "${GENIMAGE_CFG}"

# The image file stops where the data partition starts (the table entry in front of it
# is part of the image): the data partition is created on the device at the first start.
EBR=$(od -A n -t u4 -j $((446 + 3 * 16 + 8)) -N 4 "${BINARIES_DIR}/sdcard.img" | tr -d ' ')
nxt() { od -A n -t u4 -j $(( $1 * 512 + 446 + 16 + 8 )) -N 4 "${BINARIES_DIR}/sdcard.img" | tr -d ' '; }
E6=$((EBR + $(nxt "$EBR"))); E7=$((EBR + $(nxt "$E6")))
P7_START=$((E7 + $(od -A n -t u4 -j $((E7 * 512 + 446 + 8)) -N 4 "${BINARIES_DIR}/sdcard.img" | tr -d ' ')))
truncate -s $((P7_START * 512)) "${BINARIES_DIR}/sdcard.img"
echo "sdcard.img: data partition (p7) starts at sector ${P7_START}; image ends there"

# Update file for the online updater (nz-sysupdate): the slot partition and the system
# partition as written to a card, compressed, with their checksums.
V=$(sed -n 's/^VERSION=//p' "${TARGET_DIR}/etc/nz-release")
U="${BINARIES_DIR}/update"; rm -rf "$U"; mkdir -p "$U"
ROOT_BYTES=$(stat -L -c %s "${BINARIES_DIR}/rootfs.ext4")
{
	echo "format=1"
	echo "version=${V}"
	echo "serial=$(sed -n 's/^SERIAL=//p' "${TARGET_DIR}/etc/nz-release")"
	echo "packages=$(sed -n 's/^PACKAGES=//p' "${TARGET_DIR}/etc/nz-release")"
	echo "boot_bytes=$(stat -L -c %s "${BINARIES_DIR}/slot.vfat")"
	echo "boot_sha256=$(sha256sum "${BINARIES_DIR}/slot.vfat" | cut -d' ' -f1)"
	echo "root_bytes=${ROOT_BYTES}"
	echo "root_sha256=$(sha256sum "${BINARIES_DIR}/rootfs.ext4" | cut -d' ' -f1)"
} > "$U/manifest"
xz -T2 -6 -c "${BINARIES_DIR}/slot.vfat" > "$U/boot.xz"
xz -T2 -6 -c "${BINARIES_DIR}/rootfs.ext4" > "$U/root.xz"
tar -C "$U" -cf "${BINARIES_DIR}/nimblezero-update.nzu" manifest boot.xz root.xz
rm -rf "$U"
# What the online update reads first (scripts/publish-update.sh adds the address and
# puts it where devices look): version, number, size and checksum of the update file.
{
	echo "format=1"
	echo "version=${V}"
	echo "serial=$(sed -n 's/^SERIAL=//p' "${TARGET_DIR}/etc/nz-release")"
	echo "bytes=$(stat -c %s "${BINARIES_DIR}/nimblezero-update.nzu")"
	echo "sha256=$(sha256sum "${BINARIES_DIR}/nimblezero-update.nzu" | cut -d' ' -f1)"
} > "${BINARIES_DIR}/nimblezero-update.index"
echo "update file: $(stat -c %s "${BINARIES_DIR}/nimblezero-update.nzu") bytes, version ${V}"
