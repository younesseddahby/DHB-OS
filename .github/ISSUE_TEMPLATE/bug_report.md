---
name: Bug report
about: Something broke in the live session, installer, or installed system
title: ""
labels: bug
---

**ISO version and checksum**
Filename: `dhb-os-…iso`
SHA256 (from `sha256sum`): 

**Where did it break?**
- [ ] Live session boot / login
- [ ] Installer
- [ ] Installed system boot / login
- [ ] Welcome bundles
- [ ] Hardware (Wi-Fi, audio, Bluetooth, suspend…)

**Machine / VM**
Model or VM software, CPU, RAM, disk size:
Firmware: UEFI / BIOS / Secure Boot on-off:

**What you did, step by step**
1.
2.

**What happened vs what you expected**

**Logs (attach files, do not paste secrets)**
- Installer: `~/.cache/calamares/session.log` from the live session
- Installed system: `journalctl -b -p warning --no-pager`
- Hardware: output of `lspci -nnk` and `lsusb`

**Partitioning choices** (installer bugs)
Erase / alongside / manual; filesystem; encryption on-off:
