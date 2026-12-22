#!/bin/sh
# DHB-OS size/performance measurement (read-only, no sudo).
#
# Run it on the installed system / live session to get the numbers
# the package policy is judged by, or in a repo checkout for the
# seed/wallpaper audit. It changes nothing: every probe is a read,
# and a missing tool degrades to a "not available" line instead of
# failing, so the output is always paste-able into a report.
#
# Usage:
#   sh scripts/measure-system.sh [path-to.iso]
#
# Sections: image size, installed packages (total + biggest +
# fonts/firmware), wallpapers (total + byte-identical duplicates),
# memory/zram/swap, boot timing + slowest services, enabled
# services, and the DHB perf seeds (Baloo, blur, zram sysctl,
# panel float/dodge, Meta/Alt+F1 binding).
set -u

iso=${1:-}
case "$iso" in
-h|--help) sed -n '2,20p' "$0"; exit 0 ;;
esac

say() { printf '\n== %s ==\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

# Repo checkout vs installed system: seeds live under
# config/includes.chroot in the repo, at / on a real system.
root=/
if [ -d config/includes.chroot/etc/xdg ]; then
	root=config/includes.chroot
	echo "mode: repo checkout (seeds under $root)"
else
	echo "mode: installed/live system"
fi
[ -f /etc/os-release ] && grep -E '^(PRETTY_NAME|VERSION)=' /etc/os-release

say "Image"
if [ -n "$iso" ]; then
	if [ -f "$iso" ]; then
		du -h "$iso"
	else
		echo "ISO not found: $iso"
	fi
else
	echo "no ISO given (pass its path for its size)"
fi
have df && df -h / | tail -n 1

say "Installed packages"
if have dpkg-query; then
	# Installed-Size is KiB, as dpkg records it.
	dpkg-query -W -f='${Installed-Size} ${Package}\n' 2>/dev/null | awk '
		{ total += $1; count++ }
		END { printf "packages: %d, installed size: %.2f GiB\n",
			count, total / 1048576 }'
	echo "-- biggest 15 --"
	dpkg-query -W -f='${Installed-Size} ${Package}\n' 2>/dev/null \
		| sort -rn | head -n 15 \
		| awk '{ printf "%8.1f MiB  %s\n", $1 / 1024, $2 }'
	echo "-- fonts + firmware subtotals --"
	dpkg-query -W -f='${Installed-Size} ${Package}\n' 2>/dev/null | awk '
		$2 ~ /^fonts-/    { fonts += $1 }
		$2 ~ /^firmware-/ { fw += $1 }
		$2 ~ /microcode/  { fw += $1 }
		END { printf "fonts-*: %.1f MiB, firmware-*/microcode: %.1f MiB\n",
			fonts / 1024, fw / 1024 }'
else
	echo "dpkg-query not available"
fi
if [ -f config/package-lists/dhb-core.list.chroot ]; then
	printf 'core list: %s packages, live list: %s packages\n' \
		"$(grep -cvE '^[[:space:]]*(#|$)' config/package-lists/dhb-core.list.chroot)" \
		"$(grep -cvE '^[[:space:]]*(#|$)' config/package-lists/dhb-live.list.chroot)"
fi

say "Wallpapers"
wp="$root/usr/share/wallpapers/dhb"
if [ -d "$wp" ]; then
	du -sh "$wp"
	ls "$wp" | wc -l | awk '{ print $1 " files" }'
	# Byte-identical files cost ~0 in squashfs (dedup) but show
	# as duplicate entries in the wallpaper picker.
	if have md5sum; then
		dupes=$(md5sum "$wp"/*.jpg 2>/dev/null | sort \
			| awk '{ if ($1 == prev) print $2; prev = $1 }')
		if [ -n "$dupes" ]; then
			echo "byte-identical duplicates (default.jpg==desert-night in a checkout is expected: build overwrites default.jpg):"
			echo "$dupes"
		else
			echo "no byte-identical duplicates"
		fi
	fi
else
	echo "no $wp"
fi

say "Memory / zram / swap"
have free && free -h
if have swapon; then swapon --show 2>/dev/null || echo "no swap active"; fi
have zramctl && zramctl 2>/dev/null
if have sysctl; then
	sysctl vm.swappiness vm.page-cluster 2>/dev/null
fi
[ -f "$root/etc/systemd/zram-generator.conf" ] \
	&& grep -E '^(zram-size|compression-algorithm|swap-priority)' \
		"$root/etc/systemd/zram-generator.conf"

say "Boot + services"
if have systemd-analyze; then
	systemd-analyze time 2>/dev/null || echo "boot timing not available"
	echo "-- slowest 10 units --"
	systemd-analyze blame 2>/dev/null | head -n 10
else
	echo "systemd-analyze not available"
fi
if have systemctl; then
	echo "-- enabled services --"
	systemctl list-unit-files --state=enabled --type=service \
		--no-legend 2>/dev/null | awk '{ print $1 }' | sort
else
	echo "systemctl not available"
fi

say "DHB perf / seed defaults"
for f in etc/xdg/baloofilerc etc/xdg/kwinrc etc/xdg/plasmashellrc \
		etc/xdg/kglobalshortcutsrc; do
	if [ -f "$root/$f" ]; then
		echo "-- $f"
		grep -E '^(Indexing-Enabled|blurEnabled|BlurStrength|NoiseStrength|floating|panelLengthMode|panelVisibility|panelOpacity|thickness|activate widget [0-9]+|activate application launcher)=' \
			"$root/$f" || true
	fi
done
seed="$root/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc"
if [ -f "$seed" ]; then
	echo "-- dock order (falcon applet + launchers)"
	grep -E '^plugin=org.kde.plasma.(kickoff|kickerdash)$|^global=|^launchers=' \
		"$seed"
fi
echo
echo "done (read-only; nothing was changed)"
