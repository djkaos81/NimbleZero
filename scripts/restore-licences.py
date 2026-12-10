#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
# Put the licence files back into pruned build directories (scripts/prune-build.sh) from the
# downloaded archives, so that "make legal-info" can read them. Stamps are not touched.
import json, os, subprocess, sys, tarfile, zipfile
O, INFO, DL = sys.argv[1], sys.argv[2], sys.argv[3]
info = json.load(open(INFO)); bad = []
for name, p in info.items():
    sd = os.path.join(O, p.get("source_dir") or "")
    if not p.get("license_files") or not os.path.exists(os.path.join(sd, ".pruned")): continue
    need = [f for f in p["license_files"] if not os.path.exists(os.path.join(sd, f))]
    if not need or not p.get("downloads"): continue
    src = os.path.join(DL, p["dl_dir"], p["downloads"][0]["source"])
    try:
        if zipfile.is_zipfile(src):
            z = zipfile.ZipFile(src); members = z.namelist()
            for f in need:
                m = [x for x in members if x == f or x.split("/", 1)[-1] == f]
                if m:
                    os.makedirs(os.path.dirname(os.path.join(sd, f)) or sd, exist_ok=True)
                    open(os.path.join(sd, f), "wb").write(z.read(m[0]))
        else:
            t = tarfile.open(src)
            for m in t:
                rel = m.name.split("/", 1)[-1] if "/" in m.name else m.name
                if rel in need and (m.isfile() or m.issym()):
                    dst = os.path.join(sd, rel); os.makedirs(os.path.dirname(dst), exist_ok=True)
                    f = t.extractfile(m)
                    if f: open(dst, "wb").write(f.read())
    except Exception as e:
        bad.append(f"{name}: {e}")
    miss = [f for f in need if not os.path.exists(os.path.join(sd, f))]
    if miss: bad.append(f"{name}: still missing {miss}")
print("\n".join(bad) or "all licence files restored")
