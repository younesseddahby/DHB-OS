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
