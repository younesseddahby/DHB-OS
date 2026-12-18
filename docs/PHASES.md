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
- [x] CI runs it: Youness added the verify step to the workflow
      2026-12-17 and an ISO was built in CI with it; download/VM gate
      postponed (slow net, he will try both ISO versions later).
      Note `hunspell-ar` landed after that build, so that ISO does
      not contain it yet.
- [~] CI smoke boot prepared 2026-12-17 (see prep batch below):
      in-ISO `dhb-smoke.service` marker + `scripts/ci-smoke-boot.sh`
      QEMU headless boot with serial log + screenshot artifacts,
      KVM when `/dev/kvm` is exposed, TCG with longer timeout
      otherwise. Negative-tested locally against the old broken ISO
      (must fail, no false pass); a pass on a real new ISO can only
      be proven by the next CI build once Youness adds the snippet
      (`docs/CI-VERIFY-SNIPPET.md`). Gate not claimed.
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
      wallpaper, skel desktop wallpaper.
- [ ] Desktop layout DECIDED 2026-12-18 (Youness, from photos of his own
      Arch/KDE setup; supersedes the earlier bottom-panel pick): slim top
      bar (falcon launcher left, clock center, tray right — network speed,
      notifications, clipboard, volume, brightness, keyboard layout,
      WiFi, battery) + floating centered dock at bottom (falcon launcher,
      Dolphin, Firefox ESR, Settings, Konsole, Discover), zero desktop
      clutter. Launcher menu and control-center panel in the same graphite
      identity. Mockups v2 (desktop/launcher/control) sent for his
      approval before build; top panel + floating dock panel are native
      Plasma, the control center needs a custom plasmoid or themed tray
      popups — decide at build time.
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

## Prep batch 2026-12-17 (Phase 0 CI QEMU smoke boot)

No gate claimed: the smoke pass on a real new ISO can only be proven
by the next CI build. This batch makes that build prove live
autologin before any download — the first ISO's exact failure.

- In-ISO marker: `dhb-smoke.service` gated by
  `ConditionKernelCommandLine=dhb.smoke=1`, so it is inert in normal
  live and installed boots (no flag, no run; Calamares may copy it,
  it stays inert). `dhb-smoke-check` polls up to 300s for the live
  user to exist, SDDM active, and a user session present, then
  prints `DHB-SMOKE-OK` / `DHB-SMOKE-FAIL: <reasons>` to serial,
  journal, and `/run/dhb-smoke-result`. No new packages.
- `scripts/ci-smoke-boot.sh`: extracts kernel/initrd from the ISO,
  boots headless in QEMU with the ISO as CD and `dhb.smoke=1` +
  serial console on the command line (boot entries themselves stay
  proven by `verify-iso.sh`; no OVMF needed). KVM when `/dev/kvm`
  is exposed, TCG otherwise with a longer timeout (600s/1500s).
  Captures `serial.log` + `screenshot.ppm`; exit 0 only on
  `DHB-SMOKE-OK` with a present, non-blank screenshot.
- CI snippet in `docs/CI-VERIFY-SNIPPET.md`: add `qemu-system-x86`
  to build tools, smoke step after Verify ISO contents, smoke
  artifacts uploaded `always()`; a failed smoke means no ISO
  artifact. Youness adds it (Muse cannot push workflows).
- `scripts/check.sh` asserts the marker files, the cmdline gate,
  hook enablement, and script syntax in both python and sh paths.
- Tested 2026-12-17 on Muse's VM (qemu-system-x86 installed there,
  TCG only, no /dev/kvm): marker logic mock-tested OK and FAIL
  (no-user) paths; script argument/timeout/VGA validation exits 2;
  check.sh PASS in python and sh-fallback paths and FAILs in both
  when the cmdline gate is removed from a copy. Negative boot test
  against the old local ISO (no user-setup, no marker service):
  bounded 600s timeout, exit 1, no `DHB-SMOKE-OK`, serial log +
  screenshot artifacts produced — no false pass, no hang. The
  screenshot was blank in that run (SDDM started but the greeter
  never rendered under slow TCG; dbus.service failed repeatedly in
  the serial log), so screenshot rendering on a good ISO is NOT
  proven locally; `DHB_SMOKE_VGA=std` is the documented fallback if
  the first CI run's screendump is blank despite `DHB-SMOKE-OK`.

## Phase A — Identity leaks fix (2026-12-18, gate open)

VM gate passed 2026-12-18 (live desktop, branded installer, install,
reboot, falcon login, Welcome). The leaks Youness spotted are fixed
in config; the gate for this phase is the next CI build's
verify-iso identity assertions plus his VM screenshots (boot menu,
live desktop, About). No gate claimed yet.

- Boot menu: `0200-dhb-boot-menu.hook.binary` renames generated
  GRUB/isolinux entries to "DHB-OS Live" / "DHB-OS Live (safe
  graphics)", loads the graphite GRUB theme
  (`config/includes.binary/boot/grub/themes/dhb/theme.txt`,
  desert-night background), sets timeout 5, drops the stock Debian
  isolinux splash/colors, rewrites `.disk/info`. The hook fails the
  build if a Debian entry survives. A 640x480 falcon isolinux splash
  is a binary asset still to add.
- Install icon: includes override of
  `calamares-install-debian.desktop` says "Install DHB-OS" with the
  falcon icon; the calamares-settings-debian autostart copies it to
  the live desktop, and removing that package on install removes
  the mechanism, so it stays live-only. No skel/Desktop copy (that
  would leak into the installed user).
- Default wallpaper: desert-night seed in skel AND /etc/xdg, plus
  `dhb-apply-wallpaper` first-login guarantee (a seeded appletsrc
  containment can be orphaned by Plasma's real activity/screen
  containment, which is how the stock wallpaper won). Marker file
  means user changes are never overridden.
