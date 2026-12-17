# DHB-OS plan

Vision (2026-12-15): light and tight, no bloatware, install only what you
need. Polished and easy like Zorin OS, without all its preinstalled apps.

Base decision (2026-12-15): **Debian stable (trixie) + minimal KDE Plasma.**
Debian carries kernel/security/base maintenance so a solo maintainer can spend
time on DHB-OS's identity (clean defaults, Welcome app, branding, installer)
instead of rolling-release breakage. An Arch edition for power users can reuse
the same package policy and Welcome bundles later; it is a variant, not a
restart.

## Milestones

### v0.1 — Bootable proof (current scaffold)

- [x] live-build configuration for Debian trixie, amd64, UEFI + BIOS ISO
- [x] Explicit minimal core package list (no desktop metapackage pile)
- [x] Calamares installer configuration with DHB branding placeholder
- [x] First-boot Welcome script (kdialog) offering optional bundles
- [x] Scaffold check script
- [x] GitHub Actions ISO build workflow prepared
      (`.github/workflows/build-iso.yml`; repo owner adds the file once,
      because the automation token cannot push workflow files)
- [x] First ISO build — GitHub Actions, 2026-12-15, artifact
      `dhb-os-0.1-iso` (ISO + SHA256 + package list, 14-day retention)
- [x] Download the artifact and record ISO size (1.6 GB) / package count
      (1,224 in the local build)
- [x] Boot the ISO in a VM (UEFI) — reached the SDDM login screen,
      Plasma Wayland session, 2026-12-17
- [x] Fix whatever the first build/boot breaks: live session had no user
      account (`user-setup` dropped with recommends off); fixed in
      `acf66da`, needs a rebuilt ISO to verify
- [x] Phase 1 step 1 (2026-12-17): Phase 0 audit keeps applied —
      40 core + 6 live-only packages added, manifest checks grown;
      next CI build is the one to download and test
- [ ] Live session reaches Plasma desktop (autologin) on the rebuilt ISO
- [ ] Install from the live session into a VM disk, reboot into installed system
- [ ] Measure: idle RAM, installed size

Revised phase plan (audit + CI gates before any further download):
`docs/PHASES.md`.

### v0.2 — Identity

- [ ] Real branding: logo, wallpaper, Plymouth boot splash, SDDM theme,
      Calamares slideshow (one strong idea, simple)
- [ ] Welcome app as a proper small GUI instead of kdialog, reading
      `welcome/bundles.json`, with download sizes shown before installing
- [ ] Sensible KDE defaults: panel layout, shortcuts, dark/light choice
- [ ] Flathub remote configured out of the box in Discover
- [ ] English and Arabic first-class (no French focus) in the installer/Welcome flow

### v0.3 — Hardware reality

- [ ] Test live USB on real laptops (starting with a spare/old machine,
      never the main daily driver first)
- [ ] Wi-Fi/Bluetooth/audio/firmware check on Intel, AMD and Realtek hardware
- [ ] NVIDIA driver path documented and tested (Debian non-free driver)
- [ ] Secure Boot verified with shim
- [ ] Battery/power profile defaults checked on a laptop

### v1.0 — First public release

- [ ] Signed ISO + checksums, release notes, download page
- [ ] Update policy written down (Debian point releases + security)
- [ ] Support channel and bug-report template
- [ ] Website: what DHB-OS is, screenshots, honest hardware requirements

## Targets (verify, don't promise)

- ISO size: around 2 GB or under
- Idle RAM at desktop: under ~800 MB
- Installed core: as small as the package policy allows; measured each build
- Boot to login: fast, no services that don't earn their place

## Rules that don't change

- Nothing preinstalled that a normal user didn't ask for; bundles are opt-in.
- No Snap, no telemetry, no ads.
- Every core package must justify itself in `docs/PACKAGE-POLICY.md`.
- Test installs in a VM first, always.
