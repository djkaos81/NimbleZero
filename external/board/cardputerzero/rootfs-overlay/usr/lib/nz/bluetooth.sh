# SPDX-License-Identifier: GPL-2.0-only
# Bluetooth helpers for S39nz-bluetooth, /etc/default/bluetoothd and nz-admin.
BT_SETTING=/data/etc/nz/bluetooth
bt_wanted() { [ "$(cat "$BT_SETTING" 2>/dev/null)" != off ]; }
bt_service() { [ -x /usr/libexec/bluetooth/bluetoothd ]; }
# soft-block (1) or unblock (0) every Bluetooth radio
bt_rfkill() {
	for r in /sys/class/rfkill/rfkill*; do
		[ "$(cat "$r/type" 2>/dev/null)" = bluetooth ] && echo "$1" > "$r/soft" 2>/dev/null
	done
	return 0
}
bt_apply() { if bt_wanted && bt_service; then bt_rfkill 0; bt_tune; else bt_rfkill 1; fi; }
# Bluetooth LE keyboards and mice reach the kernel through /dev/uhid (bluetoothd's HoG
# plugin); the module is not loaded by itself on this system (no static device nodes).
# The LE link timeout for new connections goes from the kernel's 0.42 s to $BT_SUPV x 10 ms:
# Wi-Fi shares the radio of this chip, and with Wi-Fi on, LE links dropped with "connection
# timeout" a second or so into pairing (owner's keyboard and watch, 2026-11-30); with Wi-Fi
# off the keyboard paired.
BT_SUPV=${BT_SUPV:-500}
BT_DEBUGFS=${BT_DEBUGFS:-/sys/kernel/debug}
bt_tune() {
	modprobe -q uhid 2>/dev/null
	[ -d "$BT_DEBUGFS/bluetooth" ] || mount -t debugfs none "$BT_DEBUGFS" 2>/dev/null
	n=0; while [ -e /sys/class/bluetooth/hci0 ] && [ ! -e "$BT_DEBUGFS/bluetooth/hci0/supervision_timeout" ] && [ $n -lt 6 ]; do
		sleep 0.5; n=$((n + 1)); done
	[ -w "$BT_DEBUGFS/bluetooth/hci0/supervision_timeout" ] && { echo "$BT_SUPV" > "$BT_DEBUGFS/bluetooth/hci0/supervision_timeout"; } 2>/dev/null
	return 0
}
bt_tuning() {   # one line for the pairing log
	echo "LE link timeout: $(cat "$BT_DEBUGFS/bluetooth/hci0/supervision_timeout" 2>/dev/null || echo ?) x 10 ms; /dev/uhid: $([ -e /dev/uhid ] && echo yes || echo no)"
}

