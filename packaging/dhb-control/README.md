# dhb-control — Phase C control center plasmoid (2026-12-18)

Custom Plasma 6 plasmoid (`me.eddahby.dhb.control`) for the top
bar, per mock2-control: chevron at the tray end opens greeting +
battery, brightness/volume sliders, media card, RAM/CPU/network
stats, Network/Bluetooth tiles, and Screenshot / Night / DND /
Settings quick buttons. Graphite/silver/deep-red identity, EN/AR
with RTL mirroring, no slogan.

## Why its own package (not dhb-defaults)

dhb-defaults is configuration; this is code with its own version,
bugs and update cadence. Separate package means: plasmoid fixes
ship without touching defaults, removing the plasmoid never
removes the desktop defaults, and the dependency direction stays
honest — the panel seed in dhb-defaults references this applet,
so dhb-defaults should `Depends: dhb-control` once the signed
package channel exists (Phase D). Until then the ISO ships the
runtime files via `config/includes.chroot/usr/share/plasma/
plasmoids/me.eddahby.dhb.control/`, exactly like the other dhb-*
files, and this package is the update-channel form of the same
files. The `.install` file lists the includes.chroot copies, so
there is one source of truth, never two diverging trees.

## Backends — zero new packages

State: `contents/code/probe.sh` (run via the plasma5support
executable engine, only while the popup is open, 2 s interval)
prints `key=value` lines from tools the core install already
ships: `busctl` (systemd) to UPower (battery), PowerDevil
(brightness), MPRIS players (media) and KWin (Night Color
reconfigure; state in kwinrc), `wpctl` (wireplumber) for volume,
`nmcli` (network-manager), `bluetoothctl` (bluez), `/proc` for
RAM/CPU/network counters. Actions reuse the same tools.
Do Not Disturb writes through `org.kde.notificationmanager`
Settings — the same object the notifications applet toggles.
Screenshot is Spectacle region capture. The two QML modules
(plasma5support, notificationmanager) are plasma-desktop /
plasma-workspace dependencies in trixie and are declared in
`Depends` for correctness; verify against the ISO manifest that
they are already present (expected: no core-list change).

## Graceful degradation

Absent hardware reports absent values and the UI adapts: no
battery line, brightness slider hidden (typical VM), Bluetooth
tile hidden, Ethernet-only network tile opens network settings
instead of toggling Wi-Fi, media card shows "Nothing playing"
with dimmed controls. The probe always exits 0, prints nothing
to stderr, and every D-Bus/CLI call is timeout-guarded, so a
missing daemon cannot spam the journal or hang the popup.

## Deltas from the mock

- "Light" quick button is Settings: a light/dark toggle would
  rewrite kdeglobals and destroy the graphite identity layering.
- "Edit Controls" footer dropped (no config UI to edit); the
  Settings button covers the intent.
- Night turning on pins `Mode=Constant` in kwinrc so it warms
  immediately; turning off clears only `Active`, preserving any
  schedule the user set in System Settings.
- Strings are an in-QML EN/AR table, not a compiled gettext
  catalog — nothing to go stale, Arabic mirrors RTL. Western
  digits in both languages.

## Build

Same pattern as the other dhb-* packages: source layout assumes
building from the repo root so `.install` paths resolve, via
`scripts/build-dhb-packages.sh` (dpkg-deb, no debhelper).
INTEGRATION TODO for whoever wires this in: add `dhb-control`
to that script's package loop (`for pkg in dhb-welcome
dhb-defaults dhb-branding dhb-control`), and check
`scripts/check.sh` package/policy assertions accept the new
package and the appletsrc applet id. Not done here on purpose —
shared scripts are integrated centrally.
