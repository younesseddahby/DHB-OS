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

lb clean
lb config
lb build

echo
echo "Build finished. ISO:"
ls -lh ./*.iso
echo "Boot it in a VM (UEFI) first. Do not install on your main machine yet."