# ---- devices (nz-admin bluetooth devices|scan|pair|connect|disconnect|forget) ----
# bluetoothctl talks to bluetoothd over D-Bus, which allows root only; Options reaches
# these through nz-admin.  BT_CTL replaces bluetoothctl in tests.
BT_CTL=${BT_CTL:-bluetoothctl}
bt_mac() { printf '%s\n' "$1" | grep -Eqx '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}'; }
# one line per known device: MAC<TAB>paired<TAB>connected<TAB>name (yes/no; the name is
# the MAC when the device gave none)
bt_devices() {
	$BT_CTL devices 2>/dev/null | sed -n 's/^Device \([0-9A-Fa-f:]\{17\}\) *\(.*\)$/\1\t\2/p' |
	while IFS="$(printf '\t')" read -r mac name; do
		i=$($BT_CTL info "$mac" 2>/dev/null)
		p=$(printf '%s\n' "$i" | sed -n 's/^[[:space:]]*Paired: //p' | head -n 1)
		c=$(printf '%s\n' "$i" | sed -n 's/^[[:space:]]*Connected: //p' | head -n 1)
		# what it is: headphones and speakers offer "Audio Sink"; keyboards and mice are input
		case "$i" in
		*"Audio Sink"*|*"Icon: audio-"*) k=audio ;;
		*"Icon: input-"*|*"Human Interface Device"*) k=input ;;
		*) k=other ;;
		esac
		printf '%s\t%s\t%s\t%s\t%s\n' "$mac" "${p:-no}" "${c:-no}" "${name:-$mac}" "$k"
	done
}
# looks for devices for $1 seconds (they must be in pairing mode), then lists all known
bt_scan() {
	$BT_CTL --timeout "${1:-12}" scan on > /dev/null 2>&1
	bt_devices
}
# pairs, trusts and connects $1.  bluetoothctl runs interactively from a pipe as the agent;
# its output is watched for what the user must see and answered:
#   "Passkey: N" / "PIN code: N"  a number bluetoothd made up: type N on the device's keys
#   "Enter PIN code:"             legacy pairing with no number chosen yet: we choose one
#   "Confirm passkey N (yes/no)"  the device shows N too and the user accepts there: shown
#   "(yes/no)"                    confirm or authorize: yes, each time (the user chose it)
#   "Enter passkey"               the device shows a number to type here: not possible on
#                                 the progress screen, so refused (rare: keyboards type,
#                                 they do not show)
# The exchange goes to $BT_PAIR_LOG (the last $BT_PAIR_KEEP attempts; "[+Ns]" is the
# second it was seen, ">>" what was answered) and, where btmon is installed, an HCI trace
# of the last attempt to $BT_PAIR_LOG.btmon (who dropped a link, and why).  Prints plain lines for the progress screen;
# exit 0 when connected or at least paired.  On failure two short lines on stderr (each
# fits a message line): what happened, what to do.
BT_PAIR_LOG=${BT_PAIR_LOG:-/tmp/nz-bt-pair.log}
BT_PAIR_WAIT=${BT_PAIR_WAIT:-90}
BT_PAIR_KEEP=${BT_PAIR_KEEP:-5}
BT_MON=${BT_MON:-btmon}
# the lines of bluetoothctl's output completed since the last call, with the time
bt__seen() {
	tr '\r\001\002' '\n\n\n' < "$w/out" | sed "s/$e\[[0-9;]*[A-Za-z]//g" > "$w/clean"
	l=$(wc -l < "$w/clean")
	[ "$1" = all ] && [ -s "$w/clean" ] && [ "$(tail -c 1 "$w/clean" | od -An -c | tr -d ' ')" != '\n' ] && l=$((l + 1))
	[ $l -gt $seen ] && sed -n "$((seen + 1)),${l}p" "$w/clean" | sed "s/^/[+${s}s] /" >> "$w/log"
	seen=$l
}
bt__said() { echo "[+${s}s] >> $*" >> "$w/log"; }
bt_pair() {
	bt_mac "$1" || { echo "not a device address: $1" >&2; return 2; }
	w=$(mktemp -d /tmp/nz-bt.XXXXXX) || return 1; mkfifo "$w/in"
	: > "$w/out"; : > "$w/log"; seen=0; s=0; mon=
	bt_tune
	if command -v "$BT_MON" > /dev/null 2>&1; then "$BT_MON" -T > "$w/btmon" 2>&1 & mon=$!; sleep 1; fi
	$BT_CTL < "$w/in" > "$w/out" 2>&1 & pid=$!
	exec 9> "$w/in"
	e=$(printf '\033')
	# bluetoothctl registers its agent (KeyboardDisplay) once it reaches bluetoothd; an
	# "agent" command sent before that fails ("Failed to register agent object")
	t=0; while [ $t -lt 10 ] && ! grep -q 'Agent registered\|Agent is already registered' "$w/out"; do
		sleep 1; t=$((t + 1)); s=$((s + 1)); bt__seen; done
	[ $t -lt 10 ] || { printf 'agent on\n' >&9; bt__said "agent on"; }
	printf 'default-agent\npair %s\n' "$1" >&9; bt__said "default-agent; pair $1"
	r=1; shown=; how=; hint=; yes=0; pins=0; keys=0; t=0; why=
	while [ $t -lt "$BT_PAIR_WAIT" ]; do
		sleep 1; t=$((t + 1)); s=$((s + 1)); bt__seen
		o=$(tr '\r\001\002' '\n\n\n' < "$w/out" | sed "s/$e\[[0-9;]*[A-Za-z]//g")
		n=$(printf '%s\n' "$o" | grep -o 'Enter PIN code:' | wc -l)
		while [ $pins -lt $n ]; do
			pins=$((pins + 1))
			p=$(od -An -N4 -tu4 /dev/urandom | tr -d ' \n'); p=$(( ${p:-0} % 900000 + 100000 ))
			printf '%s\n' "$p" >&9; bt__said "PIN $p"; echo "Type $p on the device, then Enter"; shown=$p; how=type
		done
		k=$(printf '%s\n' "$o" | sed -n 's/.*\(Passkey\|PIN code\): *\([0-9]\{1,16\}\).*/\2/p' | tail -n 1)
		if [ -n "$k" ] && [ "$k" != "$shown" ]; then echo "Type $k on the device, then Enter"; shown=$k; how=type; fi
		k=$(printf '%s\n' "$o" | sed -n 's/.*Confirm passkey \([0-9]\{1,6\}\).*/\1/p' | tail -n 1)
		if [ -n "$k" ] && [ "$k" != "$shown" ]; then echo "Accept there if it shows $k"; shown=$k; how=accept; fi
		n=$(printf '%s\n' "$o" | grep -o '(yes/no)' | wc -l)
		while [ $yes -lt $n ]; do yes=$((yes + 1)); printf 'yes\n' >&9; bt__said yes; done
		n=$(printf '%s\n' "$o" | grep -o 'Enter passkey' | wc -l)
		while [ $keys -lt $n ]; do keys=$((keys + 1)); printf 'no\n' >&9; bt__said no
			why="It wants a number typed here."; hint="That is not possible yet."; done
		if printf '%s\n' "$o" | grep -q 'Pairing successful\|AlreadyExists'; then r=0; break; fi
		if printf '%s\n' "$o" | grep -q 'Failed to pair'; then
			f=$(printf '%s\n' "$o" | sed -n 's/.*Failed to pair: *//p' | tail -n 1)
			[ $keys -gt 0 ] || case "$f" in
			*AuthenticationCanceled*) if [ "$how" = type ]; then why="Cancelled: was $shown typed there?"; hint="Type it on the device, then Enter."
				elif [ "$how" = accept ]; then why="Cancelled: not accepted on the device?"; hint="Some pair only with their phone app."
				else why="Cancelled by the device."; hint="Put it in pairing mode and retry."; fi ;;
			*AuthenticationFailed*|*AuthenticationRejected*) why="The device refused the number."; hint="Retry: type it, then Enter." ;;
			*AuthenticationTimeout*) why="The device took too long."; hint="Type the number sooner." ;;
			*ConnectionAttemptFailed*|*"Page Timeout"*|*"not available"*) why="No answer from the device."; hint="Is it on, near, in pairing mode?" ;;
			*) why=${why:-${f#org.bluez.Error.}} ;;
			esac
			break
		fi
	done
	[ $r = 0 ] || [ -n "$why" ] || { why="No answer from the device."; hint="Is it on, near, in pairing mode?"; }
	hint=${hint:-"Log: $BT_PAIR_LOG"}
	printf 'quit\n' >&9; exec 9>&-; wait $pid 2>/dev/null
	bt__seen all
	[ -n "$mon" ] && { sleep 1; kill $mon 2>/dev/null; wait $mon 2>/dev/null
		cp "$w/btmon" "$BT_PAIR_LOG.btmon" 2>/dev/null; chmod 644 "$BT_PAIR_LOG.btmon" 2>/dev/null; }
	{ cat "$BT_PAIR_LOG" 2>/dev/null
	  echo "==== $(date) pair $1"
	  echo "Wi-Fi: $(cat /sys/class/net/wlan0/operstate 2>/dev/null || echo none); $(bt_tuning)"; cat "$w/log"
	  if [ $r = 0 ]; then echo "result: paired"; else echo "result: $why $hint"; fi
	  [ -n "$mon" ] && echo "HCI trace of this attempt: $BT_PAIR_LOG.btmon"; echo; } > "$w/all"
	# keep the last attempts (a log of the older form, without "====", goes)
	h=$(grep -c '^==== ' "$w/all"); h=$((h - BT_PAIR_KEEP))
	if [ $h -gt 0 ]; then awk -v h=$h '/^==== / { n++ } n > h' "$w/all"; else sed -n '/^==== /,$p' "$w/all"; fi > "$BT_PAIR_LOG" 2>/dev/null
	chmod 644 "$BT_PAIR_LOG" 2>/dev/null
	rm -rf "$w"
	[ $r = 0 ] || { printf '%s\n%s\n' "$why" "$hint" >&2; return 1; }
	echo "Paired"
	$BT_CTL trust "$1" > /dev/null 2>&1
	echo "Connecting..."
	if $BT_CTL connect "$1" 2>&1 | grep -q 'Connection successful'; then echo "Connected"; return 0; fi
	echo "Paired; it connects when the device is switched on"; return 0
}
