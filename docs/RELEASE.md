# Release engineering — Phase 6 prep (2026-12-17)

Status: preparation only. Nothing here is published; DHB-OS stays
private until Youness decides to reveal it.

## Versioning

- `0.1` — first ISO that boots, logs in, installs (Phase 1 gate).
- `0.x` — identity, Welcome, installer matrix, hardware reports.
- `1.0` — only when: installer matrix passed or limitations
  documented, at least two real machines daily-driven a week,
  website + signed checksums live, trademark checks done.
- Point releases follow Debian point releases (trixie 13.x): rebuild
  ISO, bump patch version, note Debian base in release notes.

## Release process (when public)

1. Tag `vX.Y.Z` on the exact commit CI built.
2. CI builds ISO, runs `scripts/verify-iso.sh`, publishes artifact.
3. GitHub Release with: ISO, `SHA256SUMS`, detached GPG signature
   `SHA256SUMS.asc` (key fingerprint on website + repo README).
4. Release notes from template below; known limitations honest.
5. Never replace a published ISO in place — new version, new file.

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
- [ ] Repo history: remove the old `key` file from history if it is
      a real secret, before the repo ever goes public
