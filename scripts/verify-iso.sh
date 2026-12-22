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

# Phase A identity in the boot menus themselves: entries must say
# DHB-OS Live (never Live Debian), GRUB theme present, .disk/info
# rewritten. Extracted and grepped, not just listed.
tmpdir=$(mktemp -d "${DHB_VERIFY_TMP:-/tmp}/dhb-verify.XXXXXX") || exit 2
trap 'rm -rf "$tmpdir"' EXIT INT TERM
for path in /boot/grub/themes/dhb/theme.txt; do
	if printf '%s\n' "$listing" | grep -qix "$path"; then
		pass "present: $path"
	else
		fail "missing from ISO: $path"
	fi
done
check_menu() {
	# $1 = ISO path, $2 = label
	if xorriso -osirrox on -indev "$iso" \
			-extract "$1" "$tmpdir/menu-file" >/dev/null 2>&1 && \
	   [ -s "$tmpdir/menu-file" ]; then
		if grep -q 'DHB-OS Live' "$tmpdir/menu-file"; then
			pass "$2 says DHB-OS Live"
		else
			fail "$2 has no DHB-OS Live entry"
		fi
		if grep -Eq 'menuentry "[^"]*Debian|menu label.*Debian|Live Debian' \
				"$tmpdir/menu-file"; then
			fail "$2 still has a Debian boot entry"
		else
			pass "$2 has no Debian boot entry"
		fi
	else
		fail "could not extract $1 from ISO"
	fi
	rm -f "$tmpdir/menu-file"
}
check_menu /boot/grub/grub.cfg "UEFI GRUB menu"
check_menu /isolinux/live.cfg "BIOS isolinux menu"
if xorriso -osirrox on -indev "$iso" \
		-extract /.disk/info "$tmpdir/disk-info" >/dev/null 2>&1 && \
   grep -q '^DHB-OS' "$tmpdir/disk-info"; then
	pass ".disk/info says DHB-OS"
else
	fail ".disk/info does not say DHB-OS"
fi

