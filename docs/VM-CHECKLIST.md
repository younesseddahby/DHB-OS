# VM checklist — one-session proof

One VM, one sitting, top to bottom. Everything the config claims
but only a screen can prove: installer full flow, WhiteSur look,
launcher behavior, SDDM, hardware-ish checks, performance numbers,
signed apt repo, Welcome bundles, Arabic RTL.

Companion docs: `docs/INSTALLER-TEST-MATRIX.md` (LUKS, btrfs,
dual-boot, BIOS, offline — separate cases, not this session) and
`docs/HARDWARE.md` (real machines; a VM cannot prove battery,
brightness keys, or Wi-Fi firmware).

## Setup (record before booting)

- ISO file name + SHA256 (must match the CI log):
  `sha256sum dhb-os-*.iso`
- VM: UEFI firmware, 25 GB disk, **4 GB RAM** (proves the light
  claim; note if you used more), 2+ CPUs, 3D acceleration ON if
  available (blur needs it; note on/off — it changes §2 verdicts).
- Network: NAT is fine for install + apt. NAT ethernet is **not**
  Wi-Fi proof (see §7).
- Take a clean snapshot before first boot. Screenshot naming:
  `01-live-desktop.png`, `02-kickoff.png`, … in checklist order.
- Verdicts: ✅ pass / ❌ fail (screenshot + note) / N/A (VM has no
  such hardware — never mark N/A as pass).

## 1. Live boot

- [ ] GRUB menu says **DHB-OS Live** (not "Live Debian"), graphite
      theme, falcon; safe-graphics entry present. [SHOT]
- [ ] Live session autologins to the Plasma desktop, no password
      screen, hostname `dhb-live`.
- [ ] Desktop: desert-night wallpaper, slim top bar (falcon left,
      clock center, tray right), floating dock bottom-center,
      "Install DHB-OS" icon with falcon. [SHOT]

## 2. WhiteSur look (live, then re-check installed in §5)

- [ ] **Icons WhiteSur-dark**: Dolphin, Firefox, Settings, Konsole,
      Discover icons in dock/Kickoff are the WhiteSur set, not
      Breeze. Open Dolphin + Kate: folder/file icons match. [SHOT]
- [ ] **Plasma theme WhiteSur-dark**: top bar + dock + tray popups
      (click volume, network, clock) are dark/translucent WhiteSur,
      deep-red selection accent, no stock Breeze blue. [SHOT]
- [ ] **Window decoration (Aurorae WhiteSur-dark)**: titlebar
      buttons on the **left** (close/min/max), maximized window is
      borderless under the top bar. [SHOT]
- [ ] **Kvantum (WhiteSurDark)**: Dolphin/Kate/Settings widgets —
      buttons, scrollbars, menus — render the Kvantum style, not
      flat Breeze. Settings → Appearance shows Kvantum selected.
- [ ] **Blur**: open Kickoff/dashboard or a tray popup over the
      wallpaper — background behind it is blurred, not just dark.
      If 3D accel is off / software rendering, record "blur not
      provable in this VM" instead of failing it; check
      `qdbus6 org.kde.KWin /KWin supportInformation | grep -i composit`
      or Settings → Desktop Effects shows Blur enabled.
- [ ] **Cursor Bibata-Modern-Ice**: white Bibata pointer on desktop
      and inside apps (check again on SDDM in §5).
- [ ] **Sounds Oxygen**: volume change / notification makes the
      Oxygen sound; Settings → Sound theme shows Oxygen.
- [ ] Config truth (Konsole, paste output into the report):

