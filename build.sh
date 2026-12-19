#!/bin/sh
# Build the DHB-OS ISO with live-build.
#
# Requirements: a Debian 13 (trixie) host or VM, root, ~10 GB free disk.
#   sudo apt install live-build debootstrap squashfs-tools xorriso \
#     isolinux syslinux-common grub-efi-amd64-bin grub-pc-bin mtools dosfstools
# Usage:
#   sudo sh build.sh           # configure + build
#   sudo sh build.sh clean     # remove build artifacts
set -eu
umask 022

cd "$(dirname "$0")"

if [ "$(id -u)" -ne 0 ]; then
	echo "error: live-build needs root. Run: sudo sh build.sh" >&2
	exit 1
fi

if ! command -v lb >/dev/null 2>&1; then
	echo "error: live-build (lb) not found." >&2
	echo "Install it on Debian trixie: sudo apt install live-build" >&2
	exit 1
fi

# GitHub snapshot pushes do not preserve executable bits, so restore them
# for every script live-build or the installed system will execute.
chmod +x auto/config build.sh scripts/check.sh scripts/fetch-whitesur.sh

# WhiteSur-dark icons + Plasma/Kvantum/SDDM theme (GPL-3.0,
# dark only, pinned upstream; not in Debian trixie).
sh scripts/fetch-whitesur.sh config/includes.chroot/usr/share
# DHB global-theme preview (falcon logo) into the ISO overlay.
mkdir -p config/includes.chroot/usr/share/plasma/look-and-feel/me.eddahby.dhb/contents/previews
cp branding/falcon-logo.png \
	config/includes.chroot/usr/share/plasma/look-and-feel/me.eddahby.dhb/contents/previews/preview.png
# Default wallpaper everywhere (desktop, login/lock, GRUB via
# default.jpg): black wavy lines, Pexels 2387532, sha256-pinned.
sh scripts/fetch-default-wallpaper.sh \
	config/includes.chroot/usr/share/wallpapers/dhb
cp config/includes.chroot/usr/share/wallpapers/dhb/default.jpg \
	config/includes.chroot/usr/share/sddm/themes/WhiteSur-dark/background.jpeg
# DHB decoration frame from WhiteSur (buttons are ours, in overlay).
cp config/includes.chroot/usr/share/aurorae/themes/WhiteSur-dark/decoration.svg \
	config/includes.chroot/usr/share/aurorae/themes/DHB-dark/decoration.svg
chmod +x config/hooks/normal/*.hook.chroot
chmod +x config/hooks/normal/*.hook.binary
chmod +x config/includes.chroot/usr/local/bin/dhb-welcome
chmod +x config/includes.chroot/usr/local/bin/dhb-apply-wallpaper
chmod +x config/includes.chroot/usr/local/bin/dhb-smoke-check

if [ "${1:-}" = "clean" ]; then
	lb clean --purge
	echo "Clean done."
	exit 0
fi

sh scripts/check.sh

# Install the dhb-* packages INTO the image (live-build installs
# config/packages.chroot/*.deb), not just their files via the
# includes.chroot overlay. Without this the installed system has
# dhb files but no dhb packages registered, so APT updates from
# the DHB repo upgrade nothing (VM report 2026-12-19). Preserve
# dhb-todo_*.deb, which CI builds into the same directory.
mkdir -p config/packages.chroot
rm -f config/packages.chroot/dhb-defaults_*.deb \
	config/packages.chroot/dhb-branding_*.deb \
	config/packages.chroot/dhb-welcome_*.deb \
	config/packages.chroot/dhb-control_*.deb
sh scripts/build-dhb-packages.sh config/packages.chroot

lb clean
lb config
lb build

echo
echo "Build finished. ISO:"
ls -lh ./*.iso
echo "Boot it in a VM (UEFI) first. Do not install on your main machine yet."
