# Test image next-dev21 (2026-11-27): SFTP server

**Emulator-tested only.** Replaces dev20; contains everything of dev12 to dev20.
Version `v0.1.0-90-g3a00f17`.

Files: `nimblezero-dev21.nzu` (update file), `nimblezero-next-dev21.img.xz` (image;
flashing erases the card), `dev21-server/index` (for the online update test).

## What changed

- **SFTP**: file transfer through the SSH server, for FileZilla, WinSCP, Cyberduck,
  `sftp` and file managers that speak SFTP. Server: Green End SFTP server 2
  (`gesftpserver`, GPL-2.0+, 82 KB) in the base system; the SSH server (dropbear) starts
  it for every SFTP session. Log in as `zero` with zero's password; root can never log in.
- **Services > SFTP (file transfer)**: on / off. On by default; it works while the SSH
  server is on (the help line says so when SSH is off). Off: SFTP sessions are refused,
  SSH logins still work. `nz-admin sftp on|off`.
- `scp` is not part of this: modern `scp` clients use SFTP anyway (OpenSSH 9+).
- From earlier today, not in an image before: libgme and libsidplayfp are Buildroot
  packages (for the next package set), and set rebuilds keep packages made elsewhere.

## Emulator results

`tests/compat/sftp.script`: 32/32. The emulator has no network, so the device's own SSH
client connected to itself: an SFTP session answered (protocol version 3), none was
possible with SFTP off, Services switched it back on.

## What to check on the device

1. Services: SSH server on, SFTP on. From the PC: `sftp zero@<address>` (address in the
   help line), then `ls`, `put somefile`, `get somefile`.
2. FileZilla or WinSCP: protocol SFTP, port 22, user zero: browse, copy a file both ways.
3. SFTP off in Services: the PC's client must be refused; `ssh zero@...` still works.
