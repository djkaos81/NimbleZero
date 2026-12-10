# SPDX-License-Identifier: GPL-2.0-only
# nz-store-lib.sh - shared by nz-store (menu, normal user) and nz-store-backend (root).
#
# Three sources, each cached as one catalogue file in $C:
#   apps.tsv  NimbleZero apps          (NimbleZero-apps repository)
#   deps.tsv  dependencies             (NimbleZero-dependencies repository)
#   m5.tsv    M5Stack apps             (M5Stack's app index + the official list)
# Catalogue line, fields separated by the ASCII unit separator (octal 037; a tab would
# not do, the shell's read drops empty tab fields):
#   name, version, size, sha256, url, depends, provides, title, section, description,
#   needs-system, wants
# section "hidden": a package that is not listed (NZ-Hidden: yes; the Store's own update).
# needs-system: the lowest system serial the package works on (NZ-Needs-System), or empty.
# wants: packages the Store installs along although dpkg does not require them (NZ-Wants,
#   written like Depends: "a | b" is "a, unless one of them is there").  It is how the
#   sound client library brings a sound service: the services need the library themselves,
#   and two packages that depend on each other cannot be installed one after the other.
C=/data/cache/nz-store
OFFICIAL=/usr/share/nz/store-official.list
RUNTIME=nz-m5-runtime
# The package file of every installed M5Stack app is kept here (one per app, replaced on
# update, deleted when the app is removed): M5Stack's server keeps no old versions, so
# without it a working app could not be put back once its newer version needs something
# NimbleZero does not have.
KEPT=/data/packages/kept
US=$(printf '\037'); TAB=$(printf '\t')
# The Store itself: the system brings one (version in $STORE_BASE/store-version); a newer
# one can be installed from the apps repository as the unlisted package nz-store, into
# $STORE_PKG.  nz-store and nz-store-backend hand over to it while it is the newer one.
STORE_BASE=/usr/lib/nz; STORE_PKG=/opt/nz-store
store_ver() { v=$(sed -n 1p "$1/store-version" 2>/dev/null); echo "${v:-0}"; }

store_conf() {   # repository addresses; /etc/nz/store.conf may replace them
	PKGSET=$(sed -n 's/^PACKAGES=//p' /etc/nz-release)      # the package set this image was built with
	DEPS_URL=https://raw.githubusercontent.com/djkaos81/NimbleZero-dependencies/packages/$PKGSET/
	APPS_URL=https://raw.githubusercontent.com/djkaos81/NimbleZero-apps/packages/$PKGSET/
	M5_INDEX=https://cardputerzero.github.io/packages/dists/stable/main/binary-arm64/Packages
	[ -r /etc/nz/store.conf ] && . /etc/nz/store.conf
	return 0
}

# Packages file ($1) -> catalogue on stdout, newest version of each package only.
# $2 = address the Filename fields are relative to ("" if they are absolute already).
catalogue() {
	awk -v base="$2" 'BEGIN { RS=""; FS="\n"; OFS="\037" }
	{
		p=v=s=h=u=d=pr=ti=se=t=ns=wa=""; hid=0
		# a field can go on in the next lines (they begin with a blank): join them first,
		# or a long Depends is read as its first line only
		# Not the description: its first line is the summary shown in the list, the lines
		# after it are the long text (paragraphs, " ." lines), which the Store has no place for.
		f = 0
		for (i = 1; i <= NF; i++) {
			if ($i !~ /^[ \t]/) { f = i; continue }
			if (f && $f !~ /^Description:/) { sub(/^[ \t]+/, "", $i); $f = $f " " $i }
			$i = ""
		}
		for (i = 1; i <= NF; i++) {
			if ($i ~ /^Package: /) p = substr($i, 10)
			else if ($i ~ /^Version: /) v = substr($i, 10)
			else if ($i ~ /^Size: /) s = substr($i, 7)
			else if ($i ~ /^SHA256: /) h = substr($i, 9)
			else if ($i ~ /^Filename: /) u = substr($i, 11)
			else if ($i ~ /^Depends: /) d = substr($i, 10)
			else if ($i ~ /^Provides: /) pr = substr($i, 11)
			else if ($i ~ /^NZ-Title: /) ti = substr($i, 11)
			else if ($i ~ /^Section: /) se = substr($i, 10)
			else if ($i ~ /^Description: /) t = substr($i, 14)
			else if ($i ~ /^NZ-Hidden: yes/) hid = 1
			else if ($i ~ /^NZ-Needs-System: /) ns = substr($i, 18) + 0
			else if ($i ~ /^NZ-Wants: /) wa = substr($i, 11)
		}
		gsub(/\037/, " ", t); gsub(/\037/, " ", d); gsub(/\037/, " ", ti)
		if (ti == "") ti = p
		if (hid) se = "hidden"
		if (p != "" && v != "" && u != "" && h != "") print p, v, s, h, base u, d, pr, ti, se, t, ns, wa
	}' "$1" | sort -t "$US" -k1,1 | {
		prev=; best=; bv=
		while IFS="$US" read -r p v rest; do
			if [ "$p" != "$prev" ]; then
				[ -n "$best" ] && printf '%s\n' "$best"
				prev=$p; best="$p$US$v$US$rest"; bv=$v
			elif dpkg --compare-versions "$v" gt "$bv" 2>/dev/null; then best="$p$US$v$US$rest"; bv=$v
			fi
		done
		[ -n "$best" ] && printf '%s\n' "$best"
	}
}

