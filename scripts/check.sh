#!/bin/sh
# DHB-OS scaffold sanity checks. Run before every build:
#   sh scripts/check.sh
set -eu

cd "$(dirname "$0")/.."

fail() {
	echo "CHECK FAILED: $1" >&2
	exit 1
}

# Required files.
for f in \
	README.md LICENSE build.sh auto/config \
	config/package-lists/dhb-core.list.chroot \
	config/package-lists/dhb-live.list.chroot \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	config/includes.chroot/etc/calamares/settings.conf \
	config/includes.chroot/etc/calamares/branding/dhb/branding.desc \
	config/includes.chroot/usr/local/bin/dhb-welcome \
	welcome/bundles.json docs/PLAN.md docs/PACKAGE-POLICY.md \
	docs/BRANDING.md docs/PHASES.md scripts/verify-iso.sh; do
	[ -f "$f" ] || fail "missing file: $f"
done

# Shell syntax.
sh -n build.sh
sh -n auto/config
sh -n scripts/check.sh
sh -n scripts/verify-iso.sh
sh -n config/hooks/normal/0100-dhb-defaults.hook.chroot
bash -n config/includes.chroot/usr/local/bin/dhb-welcome

# Package lists: valid names, no duplicates, no Snap, live packages stay live.
# Full validation with python3 when available; a POSIX sh fallback covers
# minimal environments (e.g. the debian:trixie CI container has no python3).
if command -v python3 >/dev/null 2>&1; then
python3 - <<'PY'
import json
import re
import sys

def packages(path):
    names = []
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#"):
            names.append(line)
    return names

core = packages("config/package-lists/dhb-core.list.chroot")
live = packages("config/package-lists/dhb-live.list.chroot")

for name in core + live:
    if not re.fullmatch(r"[a-z0-9][a-z0-9+.-]*", name):
        sys.exit(f"CHECK FAILED: invalid package name: {name}")
if len(core) != len(set(core)):
    sys.exit("CHECK FAILED: duplicate package in dhb-core list")
if len(live) != len(set(live)):
    sys.exit("CHECK FAILED: duplicate package in dhb-live list")
overlap = set(core) & set(live)
if overlap:
    sys.exit(f"CHECK FAILED: live packages also in core: {sorted(overlap)}")
if any("snap" in name for name in core + live):
    sys.exit("CHECK FAILED: Snap must never ship in DHB-OS")
for required in ("plasma-desktop", "plasma-workspace", "kwin-wayland",
                 "sddm", "systemsettings", "dolphin", "konsole", "kate",
                 "firefox-esr", "plasma-discover", "flatpak",
                 "network-manager", "wpasupplicant", "bluez",
                 "pipewire", "pipewire-pulse", "wireplumber",
                 "grub-efi-amd64", "shim-signed", "sudo", "locales",
                 # Phase 1 audit keeps: functions recommends-off dropped
                 "upower", "xdg-user-dirs", "xdg-utils", "wireless-regdb",
                 "libspa-0.2-bluetooth", "dnsmasq-base", "libpam-kwallet5",
                 "desktop-file-utils", "p11-kit", "kinfocenter",
                 "firmware-intel-graphics", "firmware-mediatek",
                 # Phase 4/5 prep: LUKS, Secure Boot, root-fs tools, AMD GPU
                 "cryptsetup", "cryptsetup-initramfs",
                 "grub-efi-amd64-signed", "btrfs-progs", "lvm2",
                 "xfsprogs", "firmware-amd-graphics", "hunspell-ar"):
    if required not in core:
        sys.exit(f"CHECK FAILED: core package missing: {required}")
for required in ("live-boot", "live-config", "live-config-systemd",
                 "user-setup", "calamares", "calamares-settings-debian",
                 "squashfs-tools",
                 "live-tools", "uuid-runtime"):
    if required not in live:
        sys.exit(f"CHECK FAILED: live package missing: {required}")

# Calamares must remove every live-only package on install.
calamares_packages = open(
    "config/includes.chroot/etc/calamares/modules/packages.conf",
    encoding="utf-8").read()
for name in live:
    if f"- {name}" not in calamares_packages:
        sys.exit(f"CHECK FAILED: live package not in Calamares removal "
                 f"list: {name}")

# Welcome bundles: valid JSON, unique ids, non-empty apt lists.
data = json.load(open("welcome/bundles.json", encoding="utf-8"))
ids = [b["id"] for b in data["bundles"]]
if len(ids) != len(set(ids)):
    sys.exit("CHECK FAILED: duplicate bundle id in welcome/bundles.json")
