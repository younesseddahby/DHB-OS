# Release engineering — Phase 6 (updated 2026-12-18)

Status: repo is public (Youness flipped it 2026-12-18 after the
old `key` file was deleted and purged from history). Website +
signed APT repo live on GitHub Pages. Releases published:
`v0.1.0-alpha` (2026-12-18) and `v0.1.1-alpha` (2026-12-18,
current site download).

## Direct-download release — exact steps (Youness)

Workflow `.github/workflows/release-iso.yml` is committed and
proven (v0.1.0-alpha, v0.1.1-alpha). For each new release:

1. Pull latest main so the tag points at the intended commit.
2. Tag and push:

   ```bash
   git pull
   git tag v0.1.1-alpha
   git push origin v0.1.1-alpha
   ```

   (Equivalent: `gh release create v0.1.0-alpha` creates the tag,
   but let the workflow create the Release so assets attach.)
3. The workflow builds the ISO (dhb-todo included), runs
   verify-iso + QEMU smoke boot, then publishes a GitHub Release
   (marked pre-release for alpha/beta/rc tags) with:
   `dhb-os-<tag>-amd64.iso` + `SHA256SUMS` and honest
   alpha notes (VM-first, checksum command, unproven list).
4. Direct download URL (no login, click starts download):

   https://github.com/younesseddahby/DHB-OS/releases/download/v0.1.1-alpha/dhb-os-v0.1.1-alpha-amd64.iso

   Only after the Release exists and its ISO asset is verified:
   manually repoint the site Download button (site/download.html)
   at the new URL. Repointing is manual per release, never
   automatic — the button must never point at a broken or
   half-published release (never before — no dead links).
5. Never replace a published ISO in place — new version, new
   tag, new file.

## Versioning

- `0.1` — first ISO that boots, logs in, installs (Phase 1 gate).
- `0.x` — identity, Welcome, installer matrix, hardware reports.
- `1.0` — only when: installer matrix passed or limitations
  documented, at least two real machines daily-driven a week,
  website + signed checksums live, trademark checks done.
- Point releases follow Debian point releases (trixie 13.x): rebuild
  ISO, bump patch version, note Debian base in release notes.

## Release process

Automated by `.github/workflows/release-iso.yml` (steps above).
Still manual/future: detached GPG signature `SHA256SUMS.asc`
(key fingerprint on website + repo README) — add before 1.0.

## Update policy

- Security updates: automatic (unattended-upgrades, security only).
- Feature/package updates: user-controlled via Discover.
- New ISO ≠ required reinstall: installed systems update in place;
  ISO is for new installs and recovery.
- Debian major release (trixie → next): documented upgrade path
  tested in VM before recommending.

## Release notes template

```markdown
# DHB-OS X.Y.Z
Base: Debian 13.x (trixie), KDE Plasma, kernel …
## New / Changed / Fixed
- …
## Known limitations
- …
## Verify your download
sha256sum -c SHA256SUMS   # then check the signature, see website
```

## Known-limitations template

```markdown
- Hardware: <device> — <symptom> — <workaround or "none yet">
- Installer: <case> — <status>
- Apps: <missing thing> — install via Welcome/Discover
```

## Name / trademark sanity checks (before going public)

- [ ] Search "DHB OS" / "DHBOS" existing products, distros, companies
- [ ] Trademark registers: EUIPO, USPTO, Morocco OMPIC (quick search)
- [ ] Domain availability (dhb-os.* / dhbos.*) and social handles
- [ ] Debian trademark policy: name must not imply official Debian
      endorsement; "based on Debian" wording per their guidelines
- [ ] KDE trademark: Plasma naming per KDE guidelines
- [ ] Falcon artwork: generated image — confirm usage rights and
      consider a hand-redrawn vector before 1.0 so the mark is owned
- [x] Repo history: old `key` file deleted + purged from history
      2026-12-18 before going public; revoking that old GitHub
      key/token remains Youness's pending step
