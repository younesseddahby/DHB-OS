# dhb-defaults — built locally, Phase B desktop layout 2026-12-18

Source layout assumes building from the DHB-OS repo root so the
`.install` paths resolve. Build (later, in CI — see
`docs/PACKAGE-REPO.md`):

    dpkg-buildpackage -us -uc -b   # from a staging dir, see PACKAGE-REPO.md

Status 2026-12-17: .deb builds via scripts/build-dhb-packages.sh
(dpkg-deb, no debhelper), installs + removes cleanly in a fake root.
The ISO still ships these files via live-build includes; switching
to packages happens only after VM install proof + signed repo.

Phase A (2026-12-18): also ships GRUB distributor/theme selection
(/etc/default/grub.d/10-dhb.cfg + update-grub postinst) and the
desert-night wallpaper seed (skel + /etc/xdg) with the
dhb-apply-wallpaper first-login guarantee. os-release moved to
dhb-branding.

Phase B (2026-12-18, mockups v2 approved): desktop layout defaults
— appletsrc seed (skel + /etc/xdg, byte-identical) with slim top
bar (falcon Kickoff, centered clock, tray: network speed,
notifications, clipboard, volume, brightness, keyboard layout,
WiFi, battery) and floating centered dock (falcon, Dolphin,
Firefox ESR, Settings, Konsole, Discover), matching plasmashellrc
panel geometry, graphite color overrides in kdeglobals, US/AR
keyboard layouts in kxkbrc. All defaults, not locks. On-screen
proof is still the Phase gate (VM screenshot); the wallpaper
guarantee is unchanged.

Phase D/E (2026-12-18): ships /etc/apt/sources.list.d/dhb.sources
ENABLED at the live signed repo
https://younesseddahby.github.io/DHB-OS/apt/ (docs/PACKAGE-REPO.md),
with the public keyring
/usr/share/keyrings/dhb-archive-keyring.asc from Youness's key
ceremony. dhb-defaults 0.4.1-1.
