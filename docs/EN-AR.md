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
- **Locales:** `locales` in core; Calamares `localecfg` generates the
  locale chosen in the installer from `/etc/locale.gen`. Live session
  defaults to English. Pre-generating ar_MA/ar_EG in the hook is
  possible later if live-session Arabic is wanted before install —
  not done yet, needs on-screen RTL proof first.
- **Keyboard:** Calamares keyboard module offers Arabic layouts;
  installed default follows installer choice. KDE layout switching
  (us + ara) to verify in VM.
- **Installer languages:** Calamares welcome page language list comes
  from calamares-settings-debian translations; Arabic availability
  and RTL rendering must be verified on screen (Phase 2 gate),
  not assumed from config.
- **Welcome bundles:** bundle names/descriptions are English-only in
  the kdialog script; Arabic strings are Phase 3 GUI work.

## Gate evidence still needed

- [ ] Installer in Arabic (RTL) screenshot
- [ ] Installed desktop in Arabic: fonts, RTL Plasma, keyboard switch
- [ ] Kate/Firefox Arabic spellcheck working
