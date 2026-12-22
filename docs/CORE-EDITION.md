# DHB-OS Core edition — scope (coming soon, not built)

Status 2026-12-22: **scope only.** No Core ISO exists, nothing is
downloadable, and the site download page says exactly that. This
file fixes what Core would be so the decision is made once, in the
open, instead of improvised at build time.

## Why

The main edition is already light (v0.1.10-alpha ISO: 1.83 GB), but
it still carries things a minimal install does not need on day one.
Core is for slow connections and small disks: the same DHB-OS,
with the first-five-minutes set cut to the bone and everything
else one Welcome bundle / Discover install away.

## Same as main (identity is not the variable)

- Debian trixie, minimal KDE Plasma (Wayland), SDDM, Calamares
  installer incl. LUKS offer, signed DHB APT repo.
- Falcon/graphite/deep-red identity, default wallpaper, floating
  top bar + dock, fastfetch falcon. No slogan, no AI colours.
- Firefox ESR only. English default, Arabic selectable (us+ara).
- Welcome at first login with the same opt-in bundles, nothing
  pre-checked. UFW on, AppArmor, zram, unattended security updates.
- Firmware + microcode stay. Cutting firmware is the easiest way
  to shrink an ISO and the fastest way to break Wi-Fi on real
  hardware — Core does not trade "hardware just works" for size.

## Stripped vs main (proposed scope)

| Main edition | Core |
|---|---|
| To Do preinstalled in the dock (`dhb-todo` + its WebKitGTK/GTK runtime libraries) | **No To Do preinstalled** — installable later; this also drops the whole WebKitGTK stack from the image, the single biggest saving |
| Discover + PackageKit + Flatpak backends | **No Discover** — Welcome bundles + apt cover installs; Flatpak itself stays only if Welcome's Telegram path needs it, otherwise out too |
| Kate, Spectacle, Plasma System Monitor, Ark | Kept minimal: Dolphin + Konsole only; editor/screenshot/monitor/archive via bundles or apt |
| Thumbnailers + GStreamer codec set | Out — Dolphin shows generic icons until Media bundle |
| Extra wallpapers, oxygen sounds | Default wallpaper + falcon assets only; no sound theme |
| `plasma-widgets-addons`, `kmenuedit`, `kinfocenter` extras | Out unless a shipped default actually needs them |

Kept even in Core: Dolphin, Konsole, Firefox ESR, NetworkManager,
PipeWire, Bluetooth, power profiles, accessibility basics
(KWin zoom, High Contrast scheme), hunspell en+ar.

## Target size (honest)

- Aim: **≤ 1.5 GB ISO**, and in any case measurably smaller than
  the main edition built the same day. This is a target, not a
  claim — Plasma + Firefox ESR + firmware put a floor under it,
  and the real number only exists after a built ISO is measured.
- If Core cannot beat main by a margin worth a second download,
  it does not ship. A second edition that saves 100 MB is support
  load without a reason.

## Open decisions (Youness)

1. To Do out of Core — proposed yes above; it is his app and its
   dock place in main is deliberate, so Core dropping it needs
   his explicit OK.
2. Discover out of Core — proposed yes; Welcome + apt only.
3. Gate: Core builds only after the main KDE edition passes its
   VM checklist and a tagged release exists (same gate family as
   `docs/HYPRLAND-EDITION.md`). No Core ISO before that.

## Build shape

Mechanism in place 2026-12-22, build still gated: `build.sh`
reads `DHB_EDITION` (`main` default, the only buildable value).
`DHB_EDITION=core` is recognised and **refuses with the gate
message** — it never falls through to a main build under a Core
name, and unknown editions fail fast too (`clean` stays
edition-agnostic). Verified: core and bogus values exit 1 before
any fetch/build step; main path unchanged.

When the gate passes, the `core` branch in `build.sh` is where
the variant lands:

- Same live-build tree; the branch swaps the package list
  (`dhb-core.list.chroot` → a Core list) and skips the
  `dhb-todo` package step; installer, branding, APT sources and
  Welcome are reused unchanged.
- Trap to respect: a Core list must **never** be staged inside
  `config/package-lists/` — live-build folds every
  `*.list.chroot` there into every build, so a parked Core list
  would silently bloat the main edition. Stage it elsewhere
  (e.g. `config/editions/core/`) and copy/swap it in only from
  the `core` branch, restoring the tree afterwards.
- Dock seed without the To Do pin (a pin to a missing app is the
  2026-12-20 "?" icon bug all over again — the seed must match
  the edition).
- Naming: `dhb-os-core-<version>-amd64.iso`, own SHA256SUMS
  entry, site edition card repointed manually per release.
- `scripts/check.sh` gains Core assertions (no dhb-todo, no
  Discover, dock seed matches) before the first Core build.

## Explicitly not doing

- Not a different desktop, not a different identity, not
  "DHB-OS but worse": anything stripped must be one bundle or
  one apt command away.
- No size claim on the site until a real ISO is measured.
- Not before the main edition's VM gate + tagged release.
