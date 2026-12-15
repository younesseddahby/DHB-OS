# DHB-OS

**Light and tight. Nothing you didn't ask for.**

DHB-OS is a Linux distribution based on Debian stable with a minimal KDE
Plasma desktop. The idea is simple: the polish and ease of a beginner-friendly
system like Zorin OS, without the pile of preinstalled apps. No bloatware, no
ads, no telemetry, no Snap. You install what you need — and only what you need.

> Status: **v0.1 scaffold, alpha.** The build configuration, package lists,
> installer configuration and first-boot Welcome script are in place. The ISO
> has not been built or boot-tested yet. Do not install this on a machine you
> care about. Test in a virtual machine first.

## What ships in the core

Only the essentials a desktop needs to be usable on day one:

- KDE Plasma (Wayland) with SDDM login
- Dolphin (files), Konsole (terminal), Kate (text editor)
- Firefox ESR — the one big app, because a system without a browser helps
  nobody; remove it if you want
- Discover software store with Flatpak/Flathub support, so current apps are
  one click away without bloating the base system
- Wi-Fi, Bluetooth and audio (PipeWire) working out of the box, with
  firmware and microcode for common hardware (printing is an optional bundle)
- Automatic security updates (security repository only)
- Calamares graphical installer

Everything else — office suite, email, media players, games, creative tools —
is offered once, at first boot, by the **DHB Welcome** app as optional bundles.
Skip them all and the system stays exactly as clean as it installed.

## What is deliberately not included

- No office suite, email client, media suite or games preinstalled
- No Snap, no telemetry, no ads, no "recommended" junk
- No background indexing eating your CPU (Baloo file indexing is off by default)

See [docs/PACKAGE-POLICY.md](docs/PACKAGE-POLICY.md) for the rules every
package has to pass to enter the core, and [docs/PLAN.md](docs/PLAN.md) for
the roadmap.

## Building the ISO

### Option A: GitHub Actions (recommended on a slow connection)

The workflow in `.github/workflows/build-iso.yml` builds the ISO on GitHub's
servers inside a Debian trixie container. All the package downloads happen
there; your connection only matters when you choose to download the finished
ISO artifact. In the repository: **Actions → Build DHB-OS ISO → Run
workflow**, then download the `dhb-os-0.1-iso` artifact from the finished run
(kept for 14 days). A green run also proves the build works even before you
download anything.

### Option B: Local build

Build on a Debian 13 (trixie) machine or VM — `live-build` must match the
release being built. You need roughly 10 GB of free disk and enough bandwidth
to download the full package set.

```sh
sudo apt update
sudo apt install live-build debootstrap squashfs-tools xorriso \
  isolinux syslinux-common grub-efi-amd64-bin grub-pc-bin mtools dosfstools \
  python3
git clone https://github.com/younesseddahby/DHB-OS.git
cd DHB-OS
sh scripts/check.sh   # sanity-check the scaffold first
sudo sh build.sh      # produces dhb-os-0.1-amd64.hybrid.iso
```

Then boot the ISO in a VM (QEMU/VirtualBox, UEFI mode) and test the live
session and the installer there before ever touching real hardware.

## Repository layout

| Path | What it is |
| --- | --- |
| `auto/config` | live-build configuration (Debian trixie, amd64, KDE) |
| `config/package-lists/` | The exact core and live-only package lists |
| `config/includes.chroot/` | Files copied into the system (Calamares, defaults, Welcome) |
| `config/hooks/normal/` | Build-time setup hook (enable services, defaults) |
| `welcome/bundles.json` | Optional first-boot bundles (office, dev, gaming, …) |
| `scripts/check.sh` | Scaffold sanity checks |
| `build.sh` | One-command ISO build |

## License

The DHB-OS build configuration, scripts and documentation are MIT licensed
(see [LICENSE](LICENSE)). The Debian packages inside the ISO keep their own
licenses. DHB-OS is not affiliated with Debian, KDE or Zorin OS.
