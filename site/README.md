# DHB-OS website

Two static pages (`index.html`, `download.html` — editions list; future editions marked coming soon with no links until real). Languages are not a selling point: small EN-default/Arabic-selectable note in FAQ/specs only, no build step, no JavaScript, no
trackers. Locked falcon branding (graphite `#111214`, silver `#C7C9CC`,
off-white `#F4F4F5`, deep red `#A6192E` as the single accent), no slogan.

The falcon image loads from the repo's `branding/falcon-logo.png` via
raw.githubusercontent.com, so the page works from any static host.

## Publishing (Youness's step)

GitHub Pages: repo **Settings → Pages → Build and deployment →
Source: Deploy from a branch → Branch: `main`, folder: `/site`** → Save.
The site then serves at `https://younesseddahby.github.io/DHB-OS/`
within a few minutes. A custom domain can be added later in the same
settings page.

## Honesty rules for this page

- Status stays "alpha — test in a VM first" until the installer matrix
  and real-hardware gates pass (docs/PHASES.md, docs/RELEASE.md).
- No performance numbers (idle RAM, boot time, installed size) until
  they are measured on real runs and recorded.
- No download button pointing anywhere except the GitHub repo,
  Actions, or Releases. No fake links, ever.
- Screenshots only from real gate runs, never mocks presented as real.
