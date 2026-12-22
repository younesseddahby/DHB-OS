# Repo metadata — apply in GitHub settings (prepared 2026-12-22)

GitHub repo description, website and topics can only be set from the
repo page (gear icon next to "About") or with an authenticated token.
No token was available to automation when this was prepared (`gh` not
logged in), so Youness applies these by hand — one minute:

Repo → About → ⚙️ → paste Description and Website, add Topics, Save.

## Description (pick one)

Recommended (under GitHub's 350-char limit, alpha-honest):

> A light, tight Linux desktop: Debian 13 + minimal KDE Plasma,
> essentials only, everything else opt-in at first boot. No ads, no
> telemetry, no Snap. EN default, AR first-class. Alpha — test in a VM.

Shorter alternative:

> Debian 13 + minimal KDE Plasma, essentials only. No ads, no
> telemetry, no Snap. Alpha, built in the open.

## Website

https://dhb.eddahby.dev

## Topics

```
linux
linux-distribution
debian
kde-plasma
operating-system
live-build
calamares
desktop
arabic
rtl
no-telemetry
alpha
```

Notes:

- No slogan anywhere — the falcon mark stands alone (docs/BRANDING.md),
  so the description describes, it does not tagline.
- Keep "Alpha" in the description until a stable release exists; drop
  the `alpha` topic at the same time.
- Social preview image (Settings → General → Social preview): use
  `branding/falcon-logo.png` (silver falcon on graphite, 1600×1600)
  until the vector trace in `branding/falcon-vector-review.svg` is
  approved — that file is review-only, not an approved asset.
