# Installer test matrix — Phase 4 prep (2026-12-17)

Status: UEFI erase case passed in VM 2026-12-18 (v0.1.0-alpha);
the rest still need VM runs. Audit 2026-12-18 (Task A) found the
exec sequence was missing the whole LUKS chain — fixed, see below.

## Calamares config audit findings

Already correct in `config/includes.chroot/etc/calamares/`:

- LUKS: `enableLuksAutomatedPartitioning: true` in partition.conf.
- Filesystems: ext4 (default), btrfs, xfs offered; manual partitioning
  allowed; swap choices none/small/suspend/file, default swap file.
- Offline install: welcome.conf checks storage/RAM/root only — the
  `internetCheckUrl` is present but internet is not in `check:` or
  `required:`, so no network is required to install.
- Bootloader: EFI grub with fallback install, boot entry id `DHB-OS`,
  timeout 5. BIOS path relies on `grub-pc-bin` in core (untested).
- Post-install cleanup: packages module removes every live-only
  package; check.sh enforces the removal list matches the live list.

Gaps found and fixed in this prep:

1. **LUKS tools were not in core.** `cryptsetup` arrived only as a
   dependency in the live image; an encrypted installed system needs
   `cryptsetup` + `cryptsetup-initramfs` explicitly. Added to core.
2. **Secure Boot chain incomplete.** `shim-signed` alone cannot boot:
   shim loads the signed GRUB. Added `grub-efi-amd64-signed` to core.
3. **Root-filesystem tools were removed on install.** btrfs-progs,
   lvm2, xfsprogs were live-only, so a btrfs/LVM/XFS root would lose
   its own fsck/scrub tools. Moved to core; removal list updated.
4. **Dual-boot detection silently off.** os-prober was in core but
   Debian GRUB defaults `GRUB_DISABLE_OS_PROBER=true`. Added
   `etc/default/grub` with it set to false, distributor `DHB-OS`.

5. **LUKS chain missing from exec sequence (2026-12-18).**
   `enableLuksAutomatedPartitioning: true` was set, but settings.conf
   had no `grubcfg`/`luksbootkeyfile`/`initramfscfg`/`initramfs`, so
   GRUB never got cryptodisk support and the installed initramfs was
   the live one (no crypttab/keyfile) — an encrypted install would
   not unlock root. Sequence now mirrors calamares-settings-debian
   (their module .conf files are used, not overridden), LUKS pinned
   to luks1 (GRUB cannot unlock LUKS2/Argon2id, no separate /boot in
   the automated layout), and `removeuser` (dhb) runs after unpackfs
   so the live account can never survive into an install.
6. **English default pinned (2026-12-18).** Welcome GeoIP off,
   locale America/New_York, en_US.UTF-8 + ar_MA.UTF-8 pre-generated,
   US keyboard first with Arabic second. Arabic selectable, never
   preselected. check.sh enforces all of it.

Uncertain, to prove in VM (do not guess): BIOS grub-install target
selection by Calamares' bootloader module; Secure Boot with shim +
signed grub + Debian kernel; LUKS + swap-file hibernation; btrfs
subvolume layout Calamares creates (does it make @/@home?).

## Test cases

Run each in a fresh VM snapshot. Record ISO version + SHA256, VM
firmware type, disk size, choices made, result, log file.

| # | Case | Setup | Pass criteria |
|---|------|-------|---------------|
| 1 | UEFI erase ext4 | UEFI, 25 GB disk, defaults | Installs, reboots to SDDM, login works, Welcome once |
| 2 | BIOS erase ext4 | SeaBIOS, 25 GB | Same; GRUB menu appears from MBR |
| 3 | Secure Boot | UEFI + SB on, erase ext4 | Boots installed system with SB still on (`mokutil --sb-state`) |
| 4 | Dual-boot | Disk with existing OS (e.g. Debian/Windows VM image), "alongside" | Both entries in GRUB menu, both boot |
| 5 | LUKS erase | UEFI, encryption checkbox, passphrase | Passphrase prompt at boot, unlocks, wrong passphrase rejected |
| 6 | btrfs root | UEFI, btrfs chosen | Boots, `btrfs filesystem show` sane, subvolumes recorded |
| 7 | Manual partitioning | UEFI, hand-made ESP + root + home | Installs to chosen partitions, home preserved on reinstall test |
| 8 | Offline install | VM network disconnected | Install completes with no network errors blocking |
| 9 | Cancel safety | Start install, cancel before exec phase | Disk unchanged, live session still usable |
| 10 | Failure log | Force a failure (e.g. tiny 8 GB disk) | Error shown, log file exists and is attachable |

## Logs for bug reports

- Calamares log: `~/.cache/calamares/session.log` in the live session
  (also `/root/.cache/calamares/session.log` depending on launch user).
- After install: `journalctl -b -1` for the failed boot,
  `/var/log/installer/` if present, `lsblk -f`, `efibootmgr -v`.
- Always attach: ISO filename + SHA256, VM/hardware, firmware mode
  (UEFI/BIOS/Secure Boot), partitioning choices.

## Post-install checklist (verify per case)

- [ ] Bootloader entry exists and is first (`efibootmgr -v` on UEFI)
- [ ] `/etc/fstab` matches actual partitions, no live-medium entries
- [ ] machine-id unique (not the live one)
- [ ] No `dhb` live user, no live packages (`dpkg -l | grep live-`)
- [ ] Network connects, audio plays, Bluetooth pairs
- [ ] Security updates configured (`systemctl status unattended-upgrades`)
- [ ] Welcome appears once, not on second login
