# dhb-defaults — built locally, Phase A identity 2026-12-18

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
