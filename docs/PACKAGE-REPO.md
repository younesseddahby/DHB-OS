# DHB package repo — Phase D/E (implemented, hosting/key pending Youness)

The anti-repack step: `dhb-branding`, `dhb-defaults`, `dhb-welcome`,
`dhb-control`, `dhb-todo` update through apt/Discover between ISO
releases. Everything below is built and tested except the two steps
only Youness can do: the signing-key ceremony and turning on hosting.

## Phase E update (2026-12-18): repo is public

Youness flipped `younesseddahby/DHB-OS` public on 2026-12-18 (after
the old `key` file was deleted and purged from history), so the
constraint that forced the private-now hosting route is gone. Public
hosting options now, in preference order:

1. **GitHub Pages from this repo** (e.g. an `apt/` folder or a
   dedicated `gh-pages` branch): static files, token-free, free,
   served over HTTPS from the project's own public home. The flat
   repo is a handful of small files; Pages handles it easily. This
   is the recommended Phase E route — no VM dependency, no new
   accounts, and the URL is stable and public by design.
2. **GitHub Releases assets**: now downloadable without a token, but
   asset URLs change per release and apt needs a stable directory
   layout (`Packages`, `InRelease` at fixed paths), so Releases fit
   ISO publishing better than apt hosting. Not recommended for apt.
3. **Cloudflare R2 public bucket**: still viable, adds an account
   and DNS surface for no gain over Pages at this size.
4. **Oracle VM unguessable path** (the private-now choice below):
   keep only as a fallback/redirect for any installs that already
   point at it; new installs should get the public URL.

Migration checklist (Phase E):

- [ ] Youness: signing-key ceremony (steps below) — unchanged, the
      key is the trust anchor on every route.
- [ ] Publish workflow targets Pages instead of rsync-to-VM:
      build dhb-*, sign flat repo, commit/push the static files to
      the Pages branch/folder. (Workflow file is Youness's to commit;
      prepared snippet in `docs/publish-apt-workflow.yml` needs its
      publish step swapped — do that when the key exists.)
- [x] `dhb-defaults` bump (0.4.1-1, 2026-12-18): `dhb.sources`
      URI = https://younesseddahby.github.io/DHB-OS/apt/,
      `Enabled: yes`, keyring shipped. Conffile caution below still
      applies to locally modified copies.
- [ ] Weekly re-sign keeps `Valid-Until` fresh (90 days) — on Pages
      this is a scheduled workflow run that re-signs and republishes.
- [ ] VM proof unchanged: install ISO -> `apt update` -> publish a
      bumped dhb-defaults -> `apt upgrade` delivers it.
- [ ] If the VM route was ever live for real installs, keep it
      serving until those installs have updated to the public URL.

The private-now analysis below is kept as the record of why the VM
route was chosen while the repo was private.

## Hosting decision (2026-12-18, superseded above): private-now, public later

Constraint: DHB-OS is **not revealed** until Youness says so, and apt
clients must fetch without any secret embedded in the ISO.

| Route | Verdict |
|---|---|
| GitHub Releases on the private repo | **Cannot work.** Private release assets need an auth token; embedding one in the ISO leaks it to every install. Making the repo public = revealing DHB-OS. Rejected for now, perfect at reveal. |
| New public repo with only .debs | Reveals the project name/packages publicly. Rejected until reveal. |
| Cloudflare R2 public bucket | Works token-free, but a public `r2.dev`/custom-domain endpoint is discoverable and needs account setup; keep as reveal-time option. |
| **Oracle VM, static files under an unguessable path on an existing domain** | **Chosen for private-now.** Free (VM already runs), no new DNS name (nothing new in certificate-transparency logs), path is a long random string known only via the installed sources entry, static files only — no signing key, no app code on the box. Caddy serves the directory; rsync publishes. |
| Local `file://` repo | Test only (`scripts/test-apt-repo.sh`). |

Migration at reveal (Phase E): publish the same signed flat repo to
GitHub Releases or R2, ship a `dhb-defaults` update pointing
`dhb.sources` at the public URL, keep the VM path serving (or
redirecting) until old installs have updated. The signing key does
not change, so trust carries over.

Honest limits of the private-now route: anyone with the ISO/installed
system can read the unguessable URL from `dhb.sources` — that is
intended (they are the update clients), it is obscurity against
public discovery, not access control. The VM is a single point of
failure; if it dies, updates pause, nothing breaks on installed
systems (apt just cannot fetch DHB updates until it returns).