```sh
kreadconfig6 --file kdeglobals --group Icons --key Theme          # WhiteSur-dark
kreadconfig6 --file kdeglobals --group KDE --key widgetStyle      # kvantum
kreadconfig6 --file plasmarc --group Theme --key name             # WhiteSur-dark
kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme
kreadconfig6 --file kwinrc --group Plugins --key blurEnabled      # true
kreadconfig6 --file kcminputrc --group Mouse --key cursorTheme    # Bibata-Modern-Ice
kreadconfig6 --file kdeglobals --group Sounds --key Theme         # oxygen
ls /usr/share/icons/WhiteSur-dark/index.theme \
   /usr/share/plasma/desktoptheme/WhiteSur-dark/metadata.json \
   /usr/share/Kvantum/WhiteSurDark/WhiteSurDark.kvconfig
```

## 3. Launcher: Meta dashboard vs top Kickoff

Expected design: top-bar falcon = small **Kickoff** menu
(click only); dock falcon + Meta key + Alt+F1 = full
**Application Dashboard** (kickerdash). Mechanism (Plasma 6.3,
root-caused 2026-12-22 after Meta stayed dead): modifier-only
Meta is a normal kglobalaccel binding since 6.1; the widget
binding is authoritative in appletsrc
`[Containments][3][Applets][9][Shortcuts] global=Meta,Alt+F1`
(Plasma re-registers "activate widget <id>" from there each
login, clobbering kglobalshortcutsrc-only seeds), the
"activate application launcher" action is unbound so it cannot
pick the top-bar Kickoff, and `dhb-launcher repair` (xdg
autostart) rewrites the binding for the real applet ID on
existing/drifted accounts. This section proves it on screen,
fresh and drifted.

- [ ] Click **top-bar falcon** → small Kickoff menu (favorites,
      search, power row), not full-screen. [SHOT]
- [ ] Click **dock falcon** → full-screen Application Dashboard
      grid. Esc closes it. [SHOT]
- [ ] Press **Meta/Win alone** → Application Dashboard.
      Press Meta again → it closes (toggle). If Kickoff opens
      or nothing happens, ❌ with the config truth below attached.
- [ ] **Alt+F1** → Application Dashboard; Esc closes.
- [ ] Type-to-search in both launchers finds Firefox/Kate/To Do;
      To Do launches from the dock.
- [ ] **Existing/drifted account** (the real-world case): on an
      account where Meta was dead, `sudo apt update && sudo apt
      upgrade` (dhb-defaults 0.6.18+), log out, log in, then
      Meta alone → Application Dashboard, top-bar falcon still
      small Kickoff. No manual shortcut editing.
- [ ] Config truth (Konsole, paste into the report):

```sh
dhb-launcher id        # containment + kickerdash applet ID
grep -A1 Shortcuts ~/.config/plasma-org.kde.plasma.desktop-appletsrc
grep -E 'activate (application launcher|widget)' ~/.config/kglobalshortcutsrc
cat ~/.config/dhb-super-repair-v2   # repaired applet ID
```

Pass = `[Shortcuts] global=Meta,Alt+F1` under the kickerdash
applet ID that `dhb-launcher id` prints, launcher action
`=none,...`, and Meta/Alt+F1 both toggle the dashboard.

## 4. Installer full flow (erase, ext4, swap file)

- [ ] Launch **Install DHB-OS** from the desktop icon. Welcome page:
      falcon logo small and uncropped, "DHB-OS", no slogan, no
      Debian text anywhere. [SHOT]
- [ ] **Arabic peek (RTL proof, §10)**: switch installer language
      to العربية on the welcome page → whole page mirrors RTL,
      Arabic renders (no tofu boxes). [SHOT] Switch back to English
      for the rest of the install.
- [ ] Locale page: pick your region/timezone; keyboard page: test
      typing in the test box (add Arabic layout here if offered,
      note it).
- [ ] Partition page: **Erase disk**, ext4, swap = **file**
      (default), encryption OFF for this session (LUKS is matrix
      case 5). Summary shows ESP + root + swap file.
- [ ] Users page: your name/user/password, hostname pre-filled
      `dhb`, autologin OFF (SDDM must be proven in §5).
