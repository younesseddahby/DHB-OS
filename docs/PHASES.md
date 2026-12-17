# DHB-OS phases — revised 2026-12-17

Written after the first boot test. The ISO booted to the Plasma login
screen, but the live session had no user account: `user-setup` was missing
because live-config only Recommends it and the build disables recommends.
One missing package wasted a 1.6 GB download. These phases exist so that
never happens again: **batch changes per phase, verify in CI before any
download, one download per phase gate.**

## Rules for every phase

1. **No download without CI proof.** Before Youness downloads an ISO, CI
   must verify the image contents (see Phase 0 gates). A green build alone
   is not proof.
2. **Recommends are decisions.** `--apt-recommends false` stays (it is why
   the ISO is 1.6 GB), so every package whose Recommends matter must be
   audited and the needed ones named explicitly in the package lists.
3. **Critical-package manifest.** `scripts/check.sh` and CI assert the
   packages the system cannot function without (live user creation,
   display manager, installer, bootloader, network, audio). If one is
   missing from the built image, the build fails in CI, not on a laptop.
4. **Gate before next phase.** A phase is done only when its gate evidence
   exists (screenshot, log, measurement). No stacking new work on an
   unproven base.
5. **His screen is ground truth.** Claims match what was actually seen in
   the VM or on hardware, never what the config intended.

## Phase 0 — Audit and CI gates (no download)

Goal: make the build prove itself.

- [x] Audit every core/live package's Recommends; record keep/drop
      decisions in `docs/PACKAGE-POLICY.md`. Done 2026-12-17: trixie
      indexes vs the 1,217 installed packages, 79 absent Recommends
      each decided keep/drop with reason (incl. `kwallet6` already
      present as a dependency; no `kwalletd6` exists in trixie).
      Package lists themselves change in Phase 1, one batch.
- [x] `scripts/verify-iso.sh`: asserts EFI + BIOS boot entries
      (`EFI/BOOT/BOOTX64.EFI`, isolinux), volume label, kernel/initrd,
      and the critical-package manifest in the squashfs
      `var/lib/dpkg/status` (incl. `user-setup`, `live-config`, `sddm`,
      `calamares`, `grub-efi-amd64`, `shim-signed`, `network-manager`,
      `pipewire`). Tested 2026-12-17 against the local BIOS-only ISO:
      fails honestly on exactly the two known defects (no EFI entry,
      no `user-setup`), passes everything else.
- [ ] CI runs it: Youness adds the verify step to the workflow
      (`docs/CI-VERIFY-SNIPPET.md`; Muse cannot push workflow files).
      Until then the gate exists but CI does not enforce it.
- [ ] CI smoke boot: QEMU headless boot of the ISO in the runner, wait
      for the graphical target / SDDM, capture a screenshot artifact.
      If KVM is unavailable in the runner, boot with TCG and a timeout,
      or fall back to the content assertions above — but record which.
- [x] `scripts/check.sh` grows the same manifest checks for the source
      lists, so a missing critical package fails before a build starts.
      Done 2026-12-17 in both python and sh-fallback paths (fallback
      previously missed `user-setup` — fixed). Proven: passes on the
      real lists, fails on a copy with `user-setup` removed, both paths.

Gate: a deliberately broken package list fails CI. The fixed list passes
with boot entries and manifest verified in the image.

## Phase 1 — Complete core, proven live + install (one download)

Goal: the first ISO that fully works, downloaded once.

- [x] Apply the Phase 0 keep decisions to the package lists.
      Done 2026-12-17: 40 core keeps + 6 live-only keeps added
      (114 core, 12 live-only), every name verified in the trixie
      indexes, Calamares removal list covers all live packages,
      check.sh manifest grown in both paths and proven to fail
      when a kept critical package is removed.
- [ ] Live session: autologin to Plasma desktop, no password screen,
      installer launchable from the desktop, network and audio up.
- [ ] Install in a UEFI VM: Calamares completes, reboot into the
      installed system, login with the created user, Welcome appears once.
- [ ] Verify installed system has no live leftovers: no `dhb` live user,
      no live packages, no autologin unless chosen in the installer.
- [ ] Measure and record: ISO size, idle RAM, installed size, package
      count, boot time to desktop.

Gate: Youness's VM screenshots of live desktop + installed desktop +
Welcome, with measurements recorded in `docs/PLAN.md`.

## Phase 2 — Identity and defaults

Goal: it stops looking like stock Debian KDE. The mark is locked
(2026-12-17): minimized filled silver falcon head on graphite, deep-red
eye, no slogan — see `docs/BRANDING.md` and `branding/`. This phase
builds from that mark, not from new guesses. Note the branding PNGs are
local-only until a normal git push (snapshot-push carries UTF-8 only).

- [~] Logo/wordmark assets, wallpaper, SDDM, Calamares branding and
      slideshow prepared in text/config 2026-12-17 (see BRANDING.md);
      Plymouth theme + binary assets in repo + on-screen proof remain.
