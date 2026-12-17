#!/bin/sh
# Verify a built DHB-OS ISO actually contains what the config intended.
# Usage: sh scripts/verify-iso.sh path/to/dhb-os.iso
# Needs: xorriso, unsquashfs (squashfs-tools). Exits non-zero and lists
# every failed assertion; a green build alone is not proof (docs/PHASES.md).
set -u

iso=${1:-}
[ -n "$iso" ] && [ -f "$iso" ] || { echo "usage: sh scripts/verify-iso.sh <iso>" >&2; exit 2; }
command -v xorriso >/dev/null 2>&1 || { echo "VERIFY FAILED: xorriso not installed" >&2; exit 2; }
command -v unsquashfs >/dev/null 2>&1 || { echo "VERIFY FAILED: unsquashfs (squashfs-tools) not installed" >&2; exit 2; }

failures=""
fail() { failures="$failures
  - $1"; echo "FAIL: $1"; }
pass() { echo "ok: $1"; }

listing=$(xorriso -indev "$iso" -find / -type f 2>/dev/null | tr -d "'") || {
	echo "VERIFY FAILED: xorriso cannot read $iso" >&2; exit 1; }

# Boot entries and live payload.
for path in /EFI/BOOT/BOOTX64.EFI /isolinux/isolinux.bin \
	/live/vmlinuz /live/initrd.img /live/filesystem.squashfs; do
	if printf '%s\n' "$listing" | grep -qix "$path"; then
		pass "present: $path"
	else
		fail "missing from ISO: $path"
	fi
done

# Volume label must say DHB.
volid=$(xorriso -indev "$iso" -pvd_info 2>/dev/null | grep -i 'volume id' | head -1)
case "$volid" in
	*DHB*) pass "volume label: $volid" ;;
	*) fail "volume label does not contain DHB: ${volid:-<none>}" ;;
esac

# Critical-package manifest inside the squashfs.
tmpdir=$(mktemp -d "${DHB_VERIFY_TMP:-/tmp}/dhb-verify.XXXXXX") || exit 2
trap 'rm -rf "$tmpdir"' EXIT INT TERM
if xorriso -osirrox on -indev "$iso" \
		-extract /live/filesystem.squashfs "$tmpdir/filesystem.squashfs" \
		>/dev/null 2>&1; then
	unsquashfs -cat "$tmpdir/filesystem.squashfs" var/lib/dpkg/status \
		> "$tmpdir/dpkg-status" 2>/dev/null
	if [ -s "$tmpdir/dpkg-status" ]; then
		pass "squashfs dpkg/status readable ($(grep -c '^Package:' "$tmpdir/dpkg-status") packages)"
		for pkg in user-setup live-boot live-config live-config-systemd \
			sddm calamares calamares-settings-debian \
			plasma-desktop plasma-workspace kwin-wayland \
			network-manager wpasupplicant bluez \
			pipewire pipewire-pulse wireplumber \
			grub-efi-amd64 shim-signed firefox-esr \
			plasma-discover flatpak sudo; do
			if grep -qx "Package: $pkg" "$tmpdir/dpkg-status"; then
				pass "installed in image: $pkg"
			else
				fail "critical package missing from image: $pkg"
			fi
		done
	else
		fail "could not read var/lib/dpkg/status from squashfs"
	fi
else
	fail "could not extract /live/filesystem.squashfs from ISO"
fi

if [ -n "$failures" ]; then
	echo "ISO VERIFY: FAIL$failures" >&2
	exit 1
fi
echo "ISO VERIFY: PASS ($iso)"
