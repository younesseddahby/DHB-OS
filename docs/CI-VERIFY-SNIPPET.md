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
