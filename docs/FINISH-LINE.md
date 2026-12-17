# Finish line — exact sequence for Youness (2026-12-17)

All phase preparation is done in text/config. What remains needs
your hands, in this order. One download total for the Phase 1 gate.

## 1. Push the binary assets (normal git push / upload)

These exist locally with SHA-256 recorded in `branding/README.md`;
Muse's push route carries text only, so they are not in the remote
repo yet. Push exactly:

- `branding/falcon-logo.png`
- `branding/falcon-mark-transparent.png`
- `branding/identity-sheet.png`
- `branding/mock-desktop-v2.png`
- `branding/mock-login-v2.png`
- `branding/wallpapers/*.png` (21 nature/falcon wallpapers)
- `config/includes.chroot/usr/share/wallpapers/dhb/*.jpg`
  (21 JPGs incl. `default.jpg` and `login.jpg` — these enter the ISO)
- `config/includes.chroot/etc/calamares/branding/dhb/logo.png`

Verify after push: file count on GitHub matches, and spot-check one
SHA-256 against `branding/README.md`.

## 2. Add the CI verify step

Paste the step from `docs/CI-VERIFY-SNIPPET.md` into
`.github/workflows/build-iso.yml` between "Build ISO" and "ISO info".
(Muse cannot push workflow files.)

## 3. Run the build

GitHub → Actions → **Build DHB-OS ISO** → Run workflow from **main**
(fresh run, never "Re-run jobs" on an old run).
Check the log: scaffold check PASS, verify-iso PASS (EFI + BIOS
entries, manifest incl. user-setup), note ISO size + SHA256.

## 4. Download once

Artifact `dhb-os-0.1-iso` from that run. Verify SHA256 matches log.

## 5. VM gate (UEFI)

- [ ] Live session autologins to Plasma desktop, no password screen
      → screenshot
- [ ] Falcon wallpaper + dark defaults visible → screenshot
- [ ] Installer launches, branding shows falcon, no slogan
- [ ] Network + audio up in live session
- [ ] Install to VM disk (erase, ext4), reboot installed system
- [ ] Login with created user; Welcome appears once → screenshot
- [ ] Second login: Welcome does not reappear
- [ ] No live leftovers: no `dhb` user, `dpkg -l | grep live-` clean
- [ ] Idle RAM `free -h` after settling; installed size `df -h`;
      boot time to desktop (stopwatch is fine)

Send screenshots + numbers. Then the installer matrix
(`docs/INSTALLER-TEST-MATRIX.md`) and hardware checklist
(`docs/HARDWARE.md`) run case by case, spare machines first.
