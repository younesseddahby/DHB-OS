# Security Policy

## Supported versions

DHB-OS is alpha software. Only the latest published alpha receives
security attention; there is no stable release yet.

## Reporting a vulnerability

Please do **not** open a public issue for security problems. Use
GitHub's private vulnerability reporting on this repository
(Security tab → Report a vulnerability), or contact the maintainer
through the project site: https://younesseddahby.github.io/DHB-OS/

## Security defaults (what the ISO ships)

- Automatic **security-only** updates via unattended-upgrades
  (Debian security repository; regular updates stay user-controlled).
  Proof path: on an installed system check
  `systemctl status apt-daily-upgrade.timer` and
  `/var/log/unattended-upgrades/` after a security update exists.
- **ufw firewall enabled by default**, deny unsolicited incoming.
- **AppArmor** with the Debian profiles package installed and enabled.
- LUKS full-disk encryption offered by the installer.
- Signed DHB APT repository for dhb-* packages
  (see [docs/PACKAGE-REPO.md](docs/PACKAGE-REPO.md)).
- No telemetry, no ads, no Snap.

Deferred on purpose: USBGuard (can lock users out of their keyboard;
needs an opt-in UX first) and btrfs snapshot tooling (needs a btrfs
subvolume layout + GRUB integration proven in VM first).
