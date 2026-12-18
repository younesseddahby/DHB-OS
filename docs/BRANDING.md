# DHB-OS branding — locked 2026-12-17

## The mark

A falcon head in profile, minimized filled form: silver feathers on
graphite, one deep-red eye. The falcon is the meaning — light, fast,
sharp-eyed, carrying nothing extra. That is the whole identity; there is
**no slogan** and none should be added.

Rejected on the way here (do not revive): geometric sketch falcon,
circular emblem, detailed feather version, blade/aggressive version,
single-line and continuous-line versions, and every pre-falcon direction
(teal essentials, SoloDev lime, orbit/universe, precision instrument,
door/keystone/cedar/sunrise, Nano Banana sheet, D/DHB monograms).

## Colors

| Role | Color |
|---|---|
| Graphite (background) | `#111214` |
| Silver (mark, text on dark) | `#C7C9CC` |
| Off-white | `#F4F4F5` |
| Deep red (eye, single accent) | `#A6192E` |

Serious and premium. No "AI colors": no neon, no gradient palettes.
No Tifinagh or Amazigh symbolism in DHB-OS branding, ever.

## Assets (`branding/`)

- `falcon-logo.png` — the locked mark as approved (silver on graphite).
- `falcon-mark-transparent.png` — mark extracted on transparency, for
  compositing on wallpapers, login and installer surfaces.
- `identity-sheet.png` — mark + `D H B   O S` wordmark on graphite.
- `wallpapers/` — wallpaper set (graphite, atlas, desert, green layers,
  light, night variants).
- `mock-desktop-v2.png`, `mock-login-v2.png` — estimation renders of the
  desktop and SDDM login with this identity. Estimations, not screenshots;
  Phase 2 turns them into real KDE/SDDM/Plymouth/Calamares defaults.

Note: PNG assets live in the local tree. The GitHub snapshot-push route
only carries UTF-8 text, so the PNGs are not in the remote repo yet;
they need a normal git push or manual upload before Phase 2 ships them
in the ISO. SHA-256 of each asset is recorded in `branding/README.md`
so the locked files can be verified wherever they travel.

## Rules

- Wordmark is `DHB OS`, letterspaced, bold. No slogan under it.
- The red appears once per surface (the eye, or one thin rule). It is an
  accent, not a theme color.
- Detailed mark for large surfaces (boot, login, installer, about);
  at panel/icon sizes use a simplified rendering of the same falcon,
  never a different symbol.
- Identity changes start from Youness's pick, not new guesses.

## Phase 2 prep applied 2026-12-17 (text/config only, gate not passed)

- KDE defaults-not-locks in `config/includes.chroot/etc/xdg/`:
  `kdeglobals` (Breeze Dark look-and-feel, Noto Sans, double-click),
  `kcminputrc` (Breeze cursor), `kscreenlockerrc` (login wallpaper).
  `/etc/xdg` is KDE's defaults layer; user settings always win.
- First-login wallpaper seed in skel appletsrc: desert-night at
  `/usr/share/wallpapers/dhb/default.jpg`; full set (21 JPGs, 3.3 MB
  total, resized/compressed from the PNG masters) in the same folder.
  Panel layout deliberately stays stock until gate screenshots.
- SDDM: stock Breeze theme + `theme.conf.user` override pointing at
  `/usr/share/wallpapers/dhb/login.jpg` (identity sheet). No custom
  QML theme yet — untested QML on the login screen is a lockout risk.
- Calamares: branding.desc on locked colors, falcon `logo.png`,
  3-slide show.qml, no slogan. Old teal placeholder removed.
- os-release: hook copies `dhb-os-release` to `/usr/lib/os-release`
  (ID=dhb, ID_LIKE=debian); hostname `dhb-os` already set.
  Superseded by Phase A (2026-12-18, docs/PHASES.md): canonical
  os-release in dhb-branding with LOGO=dhb-falcon and placeholder
  URLs, live hostname `dhb-live`, installed default `dhb`, boot
  menu/install icon/wallpaper/GRUB identity fixed in config.
- Plymouth falcon theme NOT done: needs binary assets in repo first.
- All wallpaper/logo binaries are local-only (see branding/README.md
  checksums); a CI ISO built from the remote repo will have the
  configs but missing image files until a binary-capable push.
