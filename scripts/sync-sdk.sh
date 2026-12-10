#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# sync-sdk.sh - copies the NimbleZero SDK (github.com/djkaos81/NimbleZero-SDK) into this
# repository.  The SDK is where the kit, the style guide and the font sources are changed;
# this repository carries copies for the build.
#
#   scripts/sync-sdk.sh SDK_CHECKOUT          copy
#   scripts/sync-sdk.sh --check SDK_CHECKOUT  only report files that differ (exit 1 if any)
set -eu
check=0; [ "${1:-}" = --check ] && { check=1; shift; }
sdk=$1; os=$(cd "$(dirname "$0")/.." && pwd)
map() {   # SDK path, path here
	cat <<MAP
nzui/nzui.h sdk/nzui/nzui.h
nzui/nzui_kit.h sdk/nzui/nzui_kit.h
nzui/nzui_app.h sdk/nzui/nzui_app.h
nzui/nz_keymap.h sdk/nzui/nz_keymap.h
nzui/nzui_font_ascii.h sdk/nzui/nzui_font_ascii.h
examples/snake.c sdk/examples/snake.c
examples/kit-demo.c sdk/examples/kit-demo.c
template/Makefile sdk/template/Makefile
template/main.c sdk/template/main.c
tools/nz-mkdeb sdk/tools/nz-mkdeb
fonts/make-nz-font.py scripts/make-nz-font.py
fonts/convert-ps2p-to-bdf.py scripts/convert-ps2p-to-bdf.py
fonts/src/nimblezero-sans-8.bdf external/package/nz-system-font/src/nimblezero-sans-8.bdf
fonts/src/nimblezero-keys-8.txt external/package/nz-system-font/src/nimblezero-keys-8.txt
fonts/src/OFL-nimblezero-sans.txt external/package/nz-system-font/src/OFL-nimblezero-sans.txt
MAP
}
bad=0
for pair in $(map | tr ' ' ':'); do
	from=${pair%%:*}; to=${pair#*:}
	cmp -s "$sdk/$from" "$os/$to" && continue
	if [ $check = 1 ]; then echo "differs: $to (SDK: $from)"; bad=1
	else mkdir -p "$(dirname "$os/$to")"; cp -p "$sdk/$from" "$os/$to"; echo "copied: $to"; fi
done
exit $bad
