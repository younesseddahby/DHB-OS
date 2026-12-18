# dhb-welcome — Phase C GUI 2026-12-18

Source layout assumes building from the DHB-OS repo root so the
`.install` paths resolve. Build (later, in CI — see
`docs/PACKAGE-REPO.md`):

    dpkg-buildpackage -us -uc -b   # from a staging dir, see PACKAGE-REPO.md

Status 2026-12-17: .deb builds via scripts/build-dhb-packages.sh
(dpkg-deb, no debhelper), installs + removes cleanly in a fake root.
The ISO still ships these files via live-build includes; switching
to packages happens only after VM install proof + signed repo.

Phase A (2026-12-18): falcon icon on the Welcome desktop files.

Phase C (2026-12-18): PyQt6 graphite card GUI replaces the kdialog
checklist (EN/AR + RTL, bundles.json v3 single source of truth,
install progress + log + retry). While the ISO ships via includes,
python3-pyqt6 must be in the core package list; the .deb declares
it in Depends. Canonical sources: welcome/dhb_welcome.py,
welcome/bundles.json, welcome/icons/ — mirrored byte-identical
into config/includes.chroot/usr/share/dhb-welcome/.