- [ ] Summary → Install. Progress slideshow: falcon/graphite
      branding, no Debian slides. Record install duration. [SHOT]
- [ ] Finished page → Restart now; remove the ISO when prompted
      (or it boots live again — if so, detach and reboot, note it).

## 5. First boot installed + SDDM

- [ ] GRUB: DHB-OS entry first, graphite theme, ~5s timeout.
- [ ] **SDDM login**: WhiteSur-dark theme, falcon/login wallpaper,
      Bibata cursor, your user listed, clock/date sane. [SHOT]
- [ ] Wrong password is rejected with a shake/message; correct
      password logs in.
- [ ] Desktop matches §2 (icons/theme/decoration/blur/cursor),
      wallpaper kept, **no "Install DHB-OS" icon**, dock + top bar
      as seeded. [SHOT]
- [ ] **Welcome auto-opens once** on this first login (§6).

## 6. Welcome bundles

- [ ] Welcome window: falcon, bundle cards with icons, sizes, EN
      text; nothing pre-checked except what you pick. [SHOT]
- [ ] Pick **one small bundle** (Media ~70 MB or Development
      ~90 MB; slow net — do not pick Creative/Gaming this session).
      Confirm page lists exactly its packages + total size.
- [ ] Install: password prompt appears, progress output streams,
      finishes with success (not a silent close). Installed app
      launches (e.g. VLC/Gwenview or `git --version`).
- [ ] Discover card opens Plasma Discover.
- [ ] Close Welcome, log out, log back in: **Welcome does not
      reappear**. Reopen it manually from the launcher — it still
      works on demand.

## 7. Hardware-ish (VM limits stated honestly)

- [x] **Wi-Fi: already proven** on real hardware/live session —
      do not re-prove here. Regression only: if this VM has a
      passed-through USB Wi-Fi adapter, it connects and survives
      suspend; NAT ethernet connecting is not Wi-Fi evidence.
- [ ] **Bluetooth**: tray chevron shows Bluetooth; service up:
      `systemctl is-active bluetooth`. Pairing/audio only provable
      with USB passthrough — otherwise N/A, note it.
- [ ] **Audio**: Settings → Sound test plays left/right; volume
      keys/slider work; a video in Firefox has sound. Mic only if
      passed through, else N/A.
- [ ] **Suspend/resume**: Plasma menu → Sleep; VM suspends; wake
      returns to lock screen, desktop intact, network back, clock
      correct. Repeat once. (Hibernate is a different path —
      unproven, matrix/LUKS territory, not this session.)
- [ ] **Battery**: VM normally has none — tray battery icon absent
      or sane, `upower -d` runs without errors, DHB control-center
      chevron hides the battery tile cleanly instead of erroring.
      Real battery %/charging = `docs/HARDWARE.md`, not here.
- [ ] DHB control center (tray chevron): greeting, brightness/
      volume, RAM/CPU/network stats live, Screenshot/Night/DND/
      Settings tiles work; absent-hardware tiles hidden. [SHOT]

## 8. Performance measures (installed, settled 2 min)

Record numbers, not vibes. Flag for investigation (not auto-fail):
idle RAM > 1.5 GB on the 4 GB VM, any stop job > 30s at shutdown,
boot blame dominated by one DHB unit.

```sh
free -h                      # idle RAM used / available
swapon --show                # /dev/zram0 prio 100 + swap file below it
zramctl                      # zram0 size = min(ram/2, 4G), zstd
sysctl vm.swappiness vm.page-cluster        # 100 / 0
systemd-analyze              # firmware+loader+kernel+userspace
systemd-analyze blame | head -15
systemd-analyze critical-chain | head -20
df -h /                      # installed size used on the 25 GB disk
dpkg-query -W -f='${Installed-Size}\n' | awk '{s+=$1} END {printf "dpkg installed: %.2f GiB\n", s/1048576}'
balooctl6 status             # indexing disabled
pgrep -a baloo; pgrep -a akonadi   # expect: no output
dpkg -l | grep -i akonadi    # expect: no output
grep Indexing-Enabled /etc/xdg/baloofilerc ~/.config/baloofilerc
systemctl show -p DefaultTimeoutStopUSec        # 30s
systemctl --user show -p DefaultTimeoutStopUSec # 30s
```

