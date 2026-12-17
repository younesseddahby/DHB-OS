# dhb-branding — skeleton, not built yet

Source layout assumes building from the DHB-OS repo root so the
`.install` paths resolve. Build (later, in CI — see
`docs/PACKAGE-REPO.md`):

    dpkg-buildpackage -us -uc -b   # from a staging dir, see PACKAGE-REPO.md

Status 2026-12-17: control/rules/changelog/install skeleton only.
No .deb has been built, installed, or tested. The ISO still ships
these files via live-build includes; switching to packages happens
only after the .debs install cleanly in a VM.
