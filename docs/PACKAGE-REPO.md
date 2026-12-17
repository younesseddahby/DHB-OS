# DHB package repo — design (not live yet)

The anti-repack step: `dhb-welcome`, `dhb-defaults`, `dhb-branding`
(and later `dhb-archive-keyring`) as real Debian packages, updated
through apt between ISO releases. Skeletons in `packaging/`.
Built locally 2026-12-17: all three .debs build via
`scripts/build-dhb-packages.sh` (dpkg-deb, no debhelper needed),
install + remove cleanly in a fake root. Not signed, not hosted,
not in the ISO yet — VM install proof still required.

## How it will work

1. **Build in CI** (GitHub Actions, debian:trixie container):
   stage each `packaging/<pkg>/` with the files its `.install`
   references, then `dpkg-buildpackage -us -uc -b`.
   Gate: resulting .deb installs + removes cleanly in a VM snapshot
   before it ever enters the ISO package lists.
2. **Signing key**: one offline GPG key for the archive, public half
   shipped as `dhb-archive-keyring` package in the ISO
   (`/usr/share/keyrings/dhb-archive-keyring.gpg`). Private key never
   in the repo, never in CI secrets longer than the signing job.
3. **Hosting options** (pick at implementation, cheapest first):
   GitHub Pages + aptly/reprepro static repo; Cloudflare R2/Pages;
   the Oracle VM (already running, but single point of failure).
   Static repo = `dists/trixie/main/binary-amd64/Packages(.gz)` +
   signed `Release`/`InRelease` + pool of .debs.
4. **ISO integration**: `config/includes.chroot/etc/apt/sources.list.d/dhb.list`
   with `deb [signed-by=/usr/share/keyrings/dhb-archive-keyring.gpg] <url> trixie main`,
   keyring package named in dhb-core list, dhb-* packages replace the
   live-build includes file by file (never both shipping same path).
5. **Update flow**: user runs Discover/apt as usual; DHB improvements
   arrive as normal package updates. Security policy unchanged
   (Debian security automatic; DHB repo updates user-controlled
   unless a fix is security-critical — decide per release, document).

## Honest status / next proof

- [x] Build all three .debs locally, install/remove in fake root (2026-12-17)
- [ ] Build in CI (snippet in CI-VERIFY-SNIPPET.md), install/remove in VM
- [ ] Generate archive key, dhb-archive-keyring package
- [ ] Static repo hosted, signed Release verified by apt in VM
- [ ] ISO ships dhb-* from repo instead of includes
