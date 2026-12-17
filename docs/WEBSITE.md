# Website copy draft — PRIVATE, do not publish (2026-12-17)

Draft only. DHB-OS is not public until Youness decides.

## Hero

**DHB-OS**
A light, tight Linux desktop. It ships with the essentials and
nothing you didn't ask for — you add the rest.

[Download] [Verify your download]

## What it is

- Debian stable base, minimal KDE Plasma desktop.
- Ships: Firefox ESR, files, terminal, text editor, archive manager,
  screenshots, system monitor, software store (Debian + Flatpak).
- Does not ship: office suite, email, media players, editors, games,
  printing, development tools. A first-boot Welcome offers them as
  opt-in bundles with sizes shown before you install anything.
- No ads, no telemetry, no Snap. Security updates automatic;
  everything else updates when you say so.

## Honest requirements

- 64-bit PC, UEFI or BIOS, Secure Boot supported (to be proven).
- 2 GB RAM minimum, 4 GB comfortable. 15 GB disk minimum.
- Wi-Fi firmware for Intel, Realtek, Broadcom, MediaTek, Atheros
  included. NVIDIA: nouveau by default, proprietary driver optional.
- Not yet: ARM, 32-bit, touch-first devices. Say so plainly.

## Download and verify

1. Download the ISO and `SHA256SUMS` (+ signature) from Releases.
2. `sha256sum -c SHA256SUMS` — must say OK.
3. Write to USB with your tool of choice; boot it; try the live
   session before installing. The live session changes nothing.

## Screenshots needed (from real gate runs, not mocks)

Desktop, login, installer, Welcome — EN and AR first-class, no French focus.
