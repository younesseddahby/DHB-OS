# Offline bundles — cache tool shipped, Welcome integration pending

For slow connections: bundle packages available without downloading
at install time.

Status 2026-12-22: first implementation step done.
`dhb-bundle-cache` (scripts/dhb-bundle-cache, shipped in
dhb-welcome to /usr/local/bin) fetches a bundle's .debs
download-only into a cache folder with a SHA256 manifest, verifies
it, and installs from it with `apt-get install --no-download`.
Welcome itself does not yet detect a cache USB — that stays gated
on the VM proof below. Nothing is forced or automatic.

## Using dhb-bundle-cache

    dhb-bundle-cache list
    # somewhere with a good connection, on a plain DHB-OS system:
    dhb-bundle-cache fetch --dest /media/usb/dhb-bundles printing office
    # at home, no network:
    dhb-bundle-cache verify  --dest /media/usb/dhb-bundles
    dhb-bundle-cache install --dest /media/usb/dhb-bundles printing

Default cache dir: `$DHB_BUNDLE_CACHE` or `~/.cache/dhb-bundles`.
Layout: `debs/*.deb`, `manifest.sha256`, `packages.txt`,
`bundles.txt` (fetch date + the bundle ids fetched). Bundle
definitions come from bundles.json (same file Welcome reads);
package names are validated before apt sees them. A fetch that
downloads nothing (bundle already installed on the fetch
machine) now fails with that explanation instead of writing an
empty/broken cache.

Honest limits:

- apt skips packages already installed on the fetch machine, so
  fetch on a plain DHB-OS install to get exactly the delta a
  fresh target needs. Fetching on a machine that already has the
  bundle produces an incomplete cache for a fresh target.
- Install verifies .debs against the target's signed apt lists;
  if those lists are from a different Debian snapshot than the
  cache, apt refuses. That refusal is the protection working —
  refresh lists online once, or re-fetch the cache.
- Flatpak parts (Telegram in Communication) are NOT cached by
  this tool; it warns and caches the apt part only.
- Gaming needs i386 enabled on both machines; the tool refuses
  with the exact command instead of changing the machine itself.
- USBGuard installed from cache is left disabled, same rule as
  Welcome: generate a policy first, enable it yourself. Both
  Welcome and the cache tool verify with `systemctl is-enabled`
  after disabling and warn loudly if the unit is still enabled,
  instead of merely claiming it was left disabled.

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

## Sizes (download estimates from welcome/bundles.json v5)

Recomputed 2026-12-18 from trixie indexes, recommends-off closure
minus core+live (the Welcome install command is recommends-off):
office ~110 MB, dev ~80, media ~30, creative ~190, gaming ~90
(+Steam's own runtime download, cannot fully offline), communication
~75 (+Telegram Flatpak), printing ~40, accessibility ~55,
usbguard ~5. All bundles ≈ 675 MB (sum of the current
bundles.json estimates, recomputed 2026-12-22; the earlier
620 MB predated the accessibility and usbguard bundles).
A 2 GB USB partition holds everything.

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

- [x] dhb-bundle-cache fetch/verify/install + manifest (2026-12-22,
      script-level tests: list, verify PASS, tampered cache
      refused before apt runs, unknown bundle refused)
- [ ] Real fetch of one bundle (printing) on DHB-OS + offline
      install on a second machine/VM with no network
- [ ] CI job exports bundle caches + manifest for one bundle (printing)
- [ ] VM test: no network, Welcome installs printing from cache
      (only then does Welcome learn to detect a cache USB)
- [ ] Tampered .deb in cache is rejected by apt signature check
      (manifest refusal is proven; apt's own check is the VM test)