## Repo format: signed flat repo

`deb [signed-by=/usr/share/keyrings/dhb-archive-keyring.asc] <url> ./`

Five small packages, one suite, `all`+`amd64`: a flat repo
(`Packages`, `Packages.gz`, signed `Release`/`InRelease`,
`Release.gpg`, the `.deb`s in one directory) is all that is needed
and hosts anywhere static. `dists/`+`pool/` earns its complexity
with multiple suites/components; we have neither.
`scripts/apt-repo.sh <deb-dir> <out-dir>` builds and signs it,
refusing to run without `DHB_APT_KEY_ID`. Release carries
`Valid-Until` (90 days); the publish workflow re-signs weekly.

## Signing key custody

- Generated **by Youness on his machine**: `sh scripts/make-signing-key.sh`
  (dedicated ed25519 sign-only key, passphrase, 5-year expiry).
- Public key → `packaging/dhb-defaults/dhb-archive-keyring.asc`,
  shipped by dhb-defaults to `/usr/share/keyrings/`; `dhb.sources`
  pins it with `Signed-By:` (armored keyring verified working).
  Public key is safe to commit/ship.
- Private key → passphrase-protected backup in
  `~/dhb-apt-signing-key-backup/` on his machine (offline copies x2)
  + GitHub Actions secrets `DHB_APT_SIGNING_KEY`,
  `DHB_APT_SIGNING_PASSPHRASE`, `DHB_APT_KEY_ID` for CI signing.
  Never in git, chat, memory, the ISO, or on the VM host.
- Losing private key + passphrase = updates stop being trusted;
  recovery is a new keyring in a new ISO. Renew before the 5-year
  expiry; rotation = ship new public key in dhb-defaults first,
  then sign with the new key.

## What ships today

- `dhb-defaults` 0.4.0-1 ships `/etc/apt/sources.list.d/dhb.sources`
  **disabled** with a placeholder URI, so apt on the ISO never
  breaks before hosting/key are live. Same file in the ISO includes.
- `scripts/apt-repo.sh` (build+sign), `scripts/test-apt-repo.sh`
  (throwaway-key end-to-end proof), `scripts/bump-dhb-package.sh`
  (version-bump flow), `scripts/make-signing-key.sh` (ceremony).
- `docs/publish-apt-workflow.yml`: prepared publish workflow
  (build dhb-*, optional dhb-todo, sign from secrets, rsync static
  files to host, weekly re-sign). Youness copies it to
  `.github/workflows/publish-apt.yml` (workflows permission).

## Update flow (once live)

1. Change a dhb-* package; `sh scripts/bump-dhb-package.sh <pkg>
   <higher-version> "<change>"` (never reuse a version).
2. Push; publish workflow builds, signs, rsyncs the flat repo.
3. Installed systems: Discover/apt sees the new dhb-* version and
   updates like any package. Debian security updates unchanged.
   Note: `dhb.sources` is a conffile — user edits are preserved on
   dhb-defaults upgrades (migration to a public URL must account
   for locally modified copies).

## Youness's exact steps to go live

1. `sh scripts/make-signing-key.sh` on his machine; set passphrase;
   back up `~/dhb-apt-signing-key-backup/` offline twice.
2. Create the three signing secrets in GitHub repo settings
   (script prints them), plus host secrets `DHB_REPO_SSH_KEY`,
   `DHB_REPO_HOST`, `DHB_REPO_USER`, `DHB_REPO_PATH` (unguessable
   static dir on the VM) and variable `DHB_APT_REPO_URL`.
3. Commit public key + `.install` change (script wires it), set the
   real URI + `Enabled: yes` in `dhb.sources`, bump dhb-defaults.
4. Copy `docs/publish-apt-workflow.yml` to
   `.github/workflows/publish-apt.yml`; run it once manually.
5. VM proof: install ISO -> `apt update` -> publish a bumped
   dhb-defaults -> `apt upgrade` delivers it without reinstall.

## Verification (2026-12-18, sandbox)

`scripts/test-apt-repo.sh` PASS with a throwaway key: dhb-* .debs
built, signed flat repo generated, `apt update` verified the
InRelease signature against the armored keyring, `apt download
dhb-welcome` succeeded, a byte-tampered .deb was rejected (hash
mismatch), a tampered Release was rejected (signature failure),
shipped `dhb.sources` confirmed disabled. Real-key/VM/CI proof
waits on the steps above — no gate claimed.
