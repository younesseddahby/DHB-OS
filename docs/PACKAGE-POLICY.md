# Package policy

DHB-OS stays light because every package has to earn its place. This file is
the gate.

## The core test

A package belongs in the core (`config/package-lists/dhb-core.list.chroot`)
only if at least one of these is true:

1. The desktop does not work without it (Plasma, SDDM, NetworkManager,
   PipeWire, firmware, microcode).
2. A normal user needs it in the first five minutes and would be stuck
   without it (browser, file manager, terminal, text editor, software store).
3. It keeps the system safe or updated (security updates, fwupd, polkit).

If none apply, it goes in a Welcome bundle or nowhere.

## Explicitly not core

- Office suites, email clients, calendars, chat apps
- Media players/editors, image editors, games
- Printing stack (offered as a bundle; many people never print)
- Development tools (bundle)
- KDE PIM (KMail, Akonadi, …) and the rest of `kde-standard`/`kde-full`
- Snap and anything that phones home with telemetry or ads

## How the core is built

- Explicit package list, **not** the `kde-plasma-desktop` / `kde-standard`
  metapackages. With recommends enabled those pull in well over a thousand
  packages; we name what we ship so we can audit it.
- `live-build` is configured with `--apt-recommends false`. Anything
  important that would normally arrive as a Recommends is listed explicitly.
  When adding a package, check its Recommends and decide each one on purpose.
- Archive areas: `main contrib non-free non-free-firmware`. Non-free is there
  for firmware, microcode and the NVIDIA/Steam paths users explicitly choose —
  not for preinstalled proprietary apps.
- Flatpak + Flathub in Discover is the escape hatch for current desktop apps,
  so the Debian base can stay stable and small. No Snap backend, ever.

## Bundles

Optional software is offered once at first boot by DHB Welcome
(`welcome/bundles.json`): office, development, media, creative, gaming,
communication, printing. Rules for bundles:

- Opt-in only, nothing pre-checked except what the user picks.
- Show what will be installed before installing it.
- Prefer Debian packages for system-level things (drivers, printing, Steam),
  Flatpak for fast-moving desktop apps.
- A bundle must be removable without breaking the core.

## Reviewing a change

Before adding any package, answer in the commit message:

1. Which core-test rule does it pass, or which bundle does it join?
2. What does it pull in (dependencies + recommends we now need)?
3. What happens if we leave it out — can the user add it in one click later?

If the answer to 3 is "yes, easily", leave it out.

## Recommends audit — Phase 0, 2026-12-17

Method: Debian trixie package indexes (main/contrib/non-free/
non-free-firmware, amd64) vs the 1,217 packages actually installed in the
local build's squashfs (`var/lib/dpkg/status`). Every Recommends of every
core/live package was checked; 79 recommended packages are absent from
the image because `--apt-recommends false` dropped them. Each one is
decided below. **Applied 2026-12-17 (Phase 1 step 1)**: all keeps below are now in
the package lists (40 core incl. `apt-config-icons-large-hidpi`,
6 live-only), names verified against the trixie indexes.

### Keep — add explicitly in Phase 1 (core)

| Package | Why |
|---|---|
| `upower` | Battery/power reporting; powerdevil without it is blind |
| `xdg-user-dirs` | Standard home folders (Documents, Downloads, …) |
| `xdg-utils` | Open links/files with default apps (`xdg-open`) |
| `wireless-regdb` | Wi-Fi regulatory database; 39 KB, correctness |
| `libspa-0.2-bluetooth` | Bluetooth audio through PipeWire — silently broken without it |
| `dnsmasq-base` | NetworkManager hotspot/sharing |
| `xdg-desktop-portal-gtk` | File dialogs for GTK apps via portal |
| `breeze-gtk-theme`, `kde-config-gtk-style` | GTK apps match Breeze instead of looking foreign |
| `kde-config-sddm`, `kde-config-screenlocker` | Login/lock settings pages in System Settings |
| `kinfocenter` | About page; Phase 2 needs it to say DHB-OS |
| `kmenuedit` | Launcher menu editing users expect |
| `libpam-kwallet5` | Unlock KWallet at login (`kwallet6` daemon already arrives as a dependency; there is no `kwalletd6`/`libpam-kwallet6` in trixie — checked) |
| `sonnet6-plugins`, `hunspell-en-us` | Spellcheck in Kate/Firefox actually works |
| `ffmpegthumbs`, `kdegraphics-thumbnailers`, `qt6-image-formats-plugins`, `kimageformat6-plugins`, `librsvg2-common` | Dolphin thumbnails for video/images/SVG |
| `7zip`, `zip`, `bzip2` | Ark must open/create the common archive formats |
| `desktop-file-utils`, `p11-kit` | Flatpak/desktop integration plumbing, tiny |
| `kde-config-updates`, `apt-config-icons-large` (+hidpi variants) | Discover update settings/icons, tiny |
| `libcanberra-pulse`, `qml-module-gsettings1.0` | Plasma audio feedback/settings glue, tiny |
| `qt6-virtualkeyboard-plugin` | On-screen keyboard at login (accessibility) |
| `xwaylandvideobridge` | Screen sharing for XWayland apps |
| `ksshaskpass` | SSH passphrase prompt in the desktop session |
| `fonts-noto-ui-core` | UI font coverage without the 334 MB `fonts-noto-extra` |
| `firmware-intel-graphics`, `firmware-intel-misc`, `firmware-mediatek`, `firmware-ath9k-htc`, `firmware-carl9170` | Split firmware packages in trixie; Intel graphics + MediaTek Wi-Fi are common hardware that must just work |

### Keep — add explicitly in Phase 1 (live/installer only)

