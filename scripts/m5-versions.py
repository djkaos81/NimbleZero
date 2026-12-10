#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Version restrictions in the Depends of M5Stack's apps that this system cannot meet.

The Store's resolver works with names only; dpkg checks versions when a package is
installed.  This lists, per app, every dependency whose name exists here but whose
version does not satisfy what the app asks for (all alternatives of an "a | b" failing).

usage: m5-versions.py BASE_STATUS DEPS_PACKAGES M5_PACKAGES   -> lines "app<TAB>name (op version) ..."
"""
import re, subprocess, sys
def stanzas(f):
    for blk in open(f, errors="replace").read().split("\n\n"):
        d = {}; k = None
        for l in blk.splitlines():
            if l[:1] in " \t":                              # continuation of the field above
                if k: d[k] += " " + l.strip()
                continue
            if ":" not in l: continue
            k, v = l.split(":", 1); d[k] = v.strip()
        if "Package" in d: yield d
ver = {}
def provide(d, own):
    if own: ver[d["Package"]] = d["Version"]
    for p in d.get("Provides", "").split(","):
        m = re.match(r"\s*(\S+)\s*(?:\(= (.*)\))?", p)
        if m and m.group(1): ver.setdefault(m.group(1), m.group(2) or d["Version"])
for d in stanzas(sys.argv[1]): provide(d, True)
for d in stanzas(sys.argv[2]): provide(d, False)
cache = {}
def cmp(a, op, b):
    k = (a, op, b)
    if k not in cache: cache[k] = subprocess.run(["dpkg", "--compare-versions", a, op, b]).returncode == 0
    return cache[k]
for d in stanzas(sys.argv[3]):
    bad = []
    for part in re.split(r",\s*", d.get("Depends", "") + ", " + d.get("Pre-Depends", "")):
        fails = []; ok = False
        for a in [x.strip() for x in part.split("|") if x.strip()]:
            m = re.match(r"([a-z0-9.+-]+)(?::\w+)?\s*(?:\(([<>=]+)\s*([^)]+)\))?", a)
            if not m: continue
            n, op, v = m.groups()
            if n not in ver: continue                      # a missing name is the resolver's business
            if not op or cmp(ver[n], {"<": "<<", ">": ">>"}.get(op, op), v): ok = True
            else: fails.append(f"{n} ({op} {v}; here: {ver[n]})")
        if fails and not ok: bad += fails
    if bad: print(d["Package"] + "\t" + ", ".join(bad))