# Every package name this system has or provides, one per line -> file $1
# and, in "$1.ver", the versions they are had at: "name<US>version", one per line (a
# name provided without a version has none; dpkg then accepts it only where no version is
# asked for).
have_names() {
	: > "$1"; : > "$1.ver"
	dpkg-query -W -f="\${db:Status-Status}$US\${Package}$US\${Version}$US\${Provides}\n" 2>/dev/null |
	awk -F'\037' -v names="$1" -v vers="$1.ver" '
	$1 == "installed" {
		print $2 > names; print $2 "\037" $3 > vers
		n = split($4, a, ",")
		for (i = 1; i <= n; i++) {
			x = a[i]; sub(/^ */, "", x); v = ""
			if (match(x, /\(= *[^)]*\)/)) { v = substr(x, RSTART + 1, RLENGTH - 2); sub(/^= */, "", v); sub(/ *$/, "", v) }
			sub(/[ (].*/, "", x); if (x == "") continue
			print x > names; if (v != "") print x "\037" v > vers
		}
	}'
	sort -u -o "$1" "$1"
}

# Work out what installing something needs.
#   stdin : lines "name<US>depends"
#   $1    : file from have_names;  $2 : dependency catalogue (deps.tsv; may be missing)
#   stdout: "name<TAB>ok<TAB>pkg pkg ...<TAB>pkg ..."   packages to install first, in that
#                                              order, and (4th field) packages to install
#                                              after it: what the named package wants
#           "name<TAB>missing<TAB>dep dep ..." dependencies that nothing here can supply
# Version restrictions ("(>= 1.2)", "(<< 3.14)", "(= 0.6.5)") are evaluated as dpkg does
# when $1.ver exists (have_names writes it): something installed counts only at a version
# that satisfies the restriction, else a package of the list that does (an update), else
# the dependency is missing and reported with its restriction, e.g. "python3 (<< 3.14)".
# Without $1.ver only names are compared (scripts that know no versions).
plan() {
	awk -F'\037' -v havef="$1" -v depsf="$2" '
	function name(s) { sub(/^ */, "", s); sub(/[ (:].*/, "", s); return s }
	# the restriction of one alternative: sets R_OP and R_VER (R_OP "" when there is none)
	function restr(s,    t) {
		R_OP = ""; R_VER = ""
		if (!match(s, /\([^)]*\)/)) return
		t = substr(s, RSTART + 1, RLENGTH - 2); sub(/^ */, "", t); sub(/ *$/, "", t)
		match(t, /^[<>=]+/); R_OP = substr(t, 1, RLENGTH); R_VER = substr(t, RLENGTH + 1); sub(/^ */, "", R_VER)
		if (R_OP == "<") R_OP = "<="; if (R_OP == ">") R_OP = ">="
	}
	# Debian version order (as verrevcmp in dpkg): ~ before everything, even the end; letters
	# before other characters; digit runs compared as numbers
	function ord(c) { if (c == "") return 0; if (c == "~") return -1; if (c ~ /[0-9]/) return 0; if (c ~ /[A-Za-z]/) return CODE[c]; return CODE[c] + 256 }
	function vrc(a, b,    ca, cb, da, db) {
		while (a != "" || b != "") {
			while ((a != "" && a !~ /^[0-9]/) || (b != "" && b !~ /^[0-9]/)) {
				ca = ord(substr(a, 1, 1)); cb = ord(substr(b, 1, 1))
				if (a ~ /^[0-9]/) ca = 0; if (b ~ /^[0-9]/) cb = 0
				if (ca != cb) return ca < cb ? -1 : 1
				a = substr(a, 2); b = substr(b, 2)
			}
			match(a, /^[0-9]*/); da = substr(a, 1, RLENGTH); a = substr(a, RLENGTH + 1)
			match(b, /^[0-9]*/); db = substr(b, 1, RLENGTH); b = substr(b, RLENGTH + 1)
			sub(/^0+/, "", da); sub(/^0+/, "", db)
			if (length(da) != length(db)) return length(da) < length(db) ? -1 : 1
			if (da != db) return da < db ? -1 : 1
		}
		return 0
	}
	function vcmp(a, b,    ea, eb, ra, rb, r) {
		ea = 0; eb = 0
		if (match(a, /^[0-9]+:/)) { ea = substr(a, 1, RLENGTH - 1) + 0; a = substr(a, RLENGTH + 1) }
		if (match(b, /^[0-9]+:/)) { eb = substr(b, 1, RLENGTH - 1) + 0; b = substr(b, RLENGTH + 1) }
		if (ea != eb) return ea < eb ? -1 : 1
		ra = ""; rb = ""
		if (match(a, /-[^-]*$/)) { ra = substr(a, RSTART + 1); a = substr(a, 1, RSTART - 1) }
		if (match(b, /-[^-]*$/)) { rb = substr(b, RSTART + 1); b = substr(b, 1, RSTART - 1) }
		r = vrc(a, b); if (r) return r
		return vrc(ra, rb)
	}
	function sat(v, op, w,    c) {
		if (op == "") return 1
		if (v == "") return 0                     # provided without a version
		c = vcmp(v, w)
		return (op == ">=" && c >= 0) || (op == "<=" && c <= 0) || (op == ">>" && c > 0) || (op == "<<" && c < 0) || (op == "=" && c == 0)
	}
	# is the alternative s met by what is here?
	function here(s,    n, k, i, vs) {
		n = name(s); if (!(n in have)) return 0
		restr(s); if (R_OP == "" || !usev) return 1
		k = split(hv[n], vs, "\034")
		for (i = 2; i <= k; i++) if (sat(vs[i], R_OP, R_VER)) return 1
		return 0
	}
	# a package of the list that meets the alternative s ("" if none)
	function cand(s,    n, k, i, c) {
		n = name(s); restr(s); if (!usev) R_OP = ""
		k = split(cands[n], c, "\034")
		for (i = 2; i <= k; i += 2) if (sat(c[i + 1], R_OP, R_VER)) return c[i]
		return ""
	}
	function label(s,    n) { n = name(s); restr(s); return (usev && R_OP != "") ? n " (" R_OP " " R_VER ")" : n }
	function resolve(dstr, stack,    n, i, items, alts, m, j, ok, got) {
		n = split(dstr, items, ",")
		for (i = 1; i <= n; i++) {
			if (items[i] ~ /^ *$/) continue
			m = split(items[i], alts, "|"); ok = 0; got = ""
			for (j = 1; j <= m; j++) if (here(alts[j])) ok = 1
			if (ok) continue
			for (j = 1; j <= m && got == ""; j++) got = cand(alts[j])
			if (got == "") { if (!(label(alts[1]) in miss)) { miss[label(alts[1])] = 1; misslist = misslist (usev ? ", " : " ") label(alts[1]) }; continue }
			if (got in visit) continue
			visit[got] = 1
			if (index(stack, " " got " ")) continue
			resolve(ddep[got], stack got " ")
			order = order " " got
			# what it wants comes after it: a wanted package may itself need this one
			if (dwant[got] != "") resolve(dwant[got], stack got " ")
		}
	}
	BEGIN {
		for (i = 1; i < 256; i++) CODE[sprintf("%c", i)] = i
		while ((getline l < havef) > 0) have[l] = 1
		usev = 0
		while ((getline l < (havef ".ver")) > 0) { usev = 1; split(l, f, "\037"); hv[f[1]] = hv[f[1]] "\034" f[2] }
		while ((getline l < depsf) > 0) {
			split(l, f, "\037"); ddep[f[1]] = f[6]; dwant[f[1]] = f[12]
			cands[f[1]] = "\034" f[1] "\034" f[2] cands[f[1]]          # its own name first
			k = split(f[7], pv, ",")
			for (i = 1; i <= k; i++) {
				a = name(pv[i]); if (a == "" || a == f[1]) continue
				v = ""; if (match(pv[i], /\(= *[^)]*\)/)) { v = substr(pv[i], RSTART + 1, RLENGTH - 2); sub(/^= */, "", v); sub(/ *$/, "", v) }
				cands[a] = cands[a] "\034" f[1] "\034" v
			}
		}
	}
	{
		delete visit; delete miss; order = ""; misslist = ""; after = ""
		visit[$1] = 1                      # never among its own needs
		resolve($2, " " $1 " ")
		# what the named package itself wants is installed after it
		if (($1 in dwant) && dwant[$1] != "") { first = order; order = ""; resolve(dwant[$1], " " $1 " "); after = order; order = first }
		if (misslist != "") print $1 "\tmissing\t" substr(misslist, usev ? 3 : 2)
		else print $1 "\tok\t" substr(order, 2) "\t" substr(after, 2)
	}'
}