| Package | Why |
|---|---|
| `btrfs-progs`, `lvm2`, `xfsprogs` | Calamares must offer btrfs/LVM/XFS installs |
| `squashfs-tools` | Calamares unpack tooling |
| `live-tools`, `uuid-runtime` | live-boot/live-config helpers in the live session |

These join the live list and the Calamares removal list, never the core.

### Drop — decided, with reason

- Docs: `dolphin-doc`, `plasma-desktop-doc`, `plasma-workspace-doc`,
  `live-boot-doc`, `live-config-doc`, `khelpcenter` — help text is online;
  ISO size matters more.
- Font/input bulk: `fonts-noto-cjk` (91 MB), `fonts-noto-cjk-extra`
  (215 MB), `fonts-noto-extra` (334 MB), `fonts-noto-ui-extra` (72 MB),
  `fonts-noto-unhinted`, `fonts-hack`, `ibus-data` (134 MB) — language
  packs are a Phase 2 locale decision, not silent bulk.
- `firmware-nvidia-graphics` (65 MB) — NVIDIA path is a Phase 5 decision,
  tested on hardware, not preinstalled blind.
- Plasma extras: `plasma-vault`, `plasma-firewall`, `plasma-disks`,
  `plasma-thunderbolt` + `bolt`, `plasma-welcome`,
  `plasma-browser-integration`, `plasma5-integration`, `kgamma`,
  `kwrited`, `dolphin-plugins`, `kdenetwork-filesharing` — nice-to-have,
  none pass the core test; Welcome bundles can offer them later.
- `modemmanager`, `ppp` — mobile broadband; bundle territory.
- `network-manager-l10n` — localization comes with Phase 2 language work.
- `unar` — `7zip` covers its formats. `packagekit-tools` — CLI extras.
  `kde-style-breeze-qt5` — Qt5 styling for a Qt6 desktop.
  `libkf6kcmutils-bin` — settings-module helper, nothing user-facing breaks.
- False positives, no action: `default-dbus-system-bus` is virtual and
  satisfied by installed `dbus-daemon`; `fwupd-signed` and
  `software-properties-qt` do not exist as installable trixie packages.

### Already correct

`user-setup` (the 2026-12-17 live-login failure) is now explicit in the
live list and asserted by `scripts/check.sh` and `scripts/verify-iso.sh`
in both the python and sh-fallback paths. That class of mistake now
fails CI before a download, not on a laptop after one.

## Performance defaults audit — 2026-12-18

Safe wins only; each is asserted by `scripts/check.sh`, and the
installed-system copies ship in `dhb-defaults` so updates reach
existing installs. VM proof steps: `docs/VM-CHECKLIST.md`.

- **Baloo indexing off, verified in both seeds.** Dolphin hard-depends
  on the Baloo indexer in trixie, so the daemon is present; the seed
  is what keeps it idle. `Indexing-Enabled=false` was only in
  `etc/skel/.config/baloofilerc` (new users); the identical file now
  also sits in `etc/xdg/baloofilerc` so every account, including ones
  created before an update, gets the default. Users can re-enable
  indexing in System Settings — default, not lock.
- **Akonadi absent.** No `akonadi*` (or KMail/KOrganizer) in the core
  or live lists, none in Welcome bundles (communication = Thunderbird
  + Telegram), KDE PIM stays in "Explicitly not core" above.
  `check.sh` fails if an akonadi package enters a list or bundle, and
  `verify-iso.sh` fails if `akonadi-server` reaches the squashfs via
  a transitive Depends.
- **systemd stop timeout 90s → 30s** (system + user manager drop-ins,
  `etc/systemd/{system,user}.conf.d/10-dhb-timeouts.conf`). A hung
  service no longer holds shutdown/logout for 90s; units that need
  longer set their own `TimeoutStopSec=`. Start timeout deliberately
  stays at the stock 90s — slow first boots must not be killed.
- **zram added: `systemd-zram-generator`** explicit in core (833 KB
  installed, libc-only deps, trixie 1.2.1). `etc/systemd/
  zram-generator.conf`: `min(ram / 2, 4096)`, zstd, priority 100, so
  compressed RAM takes swap pressure before the installer's default
  swap file, which remains overflow + hibernation target (zram
  cannot hibernate; hibernation itself is still unproven, see the
  installer matrix). Paired sysctl: `vm.swappiness=100` (not the
  aggressive 180 — disk swap is still in the chain),
  `vm.page-cluster=0` (no readahead on random-access RAM).
- **Kept on purpose:** KWin blur (the chosen WhiteSur look; modest
  iGPU cost, user-disableable), unattended-upgrades + fwupd timers
  (security beats idle cost), Dolphin thumbnailers (chosen in the
  Phase 1 audit). No journal-size cap, no cache-pressure folklore.


## 2026-12-18 pre-build audit decisions

- **Power:** power-profiles-daemon only. TLP conflicts with it (not
  shipped); thermald is Intel-only (deferred). Lid close suspends via
  logind; battery charge limit shows in Settings only when firmware
  exposes it.
- **Codecs:** gstreamer1.0-plugins-good + libav + ugly in core
  (Debian main). plugins-bad deferred: ~12 MB installed plus heavy
  deps for niche formats. Dolphin thumbnailers already in core.
- **Accessibility:** KWin zoom + DHB High Contrast scheme in core;
  Orca/KMagnifier/speech (~55 MB) as an opt-in Welcome bundle.
- **Snapshots:** deferred. snapper/timeshift need a proven btrfs
  subvolume layout and GRUB snapshot boot integration first.
- **Security:** ufw on by default (deny incoming), AppArmor +
  profiles enabled. USBGuard deferred (lockout risk, needs opt-in UX).
- **Flatpak:** Flathub remote preconfigured system-wide in
  /etc/flatpak/remotes.d/ so Discover works on first open.