- [ ] Stopwatch: GRUB → SDDM, and password Enter → usable desktop.
- [ ] Shutdown/reboot once from the menu: no "A stop job is
      running" beyond ~30s; note total shutdown time.

## 9. Signed apt repo update

- [ ] `cat /etc/apt/sources.list.d/dhb.sources` — Pages URI,
      `Signed-By: /usr/share/keyrings/dhb-archive-keyring.asc`,
      enabled; keyring file exists.
- [ ] `sudo apt update` completes with **no** `NO_PUBKEY`,
      "not signed", or hash errors; the DHB repo line is hit.
      (Slow net: this is the only full update this session.)
- [ ] `apt policy dhb-defaults dhb-welcome dhb-branding dhb-control`
      — candidates come from the DHB repo, versions ≥ installed.
- [ ] If a dhb-* update is offered: `sudo apt upgrade` (or Discover
      → Updates) installs it cleanly; reboot not demanded unless a
      kernel came with it. Discover shows no broken-backend error.

## 10. Arabic RTL screens

- [ ] Installer Arabic welcome already shot in §4.
- [ ] **Welcome العربية**: reopen Welcome, switch language to
      Arabic → cards mirror RTL, Arabic names/taglines render,
      sizes/numbers sane. [SHOT]
- [ ] **Desktop Arabic**: Settings → Language → العربية (add
      Arabic keyboard layout too), log out/in → Plasma mirrors
      (top bar/dock/tray RTL), fonts are Noto Arabic, no tofu,
      clock/date Arabic. [SHOT]
- [ ] Kate: type Arabic, spellcheck underlines a wrong word
      (hunspell-ar), cursor movement in RTL text is sane.
- [ ] Keyboard layout switch (tray icon / shortcut) flips
      EN ↔ Arabic and the indicator updates.
- [ ] SDDM after Arabic desktop: login screen still usable
      (record its language/direction). Switch back to English
      before §11 if you prefer; note any setting that did not
      revert cleanly.

## 11. Leftovers + evidence pack

```sh
cat /etc/os-release | head -5     # NAME="DHB-OS", ID=dhb
hostname                          # dhb (or your installer choice)
dpkg -l | grep -E 'live-|calamares'   # expect: no output
id dhb 2>&1                       # live user gone (unless you chose it)
lsblk -f; cat /etc/fstab          # ESP + root + swap file, no live entries
efibootmgr -v | head              # DHB-OS entry first (UEFI)
journalctl -b -p err --no-pager | tail -30
systemctl is-enabled sddm NetworkManager bluetooth
```

- [ ] Second full reboot: SDDM → login → desktop, Welcome absent,
      look unchanged.
- [ ] Send back: ISO name+SHA256, VM specs (RAM/3D accel), the
      numbered screenshots, §8 numbers, §9 apt output, and the
      verdict table below filled. Any ❌ gets its screenshot +
      `journalctl -b -p err` tail (installer failure also:
      `~/.cache/calamares/session.log` from the live session).

| Section | Verdict ✅/❌/N/A | Note |
|---|---|---|
| 1 Live boot | | |
| 2 WhiteSur look | | |
| 3 Meta vs Kickoff | | |
| 4 Installer flow | | |
| 5 SDDM + first boot | | |
| 6 Welcome bundles | | |
| 7 BT/audio/suspend/battery | | |
| 8 Performance numbers | | |
| 9 Signed apt repo | | |
| 10 Arabic RTL | | |
| 11 Leftovers | | |