- os-release/About: canonical `packaging/dhb-branding/os-release`
  shipped by dhb-branding to /usr/lib/os-release (NAME/PRETTY_NAME
  DHB-OS, ID=dhb, ID_LIKE=debian, LOGO=dhb-falcon, placeholder
  HOME_URL until reveal — the private repo URL no longer reaches
  users, same for Calamares branding URLs and package Homepages).
  Until the packages are in the ISO, the byte-identical includes
  copy is the carrier and the hook verifies it landed.
- Hostname: live `dhb-live` (bootappend), installed default `dhb`
  (/etc/hostname + Calamares users hostname template, editable).
- Installed GRUB: distributor + graphite theme via dhb-defaults
  `/etc/default/grub.d/10-dhb.cfg`, theme files in dhb-branding,
  update-grub postinst.
- dhb-branding/dhb-defaults/dhb-welcome bumped to 0.2.0-1; .debs
  build and fake-root install/remove clean (postinst/postrm need
  `dpkg --force-script-chrootless` in a fake root).
- `scripts/check.sh` asserts all of the above incl. a boot-hook
  fixture, both python and sh-fallback paths.
  `scripts/verify-iso.sh` asserts them in the built ISO/squashfs,
  so the next CI build proves Phase A or fails before any download.
- Also pushed with this batch: the previously local-only CI smoke
  marker files (dhb-smoke.service, dhb-smoke-check,
  ci-smoke-boot.sh, CI snippet), because check.sh/hook/PHASES
  already referenced them. The workflow snippet itself is still
  Youness's edit (docs/CI-VERIFY-SNIPPET.md).

## Phase C — Welcome GUI, control center, To Do preinstalled (2026-12-18, gate open)

Approved by Youness ("go with c then I'll download and try when the
net allows me"; To Do in the dock approved same day). A+B+C tested
together in one CI build + one download + VM gate.

- DHB Welcome is a real GUI (Python3 + PyQt6 Widgets, graphite QSS),
  replacing kdialog: 7 bundle cards + Discover card, live total,
  Skip/Install, confirm/install/done/failed pages, EN/AR + RTL,
  bundles.json v3 single source of truth (sizes unchanged, all =
  755 MB). Installs via pkexec apt + user Flatpak (Telegram),
  marker on success/skip, never nags, re-openable with --force.
  Wording: "Packages are downloaded from the Debian repositories.
  Telegram comes from Flathub." New core package: python3-pyqt6.
  dhb-welcome 0.3.0-1.
- Control-center plasmoid `me.eddahby.dhb.control` (dhb-control
  0.1.0-1, own package): greeting, battery, brightness/volume,
  MPRIS media, RAM/CPU/network, WiFi/Bluetooth, Screenshot/Night/
  DND/Settings, EN/AR RTL, graceful in VM (absent hardware hides).
  Zero new packages expected; QML untested on real Plasma until gate.
- To Do preinstalled: packaging/dhb-todo builds pinned ToDo-APP
  fb998e66 (0.3.0+git20251215) from source in CI into
  config/packages.chroot; dock + Kickoff favorites seeded.
  WebKitGTK runtime libs added to core explicitly (honest cost
  ~+25-35 MB ISO download, measure on first CI .packages diff).
  CI workflow step is Youness's edit (packaging/dhb-todo/README.md).
- Core list: 130 packages. check.sh asserts Phase C wiring;
  all four dhb .debs build + fake-root clean.
- Gate: his workflow edit (dhb-todo step) -> run workflow ->
  verify-iso -> one download -> VM screenshots (Welcome EN/AR,
  control center, To Do from dock, installer, desktop).

## Phase D — Own APT repo + signing (2026-12-18, gate open)

Youness: "go D". Implemented and sandbox-verified; hosting + key
ceremony are his steps, gate open. Design: docs/PACKAGE-REPO.md.

- Hosting: private GitHub Releases cannot serve apt without an
  embedded token (leak) and a public repo would reveal DHB-OS, so
  private-now = signed flat repo as static files on the Oracle VM
  under an unguessable path on an existing domain (no new DNS/CT
  entry, no keys on the box). At reveal, migrate the same signed
  repo to GitHub Releases/R2 via a dhb-defaults sources update;
  signing key unchanged.
- Flat repo (deb <url> ./): five packages, one suite; dists/pool
  complexity not earned. scripts/apt-repo.sh builds + signs
  (Packages, Release/InRelease/Release.gpg, Valid-Until 90d),
  refuses without DHB_APT_KEY_ID.
- Signing custody: scripts/make-signing-key.sh run by Youness
  (ed25519, passphrase, 5y); public key ships in dhb-defaults
  /usr/share/keyrings/dhb-archive-keyring.asc (armored, Signed-By
  pinned); private key only in his offline backup + Actions
  secrets. Never git/chat/ISO/VM.
- dhb-defaults 0.4.0-1 ships dhb.sources DISABLED, placeholder
  URI, until hosting+key live. scripts/bump-dhb-package.sh is the
  version-bump flow. docs/publish-apt-workflow.yml prepared for
  his workflow commit (build, sign from secrets, rsync, weekly
  re-sign; dhb-todo optional input).
- Verified: scripts/test-apt-repo.sh PASS (throwaway key): apt
  update signature OK, download OK, tampered .deb rejected,
  tampered Release rejected. check.sh asserts Phase D wiring.
- His steps: key ceremony, secrets, real URI + enable sources,
  workflow copy, VM upgrade proof (install -> publish bump ->
  apt upgrade, no reinstall). Phase E public-ready only on his
  reveal order.
