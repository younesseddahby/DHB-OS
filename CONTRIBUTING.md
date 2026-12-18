# Contributing to DHB-OS

DHB-OS is a light, tight Debian-based KDE desktop: essentials only,
everything else opt-in. Contributions that keep it that way are welcome.

## Ground rules

- **Package policy first.** Every core package must pass
  [docs/PACKAGE-POLICY.md](docs/PACKAGE-POLICY.md). The ISO builds with
  `--apt-recommends false`, so name needed Recommends explicitly.
- **No Snap, no telemetry, no ads, no bloat.** Firefox ESR only.
- **English default, Arabic first-class** (RTL included). No French focus.
- **Branding is locked** — see [docs/BRANDING.md](docs/BRANDING.md).
  Minimized filled silver falcon on graphite, deep-red accent, no slogan.
- **Verify before claiming.** `sh scripts/check.sh` must pass. UI or
  installer changes need a VM screenshot; hardware claims need real
  hardware evidence.

## Workflow

1. Open an issue describing the problem (use the templates).
2. Fork, branch, make one focused change.
3. Run `sh scripts/check.sh`.
4. Open a pull request explaining what changed and how you verified it.

Workflow files under `.github/workflows/` are maintained by the project
owner; propose changes to them in an issue instead of a PR.