for bundle in data["bundles"]:
    if not bundle.get("apt") and not bundle.get("flatpak"):
        sys.exit(f"CHECK FAILED: bundle {bundle['id']} installs nothing")

# Calamares wiring.
settings = open("config/includes.chroot/etc/calamares/settings.conf",
                encoding="utf-8").read()
if "branding: dhb" not in settings:
    sys.exit("CHECK FAILED: Calamares branding is not set to dhb")
unpack = open("config/includes.chroot/etc/calamares/modules/unpackfs.conf",
              encoding="utf-8").read()
if "/run/live/medium/live/filesystem.squashfs" not in unpack:
    sys.exit("CHECK FAILED: unpackfs does not point at the live filesystem")

# YAML syntax when PyYAML is available.
try:
    import yaml
except ImportError:
    print("note: PyYAML not installed, skipping YAML syntax check")
else:
    import glob
    for path in glob.glob("config/includes.chroot/etc/calamares/**/*.conf",
                          recursive=True):
        yaml.safe_load(open(path, encoding="utf-8"))
    yaml.safe_load(open(
        "config/includes.chroot/etc/calamares/branding/dhb/branding.desc",
        encoding="utf-8"))

print(f"packages: {len(core)} core, {len(live)} live-only")
print(f"bundles: {', '.join(ids)}")
PY
else
	echo "note: python3 not found, running sh fallback checks"
	tmpdir="$(mktemp -d)"
	trap 'rm -rf "$tmpdir"' EXIT INT TERM
	grep -Ev '^[[:space:]]*(#|$)' config/package-lists/dhb-core.list.chroot \
		> "$tmpdir/core"
	grep -Ev '^[[:space:]]*(#|$)' config/package-lists/dhb-live.list.chroot \
		> "$tmpdir/live"
	for list in core live; do
		if grep -Evq '^[a-z0-9][a-z0-9+.-]*$' "$tmpdir/$list"; then
			fail "invalid package name in $list list"
		fi
		if sort "$tmpdir/$list" | uniq -d | grep -q .; then
			fail "duplicate package in $list list"
		fi
	done
	sort "$tmpdir/core" > "$tmpdir/core.sorted"
	sort "$tmpdir/live" > "$tmpdir/live.sorted"
	if comm -12 "$tmpdir/core.sorted" "$tmpdir/live.sorted" | grep -q .; then
		fail "live packages also in core list"
	fi
	if grep -qi snap "$tmpdir/core" "$tmpdir/live"; then
		fail "Snap must never ship in DHB-OS"
	fi
	for pkg in plasma-desktop plasma-workspace kwin-wayland sddm \
		systemsettings dolphin konsole kate firefox-esr \
		plasma-discover flatpak network-manager wpasupplicant bluez \
		pipewire pipewire-pulse wireplumber grub-efi-amd64 \
		shim-signed sudo locales upower xdg-user-dirs xdg-utils \
		wireless-regdb libspa-0.2-bluetooth dnsmasq-base \
		libpam-kwallet5 desktop-file-utils p11-kit kinfocenter \
		firmware-intel-graphics firmware-mediatek cryptsetup \
		cryptsetup-initramfs grub-efi-amd64-signed btrfs-progs lvm2 \
		xfsprogs firmware-amd-graphics hunspell-ar; do
		grep -qx "$pkg" "$tmpdir/core" || fail "core package missing: $pkg"
	done
	for pkg in live-boot live-config live-config-systemd user-setup calamares calamares-settings-debian squashfs-tools live-tools uuid-runtime; do
		grep -qx "$pkg" "$tmpdir/live" || fail "live package missing: $pkg"
	done
	grep -o '"id": *"[^"]*"' welcome/bundles.json | cut -d'"' -f4 \
		> "$tmpdir/bundles"
	[ -s "$tmpdir/bundles" ] || fail "no bundles found in welcome/bundles.json"
	if sort "$tmpdir/bundles" | uniq -d | grep -q .; then
		fail "duplicate bundle id in welcome/bundles.json"
	fi
	grep -q 'branding: dhb' \
		config/includes.chroot/etc/calamares/settings.conf \
		|| fail "Calamares branding is not set to dhb"
	grep -q '/run/live/medium/live/filesystem.squashfs' \
		config/includes.chroot/etc/calamares/modules/unpackfs.conf \
		|| fail "unpackfs does not point at the live filesystem"
	echo "packages: $(wc -l < "$tmpdir/core") core, $(wc -l < "$tmpdir/live") live-only"
	echo "bundles: $(tr '\n' ' ' < "$tmpdir/bundles")"
fi

echo "DHB-OS scaffold check: PASS"
