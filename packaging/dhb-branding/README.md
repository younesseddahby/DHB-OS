# dhb-branding — built locally, Phase A identity 2026-12-18

Source layout assumes building from the DHB-OS repo root so the
`.install` paths resolve. Build (later, in CI — see
`docs/PACKAGE-REPO.md`):

    dpkg-buildpackage -us -uc -b   # from a staging dir, see PACKAGE-REPO.md

Status 2026-12-17: .deb builds via scripts/build-dhb-packages.sh
(dpkg-deb, no debhelper), installs + removes cleanly in a fake root.
The ISO still ships these files via live-build includes; switching
to packages happens only after VM install proof + signed repo.

Phase A (2026-12-18): also ships /usr/lib/os-release (canonical
source: packaging/dhb-branding/os-release; the ISO includes copy
/etc/dhb-os-release must stay byte-identical, check.sh asserts it),
the graphite GRUB theme, and postinst/postrm falcon-icon symlinks.
