#!/bin/sh
# usage: make-update-index.sh nimblezero-update.index URL > CHANNEL-FILE
# Adds the download address of the update file to the index written by the build.  The
# result is what devices read at
#   https://raw.githubusercontent.com/djkaos81/NimbleZero/updates/<channel>
# (branch "updates" of the public repository; channels: stable, dev).  URL must start with
# https://github.com/djkaos81/ or https://raw.githubusercontent.com/djkaos81/ .
set -e
case "$2" in https://github.com/djkaos81/*|https://raw.githubusercontent.com/djkaos81/*) ;; *) echo "address outside the project" >&2; exit 1 ;; esac
cat "$1"; echo "url=$2"
