#!/bin/sh
# The Store's fetch() against a server that misbehaves (tests/net/faulty-server.py), with
# the device's own curl run by qemu-user.  usage: fetch-test.sh BUILD_OUTPUT_DIR
#   (the Buildroot output directory, for target/usr/bin/curl)
# Expected: every case ends with the right file, continuing where the connection broke.
set -e
O=$(cd "$1" && pwd); H=$(cd "$(dirname "$0")" && pwd); W=$(mktemp -d); trap 'kill $SP 2>/dev/null; rm -rf "$W"' EXIT
mkdir "$W/bin"
printf '#!/bin/sh\nexec qemu-aarch64-static -L %s/target %s/target/usr/bin/curl "$@"\n' "$O" "$O" > "$W/bin/curl"
printf '#!/bin/sh\necho "default via 10.0.2.2 dev eth0"\n' > "$W/bin/ip"; chmod +x "$W/bin/curl" "$W/bin/ip"
head -c 2000000 /dev/urandom > "$W/blob"; sha=$(sha256sum "$W/blob" | cut -d' ' -f1)
python3 "$H/faulty-server.py" 8765 "$W/blob" 2> "$W/server.log" & SP=$!; sleep 1
. "$H/../../external/package/nz-apps/files/nz-store-lib.sh"; PATH=$W/bin:$PATH
export NZ_FETCH_DELAY=1 NZ_FETCH_STALL=8
bad=0
check() { if [ "$(sha256sum "$2" 2>/dev/null | cut -d' ' -f1)" = "$sha" ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; fi; }
for k in ok drop stall nores; do fetch "http://127.0.0.1:8765/$k/blob" "$W/$k" 2>/dev/null; check "$k" "$W/$k"; done
# a later run continues what an earlier one kept
kill $SP; sleep 1; python3 "$H/faulty-server.py" 8765 "$W/blob" 2>> "$W/server.log" & SP=$!; sleep 1
NZ_FETCH_TRIES=1 fetch http://127.0.0.1:8765/drop/blob "$W/k" 2>/dev/null || true
a=$(stat -c %s "$W/k"); fetch http://127.0.0.1:8765/drop/blob "$W/k" 2>/dev/null; check "kept part continued ($a bytes at the start)" "$W/k"
if fetch http://127.0.0.1:8765/missing/blob "$W/m" 2>/dev/null; then echo "FAIL not found"; bad=1; else echo "PASS not found: no retry"; fi
echo "requests that continued a file: $(grep -c 'range=bytes' "$W/server.log")"
exit $bad
