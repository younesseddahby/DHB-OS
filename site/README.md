# DHB-OS website

Two static pages (`index.html`, `download.html` — editions list; future editions marked coming soon with no links until real). Languages are not a selling point: small EN-default/Arabic-selectable note in FAQ/specs only, no build step, no JavaScript, no
trackers. Locked falcon branding (graphite `#111214`, silver `#C7C9CC`,
off-white `#F4F4F5`, deep red `#A6192E` as the single accent), no slogan.

The falcon image loads from the repo's `branding/falcon-logo.png` via
raw.githubusercontent.com, so the page works from any static host.

## Publishing

Published by GitHub Actions: `.github/workflows/publish-apt.yml`
("Publish site + DHB APT repo") deploys `site/` plus the signed
APT repo (`/apt/`) in one GitHub Pages deployment. Pages source
is **GitHub Actions** (repo Settings → Pages → Build and
deployment → Source: GitHub Actions) — do not switch it to
branch deployment, that would break the APT repo. Pushes touching
`site/**` auto-trigger a publish. Site:
`https://younesseddahby.github.io/DHB-OS/`. A custom domain can
be added later in the same settings page (mind the dhb.sources
apt URL on installed systems).

## Honesty rules for this page

- Status stays "alpha — test in a VM first" until the installer matrix
  and real-hardware gates pass (docs/PHASES.md, docs/RELEASE.md).
- No performance numbers (idle RAM, boot time, installed size) until
  they are measured on real runs and recorded.
- No download button pointing anywhere except the GitHub repo,
  Actions, or Releases. No fake links, ever.
- Screenshots only from real gate runs, never mocks presented as real.
