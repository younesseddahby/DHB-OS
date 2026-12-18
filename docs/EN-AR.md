# EN/AR first-class — audit 2026-12-17 (no French focus)

Decision (Youness): English and Arabic first-class, no French.

## Audit vs trixie

- **Arabic fonts: already covered.** `fonts-noto` (core) depends on
  `fonts-noto-core`, whose file list includes NotoSansArabic,
  NotoNaskhArabic and NotoKufiArabic (verified on
  packages.debian.org trixie file list, 2026-12-17). No extra font
  package needed; `fonts-noto-extra` (334 MB) stays dropped.
- **Arabic spellcheck: was missing.** `hunspell-en-us` shipped alone.
  Added `hunspell-ar` to core + check.sh manifest (both paths).
- **Font defaults (2026-12-18):** /etc/fonts/conf.d/60-dhb-fonts.conf
  maps sans-serif to Noto Sans + Noto Sans Arabic, serif to Noto
  Serif + Noto Naskh Arabic, monospace to Noto Sans Mono (+ Arabic
  fallback); kdeglobals sets Noto Sans / Noto Sans Mono. Defaults,
  not locks.
- **Locales (English default, 2026-12-18):** en_US.UTF-8 is the
  default everywhere — live (`etc/default/locale` + `etc/locale.conf`
  seeds), installer (welcome GeoIP off so Morocco does not preselect
  Arabic; locale page pins America/New_York because there is no
  en_MA locale and Casablanca would default formats to ar_MA), and
  installed (`localecfg` rewrites from the installer choice). The
  build hook pre-generates en_US.UTF-8 + ar_MA.UTF-8 so Arabic is
  selectable live and in the installer without a network fetch.
- **Keyboard:** US default (`etc/default/keyboard` us,ara; KDE
  kxkbrc us,ara; Calamares guessLayout from en_US). Picking Arabic
  in the installer suggests the Arabic layout. KDE layout switching
  to verify in VM.
- **Installer languages:** Calamares welcome page language list comes
  from its translations; Arabic is selectable, never preselected.
  Sidebar, navigation and slideshow mirror for RTL locales.
  Arabic translation coverage and RTL rendering must still be
  verified on screen (Phase 2 gate), not assumed from config.
- **Welcome bundles:** Phase C GUI is EN/AR with RTL mirroring;
  it opens in English by default (Arabic via the EN/AR toggle or
  --lang=ar, never locale-derived). Bundle names, taglines and
  descriptions carry name_ar/tagline_ar/description_ar in
  bundles.json, asserted by scripts/check.sh.

## Gate evidence still needed

- [ ] Installer in Arabic (RTL) screenshot
- [ ] Installed desktop in Arabic: fonts, RTL Plasma, keyboard switch
- [ ] Kate/Firefox Arabic spellcheck working
