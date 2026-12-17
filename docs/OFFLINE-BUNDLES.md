# Offline bundles — design only (2026-12-17)

For slow connections: bundle packages available without downloading
at install time. Design, not implemented.

## Options

A. **Second partition / extra folder on the install USB**: live-build
   ISO is hybrid; a writable data partition can hold a .deb cache
   (`apt-get download` closure per bundle) + Flatpak bundle files.
   Welcome detects `/run/live/medium/dhb-bundles/` (or a mounted USB
   labelled DHB-BUNDLES) and installs from cache with
   `apt-get install --no-download` after signature checks.
B. **Bigger ISO variant** ("DHB-OS Full"): bundles' .debs inside the
   squashfs apt cache. Simple, but ISO grows by the sum below and
   every user downloads everything — against the light promise.
   Only as a separate optional image, never the default.
C. **USB bundle pack download**: one zip per bundle, fetched once
   anywhere (school, café), carried home. Same cache format as A.

Recommendation: A + C (same format), B only if users ask.

## Sizes (download estimates from welcome/bundles.json v2)

office ~190 MB, dev ~90, media ~70, creative ~250, gaming ~30
(+Steam's own runtime download, cannot fully offline), communication
~70 (+Telegram Flatpak), printing ~55. All bundles ≈ 755 MB + deps
already in core. A 2 GB USB partition holds everything.

## Security

- .debs verified against Debian archive signatures exactly as apt
  does online: cache is only a transport, `apt-get install` with the
  normal keyrings and `Acquire::AllowInsecureRepositories=false`.
  Never `--allow-unauthenticated`.
- Flatpak bundles: `flatpak install` from .flatpak files still checks
  the remote's GPG signature embedded at export time; document the
  Flathub key fingerprint in Welcome when offline-installing.
- Cache manifest (bundle, package, version, SHA256) generated in CI
  at ISO build time so a tampered USB is detected before install.
- Stale cache risk: versions pinned to the ISO's Debian snapshot;
  Welcome warns if cache is older than the installed system and
  offers online update instead.

## Next proof

- [ ] CI job exports bundle caches + manifest for one bundle (printing)
- [ ] VM test: no network, Welcome installs printing from cache
- [ ] Tampered .deb in cache is rejected by apt signature check