cat_line() { awk -F'\037' -v n="$2" '$1==n' "$1" 2>/dev/null; }   # $1 catalogue file, $2 name
cat_field() { printf '%s' "$1" | cut -d"$US" -f"$2"; }             # $1 line, $2 field number
installed_ver() { dpkg-query -W -f='${db:Status-Status} ${Version}' "$1" 2>/dev/null | sed -n 's/^installed //p'; }

# Depends of an M5Stack app as the Store sees them: its own plus the M5Stack app runtime.
m5_depends() { [ -n "$1" ] && printf '%s, %s' "$RUNTIME" "$1" || printf '%s' "$RUNTIME"; }

# Installed packages that would stop working without package $1 (space separated).
# An M5Stack app needs the M5Stack app runtime without saying so in its Depends.
needed_by() {
	dpkg-query -W -f="\${Package}$US\${db:Status-Abbrev}$US\${Provides}$US\${Depends}\n" 2>/dev/null |
	awk -F'\037' -v t="$1" -v rt="$RUNTIME" '
	function name(s) { sub(/^ */, "", s); sub(/[ (:].*/, "", s); return s }
	substr($2, 2, 1) == "i" {
		n++; pk[n] = $1; held[n] = (substr($2, 1, 1) == "h"); dp[n] = $4
		k = split($1 "," $3, a, ",")
		for (i = 1; i <= k; i++) { x = name(a[i]); if (x == "") continue; if ($1 == t) mine[x] = 1; else other[x] = 1 }
	}
	END {
		for (q = 1; q <= n; q++) {
			if (pk[q] == t) continue
			hit = 0
			if (t == rt && !held[q] && pk[q] !~ /^nz-/) hit = 1
			k = split(dp[q], it, ",")
			for (i = 1; i <= k && !hit; i++) {
				m = split(it[i], al, "|"); viaT = 0; viaO = 0
				for (j = 1; j <= m; j++) { x = name(al[j]); if (x in other) viaO = 1; else if (x in mine) viaT = 1 }
				if (viaT && !viaO) hit = 1
			}
			if (hit) out = out " " pk[q]
		}
		print substr(out, 2)
	}'
}

# Installed packages of the NimbleZero repositories for which the lists have a newer
# version: "name<TAB>installed<TAB>listed<TAB>source<TAB>size", one per line.  This is
# what is left over from an older system version after a new image was flashed (a package
# set belongs to one system version), or a package that was updated in the repository.
outdated() {
	dpkg-query -W -f='${Package}\t${db:Status-Status}\t${Version}\n' 2>/dev/null |
	awk -F'\t' -v d="$C/deps.tsv" -v a="$C/apps.tsv" '
		BEGIN { while ((getline l < d) > 0) { split(l, f, "\037"); v[f[1]] = f[2]; s[f[1]] = "deps"; z[f[1]] = f[3] }
		        while ((getline l < a) > 0) { split(l, f, "\037"); if (f[9] == "hidden") continue; v[f[1]] = f[2]; s[f[1]] = "apps"; z[f[1]] = f[3] } }
		$2 == "installed" && ($1 in v) && v[$1] != $3 { print $1 "\t" $3 "\t" v[$1] "\t" s[$1] "\t" z[$1] }' |
	while IFS="$TAB" read -r n have listed src size; do
		# only a newer listed version is an update; an installed version that is newer
		# than the list (a build under test, installed by hand) is left alone
		newer "$listed" "$have" && printf '%s\t%s\t%s\t%s\t%s\n' "$n" "$have" "$listed" "$src" "$size"
	done
}
# What installed packages want and do not have (see "wants" above): package names, one a
# line.  Today: a sound service, when the sound client library is there without one.
wanted() {
	h=$(mktemp /tmp/nz-have.XXXXXX) || return 1; have_names "$h"
	dpkg-query -W -f='${Package}\t${db:Status-Status}\n' 2>/dev/null |
	awk -F'\t' -v d="$C/deps.tsv" 'BEGIN { while ((getline l < d) > 0) { split(l, f, "\037"); if (f[12] != "") w[f[1]] = 1 } }
		$2 == "installed" && ($1 in w) { print $1 "\037" }' |
	plan "$h" "$C/deps.tsv" | cut -f4 | tr ' ' '\n' | grep . | sort -u
	rm -f "$h" "$h.ver"
}
newer() { dpkg --compare-versions "$1" gt "$2" 2>/dev/null; }   # is version $1 newer than $2?

# Everything a batch update would install, in the order it is installed: what the new
# versions need and is not here yet, then the updates themselves.  One line each:
#   "name<TAB>installed version (- for a new one)<TAB>listed version<TAB>source<TAB>size<TAB>title"
# (no empty field: the shell's read joins tabs, as it does any blanks in IFS)
# The menu shows it before the user agrees; the backend installs exactly this.
upgrade_plan() {
	_o=$(mktemp /tmp/nz-plan.XXXXXX) || return 1; _h=$(mktemp /tmp/nz-have.XXXXXX) || { rm -f "$_o"; return 1; }
	outdated > "$_o"; _w=$(wanted); have_names "$_h"
	{ while IFS="$TAB" read -r n _ _ src _; do
		[ -n "$n" ] && printf '%s\037%s\n' "$n" "$(cat_field "$(cat_line "$C/$src.tsv" "$n")" 6)"; done < "$_o" |
		plan "$_h" "$C/deps.tsv" | awk -F'\t' '$2 == "ok"' | cut -f3,4 | tr ' \t' '\n\n'
	  # and what installed packages want and still lack, with what that needs
	  for w in $_w; do echo "$w"; printf '%s\037%s\n' "$w" "$(cat_field "$(cat_line "$C/deps.tsv" "$w")" 6)" | plan "$_h" "$C/deps.tsv" | awk -F'\t' '$2 == "ok" { print $3 }' | tr ' ' '\n'; done
	} | grep . | sort -u | while IFS= read -r d; do
		grep -q "^$d$TAB" "$_o" && continue           # an update anyway
		l=$(cat_line "$C/deps.tsv" "$d"); [ -n "$l" ] || continue
		printf '%s\t-\t%s\tdeps\t%s\t%s\n' "$d" "$(cat_field "$l" 2)" "$(cat_field "$l" 3)" "$(cat_field "$l" 8)"
	done
	while IFS="$TAB" read -r n have listed src size; do
		printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$n" "$have" "$listed" "$src" "$size" "$(cat_field "$(cat_line "$C/$src.tsv" "$n")" 8)"
	done < "$_o"
	rm -f "$_o" "$_h" "$_h.ver"
}

# One file, made to survive a poor connection.  Each try continues the partial file
# ("-C -"); curl's own retries are not used, because they start the file over.  A
# transfer that stalls (under 1 KB/s for 30 s) is ended and continued by the next try; a
# server that cannot continue a file gets it from the start.  Between tries it waits up
# to a minute for the network.  Eight tries; the partial file is kept for a
# later run.  $1 address, $2 output file (used by nz-store-backend and nz-m5).
# NZ_FETCH_TRIES, NZ_FETCH_DELAY, NZ_FETCH_STALL change the limits (tests).
fetch() {
	_r=0
	while :; do
		curl -fL -C - --connect-timeout 15 \
			--speed-limit 1024 --speed-time "${NZ_FETCH_STALL:-30}" -o "$2" "$1" 2>/dev/null && return 0
		case $? in
		22) [ -s "$2" ] && return 0; return 1 ;;   # refused; with a whole file there (416) the checksum decides
		37) return 1 ;;                             # a local file that is not there (tests)
		33|36) rm -f "$2" ;;                        # it cannot continue a file: start this one again
		esac
		_r=$((_r + 1)); [ $_r -lt "${NZ_FETCH_TRIES:-8}" ] || return 1
		_i=0; while ! ip route 2>/dev/null | grep -q '^default'; do
			[ $_i -lt 30 ] || return 1              # no network for a minute: give up (the part is kept)
			sleep 2; _i=$((_i + 1))
		done
		sleep "${NZ_FETCH_DELAY:-3}"
		echo "Connection lost; continuing..." >&2
	done
}
