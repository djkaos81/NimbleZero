#!/usr/bin/env python3
"""System slots under QEMU: several starts of one card, with the firmware's part emulated.

QEMU starts a kernel directly; there is no Raspberry Pi firmware in it.  This harness does
what the firmware is DOCUMENTED to do, by reading the card image before every start:
  * autoboot.txt on partition 1: [all] boot_partition=N, [tryboot] boot_partition=M
  * the start uses M once if the previous shutdown was a restart with the argument
    "0 tryboot" (seen as the kernel's line "Restarting system with command '0 tryboot'"),
    otherwise N - also after a power cut
  * kernel, device tree and cmdline.txt are taken from that partition
Whether the firmware of a Cardputer Zero behaves like this is NOT shown by these tests.

usage: qemu-slots.py sdcard.img outdir script [--usb-drive img]...
script lines:
  name :: shell command        pass = exit status 0
  @restart COMMAND             run COMMAND (it restarts the system), then start again
  @hardoff                     cut the power (no shutdown), then start again
  @hardoff-during SECONDS :: COMMAND   start COMMAND, cut the power after SECONDS, start again
  @expect-no-start             the start that follows must fail (kernel panic or no shell);
                               the power is then cut and the card started again
  @expect-slot N               the start that follows must be from partition N (2 or 3)
"""
import sys, os, subprocess, tempfile, time, struct, re, shutil, select, json

img, out, script = sys.argv[1], sys.argv[2], open(sys.argv[3]).read()
drives = [sys.argv[i + 1] for i, a in enumerate(sys.argv) if a == "--usb-drive"]
os.makedirs(out, exist_ok=True)
tmp = tempfile.mkdtemp(prefix="nzslots.")
work = os.path.join(tmp, "sd.img"); subprocess.run(["cp", "--sparse=always", img, work], check=True)
size = max(os.path.getsize(work), int(float(os.environ.get("NZ_CARD_GB", "4")) * (1 << 30))); p2 = 1
while p2 < size: p2 <<= 1
os.truncate(work, p2)
res = {"image": os.path.basename(img), "tests": []}
def T(name, ok, detail=""):
    res["tests"].append({"test": name, "ok": bool(ok), "detail": detail[:400]}); print(("PASS " if ok else "FAIL ") + name, "-", detail[:200].replace("\n", " | "), flush=True)
def part_offset(n):
    with open(work, "rb") as f: mbr = f.read(512)
    return struct.unpack("<I", mbr[446 + 16 * (n - 1) + 8:446 + 16 * (n - 1) + 12])[0] * 512
def fat_get(n, name, dst):
    return subprocess.run(["mcopy", "-n", "-o", "-i", f"{work}@@{part_offset(n)}", f"::{name}", dst], capture_output=True).returncode == 0
def firmware(tryboot):
    a = os.path.join(tmp, "autoboot.txt")
    if not fat_get(1, "autoboot.txt", a): return None, "no autoboot.txt on partition 1"
    t = open(a).read(); sec = {}; cur = None
    for l in t.splitlines():
        l = l.strip()
        if l.startswith("["): cur = l
        elif l.startswith("boot_partition="): sec[cur] = int(l.split("=")[1])
    n = sec.get("[tryboot]") if tryboot else sec.get("[all]")
    d = os.path.join(tmp, "fw"); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    for f in ["Image", "bcm2710-rpi-3-b.dtb", "overlays/disable-bt.dtbo", "cmdline.txt"]:
        if not fat_get(n, f, os.path.join(d, os.path.basename(f))): return n, f"partition {n} has no {f}: the device would not start"
    subprocess.run(["fdtoverlay", "-i", f"{d}/bcm2710-rpi-3-b.dtb", "-o", f"{d}/qemu.dtb", f"{d}/disable-bt.dtbo"], check=True)
    m = re.search(r"root=(\S+)", open(f"{d}/cmdline.txt").read())
    return n, m.group(1) if m else "no root= in cmdline.txt"