# Critical-package manifest inside the squashfs.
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
			plasma-discover flatpak sudo \
			plymouth systemsettings plasma-widgets-addons \
			dhb-defaults dhb-branding dhb-welcome dhb-control dhb-todo \
			systemd-zram-generator; do
			if grep -qx "Package: $pkg" "$tmpdir/dpkg-status"; then
				pass "installed in image: $pkg"
			else
				fail "critical package missing from image: $pkg"
			fi
		done

		# Performance defaults (2026-12-18): Akonadi must not
		# sneak in via a transitive Depends even though no list
		# names it (docs/PACKAGE-POLICY.md).
		if grep -qx 'Package: akonadi-server' "$tmpdir/dpkg-status"; then
			fail "akonadi-server present in image (KDE PIM is not core)"
		else
			pass "akonadi-server absent from image"
		fi

		# Phase A identity inside the live filesystem: About screen,
		# hostname, Install icon, wallpaper seed + guarantee, GRUB
		# distributor/theme, falcon icon. Read the real files out of
		# the squashfs; config intent is not proof.
		sq="$tmpdir/filesystem.squashfs"
		assert_in_squashfs() {
			# $1 = path in squashfs, $2 = literal substring, $3 = label
			if unsquashfs -cat "$sq" "$1" 2>/dev/null | grep -qF "$2"; then
				pass "$3"
			else
				fail "$3 (missing '$2' in $1)"
			fi
		}
		assert_not_in_squashfs() {
			# $1 = path in squashfs, $2 = forbidden literal, $3 = label
			if unsquashfs -cat "$sq" "$1" 2>/dev/null | grep -qF "$2"; then
				fail "$3 (forbidden '$2' in $1)"
			else
				pass "$3"
			fi
		}
		assert_in_squashfs usr/lib/os-release 'NAME="DHB-OS"' \
			"os-release NAME is DHB-OS"
		assert_in_squashfs usr/lib/os-release 'PRETTY_NAME="DHB-OS 0.1"' \
			"os-release PRETTY_NAME is DHB-OS 0.1"
		assert_in_squashfs usr/lib/os-release 'ID=dhb' \
			"os-release ID is dhb"
		assert_in_squashfs usr/lib/os-release 'LOGO=dhb-falcon' \
			"os-release LOGO is dhb-falcon"
		assert_in_squashfs etc/hostname 'dhb' \
			"installed default hostname is dhb"
		assert_in_squashfs usr/share/dhb-defaults/dhb.sources \
			'Enabled: yes' "DHB update repo enabled in image"
		assert_in_squashfs usr/share/dhb-defaults/dhb.sources \
			'URIs: https://dhb.eddahby.dev/apt/' \
			"DHB update repo URI in image"
		assert_in_squashfs \
			usr/share/applications/calamares-install-debian.desktop \
			'Name=Install DHB-OS' "desktop icon says Install DHB-OS"
		assert_in_squashfs \
			usr/share/applications/calamares-install-debian.desktop \
			'Icon=dhb-falcon' "desktop icon is the falcon"
		assert_in_squashfs etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
			'Image=file:///usr/share/wallpapers/dhb/default.jpg' \
			"wallpaper seed selects desert-night default"
		assert_in_squashfs etc/default/grub.d/10-dhb.cfg \
			'GRUB_DISTRIBUTOR="DHB-OS"' "installed GRUB distributor is DHB-OS"
		# Task C guards inside the image (mirror scripts/check.sh;
		# config intent in the repo is not proof the ISO carries it).
		# Meta binding seed: [Shortcuts] global= on kickerdash in
		# BOTH panel seeds, mirrored in both shortcut seeds, and
		# Plasma's default launcher action unbound so Meta cannot
		# open the top-bar Kickoff instead of the dock dashboard.
		for seed in etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
			etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc; do
			assert_in_squashfs "$seed" 'global=Meta,Alt+F1' \
				"Meta binding seed present ($seed)"
			assert_in_squashfs "$seed" \
				'plugin=org.kde.plasma.kickerdash' \
				"dock Application Dashboard present ($seed)"
			# Dock Settings id: systemsettings.desktop is real,
			# org.kde.systemsettings.desktop is the "?" icon bug.
			assert_in_squashfs "$seed" \
				'applications:systemsettings.desktop' \
				"dock Settings launcher id correct ($seed)"
			assert_not_in_squashfs "$seed" \
				'org.kde.systemsettings.desktop' \
				"no nonexistent Settings id ($seed)"
		done
		tab=$(printf '\t')
		for keys in etc/xdg/kglobalshortcutsrc \
			etc/skel/.config/kglobalshortcutsrc; do
			assert_in_squashfs "$keys" \
				"activate widget 9=Meta${tab}Alt+F1,none," \
				"Meta shortcut mirror present ($keys)"
			assert_in_squashfs "$keys" \
				"activate application launcher=none,Meta${tab}Alt+F1," \
				"default launcher action unbound ($keys)"
		done
		# GRUB identity beyond the distributor: theme wired and
		# titled DHB-OS, loading-line hook, EFI entry name.
		assert_in_squashfs etc/default/grub.d/10-dhb.cfg \
			'GRUB_THEME="/usr/share/grub/themes/dhb/theme.txt"' \
			"installed GRUB theme is the DHB theme"
		assert_in_squashfs usr/share/grub/themes/dhb/theme.txt \
			'title-text: "DHB-OS"' "GRUB theme title is DHB-OS"
		assert_in_squashfs etc/kernel/postinst.d/zzz-dhb-grub-branding \
			'Loading DHB-OS' "GRUB loading-line hook in image"
		assert_in_squashfs etc/calamares/modules/bootloader.conf \
			'efiBootloaderId: "DHB-OS"' "EFI bootloader id is DHB-OS"
		assert_in_squashfs etc/calamares/branding/dhb/branding.desc \
			'bootloaderEntryName: "DHB-OS"' \
			"installer bootloader entry name is DHB-OS"
		# Plymouth gate: falcon theme complete in the image but
		# NOT the configured default (docs/PLYMOUTH.md). A missing
		# plymouthd.conf is fine; Theme=dhb is the bypass.
		assert_in_squashfs usr/share/plymouth/themes/dhb/dhb.plymouth \
			'Name=DHB-OS Falcon' "Plymouth falcon theme in image"
		assert_in_squashfs usr/share/plymouth/themes/dhb/dhb.script \
			'SetDisplayPasswordFunction' \
			"Plymouth LUKS password callback in image"
		assert_not_in_squashfs etc/plymouth/plymouthd.conf \
			'Theme=dhb' "Plymouth falcon not default in image"
		# Core gate, inverse side: Core is scope-only, so a main
		# ISO must still carry To Do; a stripped image fails here
		# instead of silently passing as the main edition.
		assert_in_squashfs \
			usr/share/applications/com.eddahby.todo.desktop \
			'Name=To Do' "main edition still carries To Do (not Core)"
		assert_in_squashfs etc/xdg/baloofilerc \
			'Indexing-Enabled=false' "Baloo indexing off (xdg seed)"
		assert_in_squashfs etc/skel/.config/baloofilerc \
			'Indexing-Enabled=false' "Baloo indexing off (skel seed)"
		assert_in_squashfs etc/systemd/zram-generator.conf \
			'zram-size = min(ram / 2, 4096)' "zram size config present"
		assert_in_squashfs etc/systemd/system.conf.d/10-dhb-timeouts.conf \
			'DefaultTimeoutStopSec=30s' "systemd stop timeout is 30s"
		assert_in_squashfs etc/xdg/kwinrc \
			'BorderlessMaximizedWindows=false' \
			"maximized windows keep titlebar buttons"
		assert_in_squashfs usr/share/sddm/themes/WhiteSur-dark/Main.qml \
			'/usr/share/sddm/themes/WhiteSur-dark/assets/shutdown_primary.svgz' \
			"SDDM power icons point at WhiteSur-dark"
		for path in usr/local/bin/dhb-apply-wallpaper \
			usr/local/bin/dhb-launcher \
			usr/local/bin/dhb-plymouth \
			usr/local/bin/dhb-smoke-check \
			etc/xdg/autostart/dhb-super-repair.desktop \
			usr/share/plymouth/themes/dhb/dhb.plymouth \
			usr/share/plymouth/themes/dhb/dhb.script \
			usr/share/plymouth/themes/dhb/logo.png \
			usr/share/grub/themes/dhb/theme.txt \
			usr/share/icons/hicolor/256x256/apps/dhb-falcon.png \
			usr/share/wallpapers/dhb/default.jpg \
			usr/share/icons/WhiteSur-dark/index.theme \
			usr/share/plasma/desktoptheme/WhiteSur-dark/metadata.json \
			usr/share/Kvantum/WhiteSurDark/WhiteSurDark.kvconfig \
			usr/share/sddm/themes/WhiteSur-dark/Main.qml; do
			if unsquashfs -cat "$sq" "$path" >/dev/null 2>&1; then
				pass "present in image: $path"
			else
				fail "missing from image: $path"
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
