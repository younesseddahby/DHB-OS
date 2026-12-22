# DHB-OS Hyprland edition — plan (later, not now)

Decided 2026-12-19: KDE stays the main edition. Hyprland becomes a
second edition for power users **after** the KDE edition is solid.
This file is the plan so we don't re-decide it later.

## Gate — start only when all true

1. v0.1.x VM checklist fully passed (install incl. LUKS, desktop,
   decoration, Meta/dashboard, clipboard, Bluetooth/audio/suspend).
2. One KDE release tagged from a VM-proven ISO.
3. Site download page editions grid ready to show a second edition.

## Hard fact first

Debian trixie does **not** package Hyprland (checked the trixie
amd64 index 2026-12-19). So the edition means we build and ship it
ourselves. No third-party repos on user machines.

## Packaging route

- Build Hyprland + its wlroots fork in CI, pinned version, as
  `dhb-hyprland` .deb published through our signed APT repo (same
  pipeline as dhb-defaults/branding). Version bumps are deliberate,
  never auto-tracking upstream HEAD.
- Companion stack, prefer Debian packages where they exist in
  trixie, build only what's missing:
  - Bar: waybar
  - Launcher: wofi (or rofi-wayland)
  - Terminal: kitty or foot
  - Notifications: mako
  - Wallpaper: hyprpaper (DHB default wallpaper)
  - Lock: hyprlock + hypridle
  - Screenshots: grim + slurp
  - Clipboard: wl-clipboard (+ cliphist)
  - Portal: xdg-desktop-portal-hyprland
  - Polkit agent: hyprpolkitagent or mate-polkit
  - File manager: Dolphin stays (same as KDE edition)
- All config shipped as `dhb-hyprland-defaults` package:
  `/etc/xdg/hypr/hyprland.conf` + skel copy, defaults not locks.

## DHB identity, same as KDE edition

- Graphite `#111214`, silver, deep-red `#A6192E` accent for active
  window border; inactive border dark grey. No AI colours, no
  slogan, no Tifinagh.
- Falcon in waybar left (click = launcher), default wavy-lines
  wallpaper, fastfetch falcon, To Do preinstalled.
- English default, Arabic selectable, keyboard us+ara.
- Firefox ESR only. Same bundles in Welcome.

## Usability rules (the edition still has to feel finished)

- Sane keybinds out of the box: Super+Enter terminal, Super+D
  launcher, Super+Q close, Super+1..9 workspaces, Super+arrows
  focus, Super+Shift+arrows move, Print screenshot.
- First-login cheat sheet window (keybinds on one screen), also
  linked from Welcome. Nobody should need a wiki to close a window.
- Mouse works everywhere it can: waybar buttons, workspace click,
  window drag/resize with Super+mouse.
- Fractional scaling + multi-monitor defaults tested in VM.

## ISO variant

- Same live-build tree, edition switch: `DHB_EDITION=hyprland`
  swaps the desktop package list + skel, reuses installer, branding,
  APT sources, Welcome. One build script, two ISOs.
- Release naming: `dhb-os-hyprland-<version>-amd64.iso`, own
  SHA256SUMS entry, site edition card points at it (manual repoint
  per release, same rule as KDE).

## Risks we accept knowingly

- Hyprland moves fast; pinned version will age. Budget a bump +
  VM test per DHB release, or the edition rots.
- NVIDIA: Hyprland on proprietary drivers needs extra env config;
  document it, don't promise it.
- Support load: tiling questions are different questions. FAQ gets
  a Hyprland section before the edition ships, not after.

## Explicitly not doing

- Not replacing KDE. Not shipping both sessions in one ISO (size +
  confusion). Not tracking Hyprland HEAD. Not a third-party repo.

## Pinned stack — build inputs (concrete)

Hyprland's own libraries move with it, so the pin is a set, not a
single version. All of these are built in CI at one pinned,
mutually-compatible release set and shipped as `dhb-hyprland`
(+ `-defaults`) through the signed APT repo; bumping one means
re-testing the set:

- hyprland, aquamarine, hyprutils, hyprlang, hyprcursor,
  hyprgraphics, hyprwayland-scanner (build-time)
- xdg-desktop-portal-hyprland, hyprpaper, hyprlock, hypridle,
  hyprpolkitagent — same upstream family, same pin discipline
- Check each companion (waybar, wofi/rofi-wayland, kitty/foot,
  mako, grim, slurp, wl-clipboard, cliphist) against the trixie
  index at gate time: Debian package if it exists, self-built
  pin only if it does not. Never a third-party repo.
- Session entry `/usr/share/wayland-sessions/hyprland.desktop`;
  SDDM stays the login manager (same as KDE edition) so the
  falcon login and user switching behave identically.
- Config set in `dhb-hyprland-defaults`: `/etc/xdg/hypr/`
  (hyprland.conf, hyprpaper.conf, hyprlock.conf, hypridle.conf),
  waybar config+style, mako config, wofi style — defaults in
  /etc/xdg + skel copy, user edits win, nothing locked.

## Cheat sheet (concrete — first login + Welcome link)

One screen, EN/AR, shown once at first login (marker file, never
nags again), reopenable from Welcome and waybar falcon menu:

| Keys | Action |
|---|---|
| Super+Enter | Terminal |
| Super+D | Launcher |
| Super+Q | Close window |
| Super+F | Fullscreen |
| Super+V | Toggle floating |
| Super+1..9 | Switch workspace |
| Super+Shift+1..9 | Move window to workspace |
| Super+arrows | Focus window |
| Super+Shift+arrows | Move window |
| Super+mouse drag / right-drag | Move / resize window |
| Print | Screenshot (grim+slurp, saved + clipboard) |
| Super+L | Lock (hyprlock) |
| Super+Shift+E | Log out (confirm first) |

Recovery line on the same sheet: if the session ever wedges,
Ctrl+Alt+F3 gives a TTY login; `systemctl --user` / SDDM restart
from there. Nobody should need a wiki to get back in.

## VM test matrix before any ISO is called real

- Login via SDDM, first-login cheat sheet once, waybar falcon
  opens launcher, To Do + Firefox ESR + Dolphin open.
- Fractional scaling (125%) + second monitor hotplug in VM.
- Suspend/resume, lock/unlock, screenshot to clipboard,
  clipboard history, Arabic keyboard us+ara switching.
- A deliberately broken user hyprland.conf must not brick login:
  defaults fallback or a plain error + TTY path, tested.
