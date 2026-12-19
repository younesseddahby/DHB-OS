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
