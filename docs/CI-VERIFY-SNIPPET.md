# CI verify + smoke steps — workflow edits for Youness

Muse cannot push workflow files (GitHub 403, confirmed 2026-12-15), so
workflow edits are yours; everything they run lives in repo scripts
Muse can update. The verify step below was added by Youness
2026-12-17 and the ISO built with it; download postponed (slow net).
Note `hunspell-ar` landed after that build, so that ISO does not
contain it yet. The QEMU smoke boot section further down is the next
snippet to add.

## Done 2026-12-17: Verify ISO contents step

It makes CI prove the ISO contents before the artifact is uploaded:
boot entries, volume label, and the critical-package manifest inside
the squashfs (`scripts/verify-iso.sh`). If verification fails, the
build fails and no artifact is uploaded — nobody downloads a broken
ISO again. The build-tools step already installs `xorriso` and
`squashfs-tools`, so no dependency change was needed. The step, placed
between **Build ISO** and **ISO info and checksum**:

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

## Next: QEMU smoke boot (prepared 2026-12-17, snippet not yet added)

Content verification proves packages are in the image; it cannot prove
the live session autologins — the exact failure of the first ISO (no
live user, SDDM password screen, 1.6 GB wasted). The smoke boot closes
that: `scripts/ci-smoke-boot.sh` boots the ISO headless in QEMU
(kernel/initrd extracted from the ISO, ISO attached as CD, command
line carries `dhb.smoke=1`), and the in-ISO `dhb-smoke.service` —
inert without that flag — checks the live user exists, SDDM is
active, and a user session is present, then prints `DHB-SMOKE-OK` (or
`DHB-SMOKE-FAIL: <reasons>`) to the serial port. The script fails on
a missing/FAIL marker, timeout, or blank/missing screenshot, and
always leaves `serial.log` + `screenshot.ppm` in `smoke-artifacts/`.
KVM is used when the runner exposes `/dev/kvm` (the container is
privileged); otherwise TCG with a longer default timeout (1500s vs
600s). No OVMF needed: the kernel is booted directly, and EFI/BIOS
boot entries stay proven by `verify-iso.sh`.

Two edits to `.github/workflows/build-iso.yml`:

1. In **Install build tools**, add `qemu-system-x86` to the apt line:

```yaml
            live-build debootstrap squashfs-tools xorriso \
            isolinux syslinux-common grub-efi-amd64-bin grub-pc-bin \
            mtools dosfstools ca-certificates python3 qemu-system-x86
```

2. Insert these steps between **Verify ISO contents** and **ISO info
   and checksum**, so a failed smoke boot means no ISO artifact is
   uploaded (the screenshot + serial log still are):

```yaml
      - name: Smoke boot ISO in QEMU
        timeout-minutes: 35
        run: |
          iso=$(ls ./*.iso | head -1)
          echo "Smoke booting $iso"
          sh scripts/ci-smoke-boot.sh "$iso" smoke-artifacts

      - name: Upload smoke artifacts
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: dhb-os-smoke
          path: smoke-artifacts/
          if-no-files-found: ignore
          retention-days: 14
```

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
          dpkg --root=/tmp/root --force-script-chrootless --force-depends --install dist/*.deb
          test -x /tmp/root/usr/local/bin/dhb-welcome
          dpkg --root=/tmp/root --force-script-chrootless --force-depends --remove dhb-welcome dhb-defaults dhb-branding
      - uses: actions/upload-artifact@v4
        with:
          name: dhb-packages
          path: dist/*.deb
          retention-days: 30
```

Publishing to the apt repo (signing + static hosting) is a separate
step designed in PACKAGE-REPO.md; do not add signing keys to CI
until the offline key + keyring package exist.