- [~] KDE defaults prepared: Breeze Dark, Noto Sans, cursor, lock/login
      wallpaper, skel desktop wallpaper. Panel layout/shortcuts stay
      stock until gate screenshots.
- [~] Hostname + os-release say DHB-OS in config/hook; About page proof on screen remains.
- [ ] English and Arabic first-class, no French focus: installer languages, locale packs, keyboard
      layouts, Arabic font coverage verified on screen.

Gate: screenshots of boot, login, desktop, installer in EN/AR.

## Phase 3 — Welcome and bundles

Goal: "install only what you need" becomes the product.

- [~] Welcome (kdialog) now shows bundle size estimates before install,
      total on confirm, progress dialog, log + retry on failure,
      skip = clean; mock-tested 2026-12-17 (selection/skip/failure).
      Proper GUI reading bundles.json (now version 2, with sizes) remains.
- [~] Flathub user remote added by Welcome before selection, so Discover
      sees it even when all bundles are skipped; on-screen proof remains.
- [ ] Every bundle tested end to end in a VM snapshot: install, launch
      the apps, remove, system still clean. Gaming bundle includes the
      i386/Steam path; communication includes Telegram Flatpak.
- [ ] Bundle definitions versioned; adding a bundle is a data change,
      not a code change.

Gate: per-bundle pass/fail table from VM tests.

## Phase 4 — Installer hardening

Goal: installing cannot eat someone's disk or strand them.

- [~] Prep done 2026-12-17: Calamares config audited, gaps fixed
      (cryptsetup + cryptsetup-initramfs in core for LUKS,
      grub-efi-amd64-signed for Secure Boot, root-fs tools moved to
      core so install does not remove them, GRUB os-prober enabled).
      Test matrix + log locations in `docs/INSTALLER-TEST-MATRIX.md`.
      Running the matrix in VMs remains — gate open.
- [ ] Failure behavior: installer errors leave the disk untouched or
      recoverable; logs saved where a bug report can attach them.
- [ ] Post-install checklist automated where possible: bootloader entry,
      fstab, machine-id, network, updates configured.

Gate: matrix results recorded; every failure either fixed or documented
as a known limitation before any public release.

## Phase 5 — Real hardware

Goal: leave the VM. Spare/old laptops first, never the main machine.

- [~] Prep done 2026-12-17: `docs/HARDWARE.md` — firmware coverage
      audited (firmware-amd-graphics was missing, added to core),
      NVIDIA path documented (untested), power defaults reviewed,
      live-USB checklist + report command written. Hardware runs remain.
- [ ] Live USB boot on real hardware: Wi-Fi, Bluetooth, audio, camera,
      suspend/resume, brightness, function keys, battery reporting.
- [ ] Install on a spare disk and daily-drive it for a week.

Gate: hardware report per machine; blockers fixed or listed honestly.

## Phase 6 — Release engineering, v1.0

Goal: other people can download, verify, install, update, report bugs.

- [~] Prep done 2026-12-17: `docs/RELEASE.md` (versioning, cadence,
      signed-checksum process, update policy, templates, trademark
      checklist), `docs/WEBSITE.md` private copy draft,
      `.github/ISSUE_TEMPLATE/bug_report.md`,
      `docs/FINISH-LINE.md` exact sequence for Youness.
      Publishing anything remains his decision — gate open.

Gate: a stranger can go from website to installed desktop using only the
published instructions, on a machine we have never seen.

## Prep batch 2026-12-17 (ISO built in CI, download postponed — slow net)

No gate claimed. Prepared while the Phase 1 gate waits on download:
- dhb-* package skeletons in `packaging/` + `docs/PACKAGE-REPO.md`
  (anti-repack layer; not built/tested yet).
- Plymouth falcon theme files prepared, disabled until VM-proven
  (`docs/PLYMOUTH.md`); hook still selects spinner.
- EN/AR audit (`docs/EN-AR.md`): Arabic fonts already via
  fonts-noto-core; `hunspell-ar` added to core (122 core, 9 live).
- Offline bundles design (`docs/OFFLINE-BUNDLES.md`), design only.

## Prep batch 2026-12-17 (dhb packages proven building)

Youness: forget ISO download for now, proceed, he will try both ISO
versions later. No ISO/VM/hardware gate claimed.

- dhb-welcome, dhb-defaults, dhb-branding .debs build locally via
  `scripts/build-dhb-packages.sh` (dpkg-deb, no debhelper), install +
  remove cleanly in a fake root; dhb-welcome executable, 21 wallpapers
  in dhb-branding. Not signed/hosted/in ISO yet.
- `scripts/vm-gate-check.sh`: run inside installed VM, PASS/FAIL +
  RAM/size/package count, paste output back.
- `scripts/bundle-test.sh`: per-bundle install/binary/remove in a VM
  snapshot.
- CI package-build workflow snippet in docs/CI-VERIFY-SNIPPET.md
  (Youness adds it; Muse cannot push workflows).