lines = [l for l in script.splitlines() if l.strip() and not l.startswith("#")]
li = 0; tryboot = False; boot = 0; expect_slot = None; expect_fail = False; serial = open(os.path.join(out, "serial.log"), "wb")
while True:
    boot += 1
    n, root = firmware(tryboot)
    if n is None or not str(root).startswith("/dev/"):
        T(f"start {boot}: firmware finds a startable slot", False, str(root)); break
    print(f"--- start {boot}: {'tryboot, ' if tryboot else ''}partition {n}, {root}", flush=True)
    if expect_slot is not None:
        T(f"start {boot} is from partition {expect_slot}", n == expect_slot, f"partition {n}" + (" (try)" if tryboot else "")); expect_slot = None
    tryboot = False
    cmdline = (f"root={root} rootfstype=ext4 rootwait ro console=tty1 console=ttyAMA0,115200 fbcon=font:6x8 "
               "bcm2708_fb.fbwidth=320 bcm2708_fb.fbheight=170 bcm2708_fb.fbdepth=16 nz.qemu=1 loglevel=4")
    cmd = ["qemu-system-aarch64", "-M", "raspi3b", "-kernel", f"{tmp}/fw/Image", "-dtb", f"{tmp}/fw/qemu.dtb",
           "-drive", f"file={work},if=sd,format=raw", "-append", cmdline, "-serial", "stdio", "-display", "none",
           "-device", "usb-kbd", "-no-reboot"]
    for i, d in enumerate(drives):
        cmd += ["-drive", f"file={d},if=none,id=usb{i},format=raw,readonly=on", "-device", f"usb-storage,drive=usb{i}"]
    q = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    buf = b""; allout = b""
    def expect(pat, timeout):
        global buf, allout
        end = time.time() + timeout
        while time.time() < end:
            m = re.search(pat, buf)
            if m:
                pre = buf[:m.end()]; buf = buf[m.end():]; return pre
            r, _, _ = select.select([q.stdout], [], [], 1)
            if r:
                d = os.read(q.stdout.fileno(), 65536)
                if not d: break
                serial.write(d); serial.flush(); buf += d; allout += d
            if q.poll() is not None: break
        return None
    def send(s): q.stdin.write(s.encode()); q.stdin.flush()
    def sh(c, timeout=900):
        send(c + "; echo __RC=$?__\n")
        o = expect(rb"__RC=(\d+)__\r?\n", timeout)
        if o is None: return None, ""
        txt = o.decode(errors="replace").replace("\r", "")
        rc = int(re.findall(r"__RC=(\d+)__", txt)[-1])
        return rc, re.sub(r"__RC=\d+__\s*$", "", txt).lstrip("\n")
    def wait_exit(timeout):
        expect(rb"\0never\0", timeout)          # drain output until QEMU exits
        ok = q.poll() is not None
        if not ok: q.kill()
        return ok
    o = expect(rb"(\n(~ )?# |Kernel panic)", 600)
    if o is None or b"Kernel panic" in o:
        q.kill(); q.wait()
        if expect_fail:
            T(f"start {boot} does not come up (as arranged)", True, allout[-160:].decode(errors="replace").strip()); expect_fail = False; continue
        T(f"start {boot}: reaches the test shell", False, allout[-300:].decode(errors="replace")); break
    if expect_fail:
        T(f"start {boot} does not come up (as arranged)", False, "it started"); expect_fail = False
    send("stty -echo; exec sh -c 'while IFS= read -r l; do eval \"$l\"; done'\n"); time.sleep(2); sh("true")
    again = False
    while li < len(lines):
        line = lines[li]; li += 1
        if line.startswith("@expect-no-start"): expect_fail = True; continue
        if line.startswith("@expect-slot "): expect_slot = int(line.split()[1]); continue
        if line.startswith("@restart "):
            send(line[9:] + "\n"); wait_exit(180)
            tryboot = b"Restarting system with command '0 tryboot'" in allout
            again = True; break
        if line.startswith("@hardoff-during "):
            secs, _, c = line[16:].partition("::")
            send(c.strip() + "\n"); time.sleep(float(secs)); q.kill(); q.wait(); again = True; break
        if line.startswith("@hardoff"):
            q.kill(); q.wait(); again = True; break
        name, _, c = line.partition("::")
        rc, o = sh(c.strip()); T(name.strip(), rc == 0, o.strip()[-400:])
        open(os.path.join(out, "script.log"), "a").write(f"### {name}\n$ {c}\n{o}\n[rc={rc}]\n")
    if not again:
        send("poweroff\n"); wait_exit(90); break
serial.close()
if os.environ.get("NZ_SAVE_DISK"): subprocess.run(["cp", "--sparse=always", work, os.environ["NZ_SAVE_DISK"]], check=True)
res["passed"] = sum(t["ok"] for t in res["tests"]); res["total"] = len(res["tests"])
json.dump(res, open(os.path.join(out, "results.json"), "w"), indent=1)
shutil.rmtree(tmp, ignore_errors=True)
print(f"\n{res['passed']}/{res['total']} passed; logs in {out}")
sys.exit(0 if res["passed"] == res["total"] and res["total"] else 1)
