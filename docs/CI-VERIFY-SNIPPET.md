# CI verify step — for Youness to add to the workflow

Muse cannot push workflow files (GitHub 403, confirmed 2026-12-15), so
this one edit is yours. It makes CI prove the ISO contents before the
artifact is uploaded: boot entries, volume label, and the
critical-package manifest inside the squashfs (`scripts/verify-iso.sh`).
If verification fails, the build fails and no artifact is uploaded —
nobody downloads a broken ISO again.

The build-tools step already installs `xorriso` and `squashfs-tools`,
so no dependency change is needed.

## Edit `.github/workflows/build-iso.yml`

Insert this step between **Build ISO** and **ISO info and checksum**:

```yaml
      - name: Verify ISO contents
        run: |
          iso=$(ls ./*.iso | head -1)
          echo "Verifying $iso"
          sh scripts/verify-iso.sh "$iso"
```

That is the whole change. Future verification rules live in
`scripts/verify-iso.sh` in the repo, which Muse can update without
touching the workflow again.

## Optional later: QEMU smoke boot

Phase 0 also lists a headless QEMU boot screenshot. That needs
`qemu-system-x86` in the build-tools step and a boot script; it is
deliberately not in this snippet. Content verification first; smoke
boot joins when Phase 1 produces the first ISO worth booting in CI.

## Later: build dhb-* packages in CI (snippet, not yet added)

When the package repo goes live (docs/PACKAGE-REPO.md), add a second
workflow `.github/workflows/build-packages.yml` — Muse cannot push
workflow files, this is Youness's edit:

```yaml
name: Build dhb packages
"on":
  workflow_dispatch:
  push:
    paths: ["packaging/**", "scripts/build-dhb-packages.sh",
            "config/includes.chroot/**", "welcome/**", "branding/**"]
permissions:
  contents: read
jobs:
  build:
    runs-on: ubuntu-latest
    container: debian:trixie
    steps:
      - uses: actions/checkout@v4
      - name: Build dhb packages
        run: sh scripts/build-dhb-packages.sh dist
      - name: Smoke install/remove in fake root
        run: |
          mkdir -p /tmp/root/var/lib/dpkg && touch /tmp/root/var/lib/dpkg/status
          dpkg --root=/tmp/root --force-depends --install dist/*.deb
          test -x /tmp/root/usr/local/bin/dhb-welcome
          dpkg --root=/tmp/root --force-depends --remove dhb-welcome dhb-defaults dhb-branding
      - uses: actions/upload-artifact@v4
        with:
          name: dhb-packages
          path: dist/*.deb
          retention-days: 30
```

Publishing to the apt repo (signing + static hosting) is a separate
step designed in PACKAGE-REPO.md; do not add signing keys to CI
until the offline key + keyring package exist.
