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
	docs/BRANDING.md docs/PHASES.md scripts/verify-iso.sh \
	scripts/ci-smoke-boot.sh \
	config/includes.chroot/usr/local/bin/dhb-smoke-check \
	config/includes.chroot/etc/systemd/system/dhb-smoke.service \
	config/hooks/normal/0200-dhb-boot-menu.hook.binary \
	config/includes.binary/boot/grub/themes/dhb/theme.txt \
	config/includes.chroot/usr/share/grub/themes/dhb/theme.txt \
	config/includes.chroot/etc/default/grub.d/10-dhb.cfg \
	config/includes.chroot/usr/share/applications/calamares-install-debian.desktop \
	config/includes.chroot/usr/local/bin/dhb-apply-wallpaper \
	config/includes.chroot/etc/skel/.config/autostart/dhb-wallpaper.desktop \
	config/includes.chroot/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	config/includes.chroot/etc/dhb-os-release \
	config/includes.chroot/etc/hostname \
	packaging/dhb-branding/os-release \
	packaging/dhb-branding/debian/postinst \
	packaging/dhb-branding/debian/postrm \
	packaging/dhb-defaults/debian/postinst \
	welcome/dhb_welcome.py \
	config/includes.chroot/usr/share/dhb-welcome/dhb_welcome.py \
	config/includes.chroot/usr/share/dhb-welcome/bundles.json \
	config/includes.chroot/usr/share/plasma/plasmoids/me.eddahby.dhb.control/metadata.json \
	config/includes.chroot/usr/share/plasma/plasmoids/me.eddahby.dhb.control/contents/ui/main.qml \
	packaging/dhb-control/debian/control \
	packaging/dhb-todo/build.sh \
	packaging/dhb-todo/com.eddahby.todo.desktop \
	scripts/apt-repo.sh scripts/make-signing-key.sh \
	scripts/test-apt-repo.sh scripts/bump-dhb-package.sh \
	docs/publish-apt-workflow.yml \
	config/includes.chroot/etc/apt/sources.list.d/dhb.sources \
	config/includes.chroot/etc/xdg/baloofilerc \
	config/includes.chroot/etc/skel/.config/baloofilerc \
	config/includes.chroot/etc/systemd/system.conf.d/10-dhb-timeouts.conf \
	config/includes.chroot/etc/systemd/user.conf.d/10-dhb-timeouts.conf \
	config/includes.chroot/etc/systemd/zram-generator.conf \
	config/includes.chroot/etc/sysctl.d/10-dhb-zram.conf \
	docs/VM-CHECKLIST.md; do
	[ -f "$f" ] || fail "missing file: $f"
done

# Shell syntax.
sh -n build.sh
sh -n auto/config
sh -n scripts/check.sh
sh -n scripts/verify-iso.sh
sh -n scripts/ci-smoke-boot.sh
sh -n config/includes.chroot/usr/local/bin/dhb-smoke-check

# Smoke marker must stay inert without the CI-only cmdline flag, and
# the hook must enable it (snapshot pushes do not carry file modes or
# symlinks, so enablement cannot live in the includes tree).
grep -qx 'ConditionKernelCommandLine=dhb.smoke=1' \
	config/includes.chroot/etc/systemd/system/dhb-smoke.service \
	|| fail "dhb-smoke.service lost its ConditionKernelCommandLine gate"
grep -q 'systemctl enable dhb-smoke.service' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "hook does not enable dhb-smoke.service"
grep -q 'dhb.smoke=1' scripts/ci-smoke-boot.sh \
	|| fail "ci-smoke-boot.sh does not pass dhb.smoke=1"
grep -q 'DHB-SMOKE-OK' config/includes.chroot/usr/local/bin/dhb-smoke-check \
	|| fail "dhb-smoke-check does not emit DHB-SMOKE-OK"
sh -n config/hooks/normal/0100-dhb-defaults.hook.chroot
bash -n config/includes.chroot/usr/local/bin/dhb-welcome

# --- Phase A identity (2026-12-18): no surface may call itself Debian.
# These run in both the python and sh-fallback paths.
sh -n config/hooks/normal/0200-dhb-boot-menu.hook.binary
sh -n config/includes.chroot/usr/local/bin/dhb-apply-wallpaper
sh -n packaging/dhb-branding/debian/postinst
sh -n packaging/dhb-branding/debian/postrm
sh -n packaging/dhb-defaults/debian/postinst

# os-release: canonical in dhb-branding, ISO carrier byte-identical,
# repo is public since 2026-12-18: real site URL, no placeholders.
cmp -s packaging/dhb-branding/os-release \
	config/includes.chroot/etc/dhb-os-release \
	|| fail "os-release copies differ (packaging vs includes)"
for line in 'NAME="DHB-OS"' 'PRETTY_NAME="DHB-OS 0.1"' 'ID=dhb' \
	'ID_LIKE=debian' 'LOGO=dhb-falcon'; do
	grep -qx "$line" packaging/dhb-branding/os-release \
		|| fail "os-release missing: $line"
done
grep -q 'packaging/dhb-branding/os-release usr/lib/' \
	packaging/dhb-branding/debian/dhb-branding.install \
	|| fail "dhb-branding does not ship os-release to usr/lib"
grep -qx 'HOME_URL="https://dhb.eddahby.dev/"' \
	packaging/dhb-branding/os-release \
	|| fail "os-release HOME_URL is not the live site"
if grep -rqi 'example.invalid' \
	packaging/dhb-branding/os-release \
	config/includes.chroot/etc/calamares/branding/dhb/branding.desc; then
	fail "placeholder URL in a user-visible identity file"
fi

# Hostnames: live dhb-live (bootappend), installed default dhb
# (/etc/hostname + Calamares users template, user-editable).
grep -q 'hostname=dhb-live' auto/config \
	|| fail "live hostname is not dhb-live in auto/config"
grep -qx 'dhb' config/includes.chroot/etc/hostname \
	|| fail "installed default hostname is not dhb"
grep -q 'template: "dhb"' \
	config/includes.chroot/etc/calamares/modules/users.conf \
	|| fail "Calamares hostname template is not dhb"

# Install icon: DHB-OS override of the calamares-settings-debian
# desktop file; removal of that package on install removes the icon
# mechanism, so it stays live-only.
install_desktop=config/includes.chroot/usr/share/applications/calamares-install-debian.desktop
grep -qx 'Name=Install DHB-OS' "$install_desktop" \
	|| fail "install icon does not say Install DHB-OS"
grep -qx 'Icon=dhb-falcon' "$install_desktop" \
	|| fail "install icon is not the falcon"
# Exec=calamares-install-debian is the internal wrapper name from
# calamares-settings-debian, not user-visible text.
if grep -v '^Exec=' "$install_desktop" | grep -qi 'debian'; then
	fail "install desktop file still mentions Debian"
fi
grep -q -- '- calamares-settings-debian' \
	config/includes.chroot/etc/calamares/modules/packages.conf \
	|| fail "calamares-settings-debian not in Calamares removal list"

# Calamares welcome image must be the small generated welcome.png,
# never the 1056px logo.png: welcomeExpandingLogo false renders
# at natural size, so logo.png filled/cropped the welcome page
# (VM screenshot 2026-12-18). The hook generates welcome.png at
# 320px wide with PyQt6 from the core list.
branding_desc=config/includes.chroot/etc/calamares/branding/dhb/branding.desc
grep -qx '  productWelcome: "welcome.png"' "$branding_desc" \
	|| fail "Calamares productWelcome is not the small welcome.png"
grep -q 'scaledToWidth(320' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "hook does not generate 320px Calamares welcome.png"
grep -qx 'python3-pyqt6' config/package-lists/dhb-core.list.chroot \
	|| fail "python3-pyqt6 missing from core (welcome.png generation)"

# Wallpaper: skel and /etc/xdg seeds identical, desert-night default,
# first-login apply guarantee wired.
cmp -s config/includes.chroot/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	|| fail "wallpaper seeds differ (skel vs /etc/xdg)"
grep -q 'Image=file:///usr/share/wallpapers/dhb/default.jpg' \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	|| fail "wallpaper seed does not select default.jpg"
grep -q 'plasma-apply-wallpaperimage' \
	config/includes.chroot/usr/local/bin/dhb-apply-wallpaper \
	|| fail "dhb-apply-wallpaper does not apply the wallpaper"
grep -qx 'Exec=/usr/local/bin/dhb-apply-wallpaper' \
	config/includes.chroot/etc/skel/.config/autostart/dhb-wallpaper.desktop \
	|| fail "wallpaper autostart does not run dhb-apply-wallpaper"

# Installed GRUB: distributor + theme via dhb-defaults grub.d drop-in;
# live and installed theme files identical, locked colors present.
grep -qx 'GRUB_DISTRIBUTOR="DHB-OS"' \
	config/includes.chroot/etc/default/grub.d/10-dhb.cfg \
	|| fail "GRUB_DISTRIBUTOR is not DHB-OS"
# zzz- prefix: kernel postinst hooks run lexically and
# zz-update-grub regenerates grub.cfg, so the branding hook must
# sort after it or kernel updates restore "Loading Linux". It
# must also stay executable in the .deb (blanket 644 strip).
grep -q "Loading DHB-OS" config/includes.chroot/etc/kernel/postinst.d/zzz-dhb-grub-branding \
	|| fail "GRUB loading-line branding hook missing"
grep -q 'zzz-dhb-grub-branding' packaging/dhb-defaults/debian/dhb-defaults.install \
	|| fail "zzz-dhb-grub-branding not packaged"
grep -q 'etc/kernel/postinst.d' scripts/build-dhb-packages.sh \
	|| fail "package build does not keep kernel postinst hooks executable"
grep -q 'chmod +x /etc/kernel/postinst.d/zzz-dhb-grub-branding' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "ISO hook does not chmod the GRUB branding hook"
[ -f scripts/measure-system.sh ] \
	|| fail "scripts/measure-system.sh missing (size/perf measurement)"
grep -qx 'GRUB_THEME="/usr/share/grub/themes/dhb/theme.txt"' \
	config/includes.chroot/etc/default/grub.d/10-dhb.cfg \
	|| fail "GRUB_THEME does not point at the DHB theme"
cmp -s config/includes.binary/boot/grub/themes/dhb/theme.txt \
	config/includes.chroot/usr/share/grub/themes/dhb/theme.txt \
	|| fail "GRUB theme copies differ (binary vs chroot)"
for color in '#111214' '#C7C9CC' '#F4F4F5'; do
	grep -q "$color" config/includes.binary/boot/grub/themes/dhb/theme.txt \
		|| fail "GRUB theme missing locked color $color"
done

# Boot menu hook, proven on a fixture: generated menus saying
# "Live Debian" must come out as DHB-OS Live / safe graphics, the
# UEFI entry untouched, theme wired, .disk/info rewritten.
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT INT TERM
mkdir -p "$fixture/binary/boot/grub" "$fixture/binary/isolinux" \
	"$fixture/binary/.disk"
cat > "$fixture/binary/boot/grub/grub.cfg" <<'EOF'
set default=0
set timeout=-1
menuentry "Live Debian" --class debian {
	linux /live/vmlinuz boot=live components quiet splash
	initrd /live/initrd.img
}
menuentry "Live Debian (failsafe)" {
	linux /live/vmlinuz boot=live components nomodeset
	initrd /live/initrd.img
}
menuentry "UEFI Firmware Settings" {
	fwsetup
}
EOF
cat > "$fixture/binary/isolinux/live.cfg" <<'EOF'
label live-amd64
	menu label ^Live (amd64)
	kernel /live/vmlinuz
	append initrd=/live/initrd.img boot=live components
label live-amd64-failsafe
	menu label ^Live (amd64)
	kernel /live/vmlinuz
	append initrd=/live/initrd.img boot=live components nomodeset
EOF
printf 'menu title Boot menu\n' > "$fixture/binary/isolinux/menu.cfg"
printf 'menu background splash.png\nmenu color sel * #ffffffff #76a1d0ff *\n' \
	> "$fixture/binary/isolinux/stdmenu.cfg"
printf 'timeout 0\n' > "$fixture/binary/isolinux/isolinux.cfg"
echo 'Debian GNU/Linux - Official Snapshot amd64 LIVE Binary' \
	> "$fixture/binary/.disk/info"
DHB_BINARY_DIR="$fixture/binary" DHB_SOURCE_DIR="$PWD" \
	sh config/hooks/normal/0200-dhb-boot-menu.hook.binary >/dev/null \
	|| fail "boot menu hook failed on fixture"
grep -q 'menuentry "DHB-OS Live"' "$fixture/binary/boot/grub/grub.cfg" \
	|| fail "fixture grub.cfg has no DHB-OS Live entry"
grep -q 'menuentry "DHB-OS Live (safe graphics)"' \
	"$fixture/binary/boot/grub/grub.cfg" \
	|| fail "fixture grub.cfg has no safe-graphics entry"
grep -q 'menuentry "UEFI Firmware Settings"' \
	"$fixture/binary/boot/grub/grub.cfg" \
	|| fail "fixture grub.cfg lost the UEFI entry"
grep -q 'set theme=/boot/grub/themes/dhb/theme.txt' \
	"$fixture/binary/boot/grub/grub.cfg" \
	|| fail "fixture grub.cfg does not load the DHB theme"
grep -q 'menu label \^DHB-OS Live$' "$fixture/binary/isolinux/live.cfg" \
	|| fail "fixture live.cfg has no DHB-OS Live entry"
grep -q 'menu label DHB-OS Live (safe graphics)$' \
	"$fixture/binary/isolinux/live.cfg" \
	|| fail "fixture live.cfg has no safe-graphics entry"
grep -qx 'menu title DHB-OS' "$fixture/binary/isolinux/menu.cfg" \
	|| fail "fixture isolinux title is not DHB-OS"
grep -qx 'timeout 50' "$fixture/binary/isolinux/isolinux.cfg" \
	|| fail "fixture isolinux timeout is not 50"
grep -qx 'DHB-OS 0.1 - amd64 LIVE Binary' "$fixture/binary/.disk/info" \
	|| fail "fixture .disk/info was not rewritten"
if grep -rqi 'debian' "$fixture/binary/boot/grub/grub.cfg" \
	"$fixture/binary/isolinux/live.cfg" "$fixture/binary/.disk/info"; then
	# --class debian on the GRUB entry is internal, not user-visible.
	grep -v -- '--class debian' "$fixture/binary/boot/grub/grub.cfg" \
		| grep -qi 'debian' \
		&& fail "fixture boot menus still mention Debian"
	grep -qi 'debian' "$fixture/binary/isolinux/live.cfg" \
		&& fail "fixture live.cfg still mentions Debian"
	grep -qi 'debian' "$fixture/binary/.disk/info" \
		&& fail "fixture .disk/info still mentions Debian"
fi
rm -rf "$fixture"
trap - EXIT INT TERM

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
                 "xfsprogs", "firmware-amd-graphics", "hunspell-ar",
                 "python3-pyqt6", "libwebkit2gtk-4.1-0"):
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
		xfsprogs firmware-amd-graphics hunspell-ar \
		python3-pyqt6 libwebkit2gtk-4.1-0; do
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

# Phase C: Welcome GUI, control plasmoid, To Do in dock.
grep -q 'com.eddahby.todo.desktop' \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	|| fail "To Do missing from dock/favorites seed"
grep -q 'me.eddahby.dhb.control' \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	|| fail "control plasmoid missing from top panel seed"
# Control Center greeting: generic accounts must not be greeted by
# their account name ("Hi DHB-OS Live" in the live session, same
# bug class as the To Do hardcoded greeting, 2026-12-18). Probe
# filters generic user/gecos to empty display_name; QML falls
# back to hiThere ("Hi there" / Arabic equivalent).
probe=config/includes.chroot/usr/share/plasma/plasmoids/me.eddahby.dhb.control/contents/code/probe.sh
qml=config/includes.chroot/usr/share/plasma/plasmoids/me.eddahby.dhb.control/contents/ui/main.qml
grep -q 'live|dhb|user|debian|root' "$probe" \
	|| fail "control probe lost generic-account greeting filter"
grep -q '"DHB-OS Live"' "$probe" \
	|| fail "control probe lost DHB-OS Live greeting filter"
grep -q '"hiThere": "Hi there"' "$qml" \
	|| fail "control QML lost Hi there greeting fallback"
grep -q 'root.tr("hiThere")' "$qml" \
	|| fail "control QML greeting does not use hiThere fallback"
# Launcher split: top-bar falcon = Kickoff small menu, dock
# falcon = Application Dashboard (kickerdash, full all-apps
# drawer; ships in plasma-widgets-addons, core list). Both
# opening the small menu was the 2026-12-18 VM complaint.
seed=config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc
[ "$(grep -c '^plugin=org.kde.plasma.kickoff$' "$seed")" = 1 ] \
	|| fail "exactly one Kickoff (top bar) expected in panel seed"
[ "$(grep -c '^plugin=org.kde.plasma.kickerdash$' "$seed")" = 1 ] \
	|| fail "exactly one Application Dashboard (dock) expected in panel seed"
grep -qx 'plasma-widgets-addons' config/package-lists/dhb-core.list.chroot \
	|| fail "plasma-widgets-addons missing from core (kickerdash provider)"
grep -q '^activate widget 9=Meta' \
	config/includes.chroot/etc/xdg/kglobalshortcutsrc \
	|| fail "Meta/Alt+F1 do not open the Application Dashboard (widget 9)"
cmp -s config/includes.chroot/etc/xdg/kglobalshortcutsrc \
	config/includes.chroot/etc/skel/.config/kglobalshortcutsrc \
	|| fail "kglobalshortcutsrc seeds differ between xdg and skel"
cmp -s config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	config/includes.chroot/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc \
	|| fail "panel seeds differ between xdg and skel"
# Dock "?" icon (2026-12-20): System Settings desktop id is
# systemsettings.desktop (Icon=preferences-system, WhiteSur-dark
# ships it); org.kde.systemsettings.desktop does not exist and
# icontasks rendered the unknown-document icon.
if grep -q 'org\.kde\.systemsettings\.desktop' "$seed"; then
	fail "panel seed pins nonexistent org.kde.systemsettings.desktop"
fi
grep -q 'applications:systemsettings\.desktop' "$seed" \
	|| fail "panel seed missing systemsettings.desktop launcher"
grep -q 'org\.kde\.systemsettings' packaging/dhb-defaults/debian/postinst \
	|| fail "dhb-defaults postinst lost dock icon migration"
grep -q 'square icon' packaging/dhb-branding/debian/postinst \
	|| fail "dhb-branding postinst lost square falcon icon generation"
grep -q 'square icon' config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "ISO hook lost square falcon icon generation"
cmp -s welcome/dhb_welcome.py \
	config/includes.chroot/usr/share/dhb-welcome/dhb_welcome.py \
	|| fail "welcome GUI mirror differs from canonical"
cmp -s welcome/bundles.json \
	config/includes.chroot/usr/share/dhb-welcome/bundles.json \
	|| fail "bundles.json mirror differs from canonical"
if grep -qx 'dhb-todo' config/package-lists/dhb-core.list.chroot; then
	fail "dhb-todo must not be in core list (built into packages.chroot)"
fi
grep -q '^Name=To Do' packaging/dhb-todo/com.eddahby.todo.desktop \
	|| fail "To Do desktop entry name wrong"
sh -n packaging/dhb-todo/build.sh
python3 -m json.tool welcome/bundles.json > /dev/null 2>&1 || true

# Task B (2026-12-18): Welcome robustness, EN default, fonts and
# app defaults. English is the default UI language; Arabic is
# selectable (toggle / --lang=ar), never locale-derived. Bundles
# are opt-in: no card starts selected.
for f in \
	config/includes.chroot/etc/fonts/conf.d/60-dhb-fonts.conf \
	config/includes.chroot/etc/firefox/policies/policies.json \
	config/includes.chroot/etc/xdg/dolphinrc \
	config/includes.chroot/etc/xdg/katerc \
	config/includes.chroot/etc/xdg/konsolerc \
	config/includes.chroot/usr/share/konsole/DHB.profile; do
	[ -f "$f" ] || fail "missing app-defaults file: $f"
	grep -q "^$f " packaging/dhb-defaults/debian/dhb-defaults.install \
		|| fail "dhb-defaults does not ship $f"
done
grep -A4 '^def detect_lang' welcome/dhb_welcome.py | grep -qx '    return "en"' \
	|| fail "Welcome default language is not English"
grep -q 'self.selected = False' welcome/dhb_welcome.py \
	|| fail "Welcome bundle cards must start unselected (opt-in)"
grep -q -- '--no-install-recommends' welcome/dhb_welcome.py \
	|| fail "Welcome apt install must stay recommends-off (sizes)"
grep -q 'DPkg::Lock::Timeout' welcome/dhb_welcome.py \
	|| fail "Welcome apt install lost its dpkg lock timeout"
# Firefox ESR only, no telemetry, DHB-OS homepage (unlocked).
if grep -qi 'brave' config/package-lists/dhb-core.list.chroot \
	welcome/bundles.json \
	config/includes.chroot/etc/firefox/policies/policies.json; then
	fail "Brave must never ship in DHB-OS (Firefox ESR only)"
fi
grep -q '"DisableTelemetry": true' \
	config/includes.chroot/etc/firefox/policies/policies.json \
	|| fail "Firefox telemetry is not disabled by policy"
grep -q '"URL": "https://dhb.eddahby.dev/"' \
	config/includes.chroot/etc/firefox/policies/policies.json \
	|| fail "Firefox homepage is not the DHB-OS site"
# Fonts: Noto Sans + Arabic + Mono in kdeglobals and fontconfig,
# provided by fonts-noto-core/mono via the core list.
grep -qx 'font=Noto Sans,10,-1,5,50,0,0,0,0,0' \
	config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals UI font is not Noto Sans"
grep -qx 'fixed=Noto Sans Mono,10,-1,5,50,0,0,0,0,0' \
	config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals fixed font is not Noto Sans Mono"
for fam in 'Noto Sans' 'Noto Sans Arabic' 'Noto Sans Mono' \
	'Noto Naskh Arabic'; do
	grep -q "<family>$fam</family>" \
		config/includes.chroot/etc/fonts/conf.d/60-dhb-fonts.conf \
		|| fail "fontconfig defaults missing $fam"
done
grep -qx 'fonts-noto' config/package-lists/dhb-core.list.chroot \
	|| fail "fonts-noto missing from core (Noto Sans/Arabic/Mono)"
grep -qx 'DefaultProfile=DHB.profile' \
	config/includes.chroot/etc/xdg/konsolerc \
	|| fail "Konsole default profile is not DHB.profile"
if command -v python3 >/dev/null 2>&1; then
python3 - <<'PYEOF'
import json, re, sys
pol = json.load(open(
    "config/includes.chroot/etc/firefox/policies/policies.json"))
assert pol["policies"]["Homepage"]["Locked"] is False
data = json.load(open("welcome/bundles.json", encoding="utf-8"))
for b in data["bundles"]:
    for key in ("name", "name_ar", "tagline", "tagline_ar",
                "description", "description_ar"):
        if not b.get(key):
            sys.exit(f"CHECK FAILED: bundle {b['id']} missing {key}")
    if not isinstance(b.get("size_mb_estimate"), int) \
            or b["size_mb_estimate"] <= 0:
        sys.exit(f"CHECK FAILED: bundle {b['id']} bad size estimate")
    for pkg in b.get("apt", []):
        if not re.fullmatch(r"[a-z0-9][a-z0-9+.\-]*(:[a-z0-9]+)?", pkg):
            sys.exit(f"CHECK FAILED: bad package name {pkg!r}")
print("welcome bundles EN/AR + sizes + firefox policies: ok")
PYEOF
fi

# Phase D/E: signed APT repo wiring. Hosting + archive key are live
# (GitHub Pages), so sources ship enabled at the real URI; no
# private key material may ever be in the tree.
sh -n scripts/apt-repo.sh
sh -n scripts/make-signing-key.sh
sh -n scripts/test-apt-repo.sh
sh -n scripts/bump-dhb-package.sh
dhb_sources=config/includes.chroot/etc/apt/sources.list.d/dhb.sources
grep -qx 'Enabled: yes' "$dhb_sources" \
	|| fail "dhb.sources must ship enabled (hosting is live)"
grep -qx 'URIs: https://dhb.eddahby.dev/apt/' "$dhb_sources" \
	|| fail "dhb.sources URI is not the live Pages apt repo"
grep -qx 'Signed-By: /usr/share/keyrings/dhb-archive-keyring.asc' "$dhb_sources" \
	|| fail "dhb.sources does not pin the dhb archive keyring"
grep -q 'dhb.sources etc/apt/sources.list.d/' \
	packaging/dhb-defaults/debian/dhb-defaults.install \
	|| fail "dhb-defaults does not ship dhb.sources"
grep -q 'DHB_APT_KEY_ID' scripts/apt-repo.sh \
	|| fail "apt-repo.sh lost its signing-key requirement"
if grep -rqs 'BEGIN PGP PRIVATE KEY' packaging config; then
	fail "private key material in the repo tree"
fi
# If the public keyring has landed (key ceremony done), it must be
# wired into dhb-defaults and actually be a public key.
if [ -f packaging/dhb-defaults/dhb-archive-keyring.asc ]; then
	grep -q 'dhb-archive-keyring.asc usr/share/keyrings/' \
		packaging/dhb-defaults/debian/dhb-defaults.install \
		|| fail "public keyring present but not in dhb-defaults.install"
	grep -q 'BEGIN PGP PUBLIC KEY' \
		packaging/dhb-defaults/dhb-archive-keyring.asc \
		|| fail "dhb-archive-keyring.asc is not a public key"
	# dhb.sources is enabled in the live-build chroot, so apt parses
	# Signed-By during the ISO build: the keyring must also exist in
	# includes.chroot, not only inside the dhb-defaults .deb (run #5
	# failed exactly here). Both copies must stay identical.
	[ -f config/includes.chroot/usr/share/keyrings/dhb-archive-keyring.asc ] \
		|| fail "keyring missing from includes.chroot (chroot apt will fail)"
	cmp -s packaging/dhb-defaults/dhb-archive-keyring.asc \
		config/includes.chroot/usr/share/keyrings/dhb-archive-keyring.asc \
		|| fail "includes.chroot keyring differs from packaging keyring"
fi


# VM feedback batch 2026-12-18 (v0.1.0-alpha screenshots):
# installer buttons blank (ViewManager is io.calamares.ui, not
# .core), "Debian Live user" fullname, oversized panels, dead
# example.invalid URLs, plasmoid toolTipMainText on the wrong
# object, stock syslinux colors.
grep -qx 'import io.calamares.ui 1.0' \
	config/includes.chroot/etc/calamares/branding/dhb/calamares-navigation.qml \
	|| fail "calamares navigation missing io.calamares.ui import (blank buttons)"
grep -q 'user-fullname="DHB-OS Live"' auto/config \
	|| fail "live user fullname is not DHB-OS Live"
if grep -rqs 'example\.invalid/dhb-os' config packaging \
		--exclude=changelog; then
	fail "example.invalid URL still ships in config/packaging"
fi
if grep -qs 'Plasmoid\.toolTipMainText' \
	config/includes.chroot/usr/share/plasma/plasmoids/me.eddahby.dhb.control/contents/ui/main.qml; then
	fail "plasmoid toolTipMainText on Plasmoid object (Plasma 6 error)"
fi
grep -qx 'thickness=36' config/includes.chroot/etc/xdg/plasmashellrc \
	|| fail "top bar thickness is not 36"
grep -qx 'thickness=56' config/includes.chroot/etc/xdg/plasmashellrc \
	|| fail "dock thickness is not 56"
cmp -s config/includes.chroot/etc/xdg/plasmashellrc \
	config/includes.chroot/etc/skel/.config/plasmashellrc \
	|| fail "plasmashellrc seeds differ (xdg vs skel)"
grep -q 'menu color sel .*#a6192e' \
	config/hooks/normal/0200-dhb-boot-menu.hook.binary \
	|| fail "syslinux graphite menu colors missing from boot hook"

# Major round 2026-12-18 (panel behavior + identity):
# dock dodges maximized/fullscreen windows, adaptive opacity,
# DHB Graphite scheme shipped + referenced, titlebar kept on
# maximized windows (borderless removed the window buttons).
grep -qx 'panelVisibility=2' config/includes.chroot/etc/xdg/plasmashellrc \
	|| fail "dock panelVisibility is not 2 (dodge windows)"
[ "$(grep -cx 'panelOpacity=0' config/includes.chroot/etc/xdg/plasmashellrc)" = 2 ] \
	|| fail "panelOpacity=0 (adaptive) missing on a panel"
[ -f config/includes.chroot/usr/share/color-schemes/DHBGraphite.colors ] \
	|| fail "DHBGraphite color scheme file missing"
grep -qx 'ColorScheme=DHBGraphite' config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals does not reference DHBGraphite scheme"
grep -qx 'BorderlessMaximizedWindows=false' config/includes.chroot/etc/xdg/kwinrc \
	|| fail "kwinrc must keep titlebar on maximized windows (buttons + drag) until top-bar window controls exist"

# WhiteSur-dark look (his Arch): icons, Plasma style, Aurorae,
# Kvantum dark, SDDM, blur. Themes fetched pinned at build time.
grep -qx 'Theme=WhiteSur-dark' config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals icon theme is not WhiteSur-dark"
grep -qx 'widgetStyle=kvantum' config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals widgetStyle is not kvantum"
grep -qx 'LookAndFeelPackage=me.eddahby.dhb' \
	config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals LookAndFeel is not the DHB global theme"
grep -qx 'name=WhiteSur-dark' config/includes.chroot/etc/xdg/plasmarc \
	|| fail "plasmarc theme is not WhiteSur-dark"
grep -qx 'theme=WhiteSurDark' config/includes.chroot/etc/xdg/Kvantum/kvantum.kvconfig \
	|| fail "Kvantum theme is not WhiteSurDark"
grep -qx 'oxygen-sounds' config/package-lists/dhb-core.list.chroot \
	|| fail "oxygen-sounds missing from core list"
grep -A1 '^\[Sounds\]' config/includes.chroot/etc/xdg/kdeglobals | grep -qx 'Theme=oxygen' \
	|| fail "sound theme is not oxygen"
grep -qx 'bibata-cursor-theme' config/package-lists/dhb-core.list.chroot \
	|| fail "bibata-cursor-theme missing from core list"
grep -qx 'cursorTheme=Bibata-Modern-Ice' config/includes.chroot/etc/xdg/kcminputrc \
	|| fail "cursor theme is not Bibata-Modern-Ice"
grep -qx 'CursorTheme=Bibata-Modern-Ice' config/includes.chroot/etc/sddm.conf.d/dhb.conf \
	|| fail "SDDM cursor is not Bibata-Modern-Ice"
grep -qx 'qt6-style-kvantum' config/package-lists/dhb-core.list.chroot \
	|| fail "qt6-style-kvantum missing from core list"
grep -qx 'blurEnabled=true' config/includes.chroot/etc/xdg/kwinrc \
	|| fail "KWin blur effect not enabled"
grep -qx 'theme=__aurorae__svg__DHB-dark' config/includes.chroot/etc/xdg/kwinrc \
	|| fail "Aurorae decoration is not DHB-dark"
grep -qx 'Current=WhiteSur-dark' config/includes.chroot/etc/sddm.conf.d/dhb.conf \
	|| fail "SDDM theme is not WhiteSur-dark"
[ -f scripts/fetch-whitesur.sh ] || fail "fetch-whitesur.sh missing"
grep -q 'WhiteSur-icon-theme' scripts/fetch-whitesur.sh \
	|| fail "fetch-whitesur.sh does not fetch icon theme"
grep -q 'fetch-whitesur' build.sh || fail "build.sh does not fetch WhiteSur"
grep -q 'build-dhb-packages.sh config/packages.chroot' build.sh \
	|| fail "build.sh does not install dhb packages into the image (APT updates would upgrade nothing)"
grep -q 'kglobalshortcutsrc' packaging/dhb-defaults/debian/dhb-defaults.install \
	|| fail "kglobalshortcutsrc not packaged in dhb-defaults (shortcut seed cannot update via APT)"
grep -q '^activate widget 9=Meta' config/includes.chroot/etc/xdg/kglobalshortcutsrc \
	|| fail "Meta key not bound to dock dashboard (activate widget 9) in shortcut seed"
grep -q '^activate application launcher=none' config/includes.chroot/etc/xdg/kglobalshortcutsrc \
	|| fail "default launcher shortcut not unbound (Win key would open top-bar Kickoff)"
grep -qx 'LookAndFeelPackage=me.eddahby.dhb' config/includes.chroot/etc/xdg/kdeglobals \
	|| fail "kdeglobals does not select the DHB global theme"
[ -f config/includes.chroot/usr/share/plasma/look-and-feel/me.eddahby.dhb/metadata.json ] \
	|| fail "DHB look-and-feel metadata missing"
[ -f config/includes.chroot/usr/share/plasma/look-and-feel/me.eddahby.dhb/contents/defaults ] \
	|| fail "DHB look-and-feel defaults missing"
for f in kdeglobals kwinrc plasmarc kcminputrc dolphinrc konsolerc katerc kscreenlockerrc; do
	cmp -s "config/includes.chroot/etc/xdg/$f" "config/includes.chroot/etc/skel/.config/$f" \
		|| fail "skel $f differs from xdg (first login would not get the designed look)"
done
grep -q 'plasma-apply-lookandfeel -a me.eddahby.dhb' \
	config/includes.chroot/usr/local/bin/dhb-apply-wallpaper \
	|| fail "first-login script does not apply the DHB look"
grep -q 'b0142f7f0a7c5e29dc4c75043087e9ced471bb0ffad1d97e55dcfb228748b7cd' \
	scripts/fetch-default-wallpaper.sh \
	|| fail "default wallpaper fetch lost its sha256 pin"
grep -q 'fetch-default-wallpaper' build.sh \
	|| fail "build.sh does not fetch the default wallpaper"
grep -q 'fetch-default-wallpaper' scripts/build-dhb-packages.sh \
	|| fail "package build does not fetch the default wallpaper"
grep -qx 'fastfetch' config/package-lists/dhb-core.list.chroot \
	|| fail "fastfetch not in core list"
grep -q 'falcon-ascii.txt' config/includes.chroot/etc/xdg/fastfetch/config.jsonc \
	|| fail "fastfetch config does not use the falcon logo (Debian swirl leak)"
[ -s branding/falcon-ascii.txt ] || fail "falcon ascii logo missing"
grep -qx 'theme=__aurorae__svg__DHB-dark' config/includes.chroot/etc/xdg/kwinrc \
	|| fail "kwinrc decoration is not DHB-dark"
[ -s config/includes.chroot/usr/share/aurorae/themes/DHB-dark/metadata.desktop ] \
	|| fail "DHB decoration metadata.desktop missing (theme invisible in Settings)"
grep -q "WhiteSur-dark/WhiteSur-darkrc" scripts/fetch-whitesur.sh \
	|| fail "fetch-whitesur does not install WhiteSur button SVGs (Breeze fallback)"
grep -q 'fetch-whitesur' scripts/build-dhb-packages.sh \
	|| fail "dhb-branding build does not fetch WhiteSur"
grep -q 'sddm/themes/WhiteSur-dark/' scripts/fetch-whitesur.sh \
	|| fail "fetch-whitesur.sh does not rewrite SDDM icon paths to WhiteSur-dark (power buttons lose icons)"

# Installer audit 2026-12-18: LUKS chain + live-user removal must
# stay in the exec sequence (mirrors calamares-settings-debian;
# without it encrypted installs cannot unlock root), English is
# the default everywhere, Arabic selectable not preselected.
settings_conf=config/includes.chroot/etc/calamares/settings.conf
for mod in removeuser grubcfg luksbootkeyfile initramfscfg initramfs; do
	grep -qx "      - $mod" "$settings_conf" \
		|| fail "Calamares exec sequence missing $mod (LUKS/live-user chain)"
done
grep -qx 'username: dhb' \
	config/includes.chroot/etc/calamares/modules/removeuser.conf \
	|| fail "removeuser does not target the live user dhb"
grep -qx 'luksGeneration: luks1' \
	config/includes.chroot/etc/calamares/modules/partition.conf \
	|| fail "LUKS generation not pinned to luks1 (GRUB cannot unlock LUKS2/Argon2id)"
grep -qx 'disable-cancel-during-exec: true' "$settings_conf" \
	|| fail "installer cancel during exec must stay disabled"
welcome_conf=config/includes.chroot/etc/calamares/modules/welcome.conf
grep -qx '  style: "none"' "$welcome_conf" \
	|| fail "welcome GeoIP must stay off (English default, no Arabic preselect)"
grep -qx 'region: "America"' \
	config/includes.chroot/etc/calamares/modules/locale.conf \
	|| fail "locale default region is not America (en_US default)"
grep -qx 'zone: "New_York"' \
	config/includes.chroot/etc/calamares/modules/locale.conf \
	|| fail "locale default zone is not New_York (en_US default)"
grep -qx 'guessLayout: true' \
	config/includes.chroot/etc/calamares/modules/keyboard.conf \
	|| fail "keyboard guessLayout off (en_US must guess US layout)"
grep -qx 'LANG="en_US.UTF-8"' config/includes.chroot/etc/default/locale \
	|| fail "default locale is not en_US.UTF-8"
grep -qx 'LANG=en_US.UTF-8' config/includes.chroot/etc/locale.conf \
	|| fail "systemd locale.conf default is not en_US.UTF-8"
grep -qx 'XKBLAYOUT="us,ara"' config/includes.chroot/etc/default/keyboard \
	|| fail "default keyboard is not us first, ara second"
grep -qx 'LayoutList=us,ara' config/includes.chroot/etc/xdg/kxkbrc \
	|| fail "KDE keyboard default is not us first, ara second"
grep -q 'locale-gen en_US.UTF-8 ar_MA.UTF-8' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "hook does not pre-generate en_US + ar_MA locales"
grep -q 'LayoutMirroring.enabled' \
	config/includes.chroot/etc/calamares/branding/dhb/show.qml \
	|| fail "slideshow lost RTL mirroring"


# Performance defaults audit 2026-12-18 (docs/PACKAGE-POLICY.md):
# Baloo off in BOTH seeds, Akonadi nowhere, systemd stop timeout
# 30s, zram explicit in core + config + sysctl pairing, and the
# dhb-defaults package ships every default so updates reach
# installed systems.
cmp -s config/includes.chroot/etc/xdg/baloofilerc \
	config/includes.chroot/etc/skel/.config/baloofilerc \
	|| fail "baloofilerc seeds differ (xdg vs skel)"
grep -qx 'Indexing-Enabled=false' \
	config/includes.chroot/etc/xdg/baloofilerc \
	|| fail "Baloo indexing not disabled in xdg seed"
grep -qx 'Indexing-Enabled=false' \
	config/includes.chroot/etc/skel/.config/baloofilerc \
	|| fail "Baloo indexing not disabled in skel seed"
if grep -qi '^akonadi' config/package-lists/dhb-core.list.chroot \
		config/package-lists/dhb-live.list.chroot; then
	fail "akonadi package in a package list (KDE PIM is not core)"
fi
if grep -qi 'akonadi' welcome/bundles.json \
		config/includes.chroot/usr/share/dhb-welcome/bundles.json; then
	fail "akonadi in Welcome bundles (KDE PIM is not core)"
fi
grep -qx 'DefaultTimeoutStopSec=30s' \
	config/includes.chroot/etc/systemd/system.conf.d/10-dhb-timeouts.conf \
	|| fail "system manager stop timeout is not 30s"
grep -qx 'DefaultTimeoutStopSec=30s' \
	config/includes.chroot/etc/systemd/user.conf.d/10-dhb-timeouts.conf \
	|| fail "user manager stop timeout is not 30s"
grep -qx 'systemd-zram-generator' \
	config/package-lists/dhb-core.list.chroot \
	|| fail "systemd-zram-generator missing from core list"
grep -qx 'zram-size = min(ram / 2, 4096)' \
	config/includes.chroot/etc/systemd/zram-generator.conf \
	|| fail "zram size is not min(ram / 2, 4096)"
grep -qx 'swap-priority = 100' \
	config/includes.chroot/etc/systemd/zram-generator.conf \
	|| fail "zram swap priority is not 100 (ahead of swap file)"
grep -qx 'vm.swappiness = 100' \
	config/includes.chroot/etc/sysctl.d/10-dhb-zram.conf \
	|| fail "vm.swappiness pairing missing"
grep -qx 'vm.page-cluster = 0' \
	config/includes.chroot/etc/sysctl.d/10-dhb-zram.conf \
	|| fail "vm.page-cluster pairing missing"
for f in etc/xdg/baloofilerc \
		etc/systemd/system.conf.d/10-dhb-timeouts.conf \
		etc/systemd/user.conf.d/10-dhb-timeouts.conf \
		etc/systemd/zram-generator.conf \
		etc/sysctl.d/10-dhb-zram.conf; do
	grep -q "^config/includes.chroot/$f " \
		packaging/dhb-defaults/debian/dhb-defaults.install \
		|| fail "dhb-defaults does not ship $f"
done
grep -qx 'Recommends: systemd-zram-generator' \
	packaging/dhb-defaults/debian/control \
	|| fail "dhb-defaults does not recommend systemd-zram-generator"
grep -q 'docs/VM-CHECKLIST.md' docs/PACKAGE-POLICY.md \
	|| fail "PACKAGE-POLICY does not point at VM-CHECKLIST"

[ -s config/includes.chroot/usr/share/plasma/look-and-feel/me.eddahby.dhb/contents/splash/Splash.qml ] \
	|| fail "DHB splash Splash.qml missing (stock KDE splash would show)"
grep -qx 'Theme=me.eddahby.dhb' config/includes.chroot/etc/xdg/ksplashrc \
	|| fail "ksplashrc does not select DHB splash"
cmp -s config/includes.chroot/etc/xdg/ksplashrc \
	config/includes.chroot/etc/skel/.config/ksplashrc \
	|| fail "ksplashrc seeds differ between xdg and skel"
grep -q 'kglobalshortcutsrc' config/includes.chroot/usr/local/bin/dhb-apply-wallpaper \
	|| fail "first-login script does not seed Super-key binding"

# --- 2026-12-22 Super root cause + Plymouth/snapshot gates -------
# Widget shortcut is authoritative in appletsrc [Shortcuts]
# global=; kglobalshortcutsrc-only seed was clobbered each login
# and Meta stayed dead. Seed must carry it on kickerdash applet 9,
# dhb-launcher repair must ship + autostart for drifted accounts.
grep -A1 '^\[Containments\]\[3\]\[Applets\]\[9\]\[Shortcuts\]$' \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	| grep -qx 'global=Meta,Alt+F1' \
	|| fail "kickerdash seed lost [Shortcuts] global=Meta,Alt+F1 (Super dead again)"
sh -n config/includes.chroot/usr/local/bin/dhb-launcher
sh -n config/includes.chroot/usr/local/bin/dhb-plymouth
grep -q 'usr/local/bin/dhb-launcher' \
	packaging/dhb-defaults/debian/dhb-defaults.install \
	|| fail "dhb-launcher not packaged in dhb-defaults"
grep -q 'dhb-super-repair.desktop' \
	packaging/dhb-defaults/debian/dhb-defaults.install \
	|| fail "Super repair autostart not packaged in dhb-defaults"
grep -qx 'Exec=/usr/local/bin/dhb-launcher repair' \
	config/includes.chroot/etc/xdg/autostart/dhb-super-repair.desktop \
	|| fail "Super repair autostart Exec wrong"
grep -q 'chmod +x /usr/local/bin/dhb-launcher' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "hook does not chmod dhb-launcher"
sh scripts/test-super-repair.sh >/dev/null \
	|| fail "super-repair fixture test failed"
# Plymouth falcon: prepared, DISABLED. Hook keeps spinner, script
# keeps LUKS callbacks, logo generated (never committed/enabled).
grep -q 'plymouth-set-default-theme spinner' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	|| fail "hook no longer selects spinner (Plymouth gate bypassed)"
if grep -q 'plymouth-set-default-theme -R dhb\|plymouth-set-default-theme dhb' \
	config/hooks/normal/0100-dhb-defaults.hook.chroot \
	packaging/dhb-branding/debian/postinst \
	packaging/dhb-defaults/debian/postinst; then
	fail "Plymouth falcon enabled by build/postinst (gate: docs/PLYMOUTH.md)"
fi
for cb in SetDisplayPasswordFunction SetDisplayQuestionFunction \
		SetDisplayNormalFunction SetMessageFunction; do
	grep -q "$cb" \
		config/includes.chroot/usr/share/plymouth/themes/dhb/dhb.script \
		|| fail "Plymouth script lost $cb (blind LUKS prompt)"
done
grep -q 'plymouth/themes/dhb/logo.png' packaging/dhb-branding/debian/postinst \
	|| fail "dhb-branding postinst does not generate Plymouth logo"
grep -q 'usr/local/bin/dhb-plymouth' \
	packaging/dhb-branding/debian/dhb-branding.install \
	|| fail "dhb-plymouth not packaged in dhb-branding"
[ -f docs/PLYMOUTH.md ] || fail "docs/PLYMOUTH.md missing"
# Snapshots: design only. No blind enable: ext4 stays default,
# snapper stays out of core, no mount.conf override ships.
[ -f docs/SNAPSHOTS.md ] || fail "docs/SNAPSHOTS.md missing"
grep -qx 'defaultFileSystemType: ext4' \
	config/includes.chroot/etc/calamares/modules/partition.conf \
	|| fail "partition default changed without snapshot gate (docs/SNAPSHOTS.md)"
if grep -qx 'snapper' config/package-lists/dhb-core.list.chroot; then
	fail "snapper in core without snapshot gate (docs/SNAPSHOTS.md)"
fi
[ ! -f config/includes.chroot/etc/calamares/modules/mount.conf ] \
	|| fail "mount.conf override shipped without snapshot gate (docs/SNAPSHOTS.md)"

echo "DHB-OS scaffold check: PASS"

# --- 2026-12-18 pre-build audit -------------------------------------------
for pkg in gstreamer1.0-plugins-good gstreamer1.0-libav \
		gstreamer1.0-plugins-ugly ufw apparmor apparmor-profiles \
		power-profiles-daemon; do
	grep -qx "$pkg" config/package-lists/dhb-core.list.chroot \
		|| fail "$pkg missing from core (pre-build audit)"
done
if grep -qx 'tlp' config/package-lists/dhb-core.list.chroot; then
	fail "tlp must not ship with power-profiles-daemon"
fi
grep -q 'ENABLED=yes' config/includes.chroot/etc/ufw/ufw.conf \
	|| fail "ufw not enabled by default"
grep -q 'Url=https://dl.flathub.org/repo/' \
	config/includes.chroot/etc/flatpak/remotes.d/flathub.flatpakrepo \
	|| fail "Flathub system remote missing"
grep -q 'zoomEnabled=true' config/includes.chroot/etc/xdg/kwinrc \
	|| fail "KWin zoom magnifier not enabled"
test -f config/includes.chroot/usr/share/color-schemes/DHBHighContrast.colors \
	|| fail "DHB High Contrast scheme missing"
grep -q '"id": "accessibility"' welcome/bundles.json \
	|| fail "accessibility bundle missing"
cmp -s welcome/bundles.json \
	config/includes.chroot/usr/share/dhb-welcome/bundles.json \
	|| fail "bundles.json copies differ"

# --- 2026-12-19 conffile guard -------------------------------------------
# Every /etc file a dhb package ships becomes a conffile; if the
# overlay also ships that path with different bytes, dpkg prompts
# interactively in the chroot and the ISO build dies (v0.1.2).
# Package /etc sources must BE the overlay files.
for install in packaging/*/debian/*.install; do
	while read -r src dest; do
		case "$dest" in
		etc/*|etc)
			case "$src" in
			config/includes.chroot/etc/*) ;;
			*) fail "$install ships /etc file from non-overlay source: $src" ;;
			esac
			;;
		esac
	done < "$install"
done

# --- Part B 2026-12-22: USBGuard opt-in, offline cache, Core/Hyprland docs
# USBGuard bundle exists, warns about keyboard lockout, and Welcome
# explicitly disables the service after install (never blind-enable).
grep -q '"id": "usbguard"' welcome/bundles.json \
	|| fail "usbguard bundle missing"
grep -qi 'block your keyboard' welcome/bundles.json \
	|| fail "usbguard bundle lost its keyboard-lockout warning"
grep -q 'usbguard generate-policy' welcome/bundles.json \
	|| fail "usbguard bundle lost first-policy instructions"
grep -q 'systemctl disable --now usbguard.service' welcome/dhb_welcome.py \
	|| fail "Welcome must leave USBGuard disabled after install"
if grep -q 'systemctl enable.*usbguard' welcome/dhb_welcome.py; then
	fail "Welcome must never enable USBGuard itself"
fi
cmp -s welcome/icons/security.svg \
	config/includes.chroot/usr/share/dhb-welcome/icons/security.svg \
	|| fail "security icon mirror differs"
# Offline bundle cache tool: canonical + installed mirror identical,
# download-only / no-download only, never unauthenticated.
sh -n scripts/dhb-bundle-cache
cmp -s scripts/dhb-bundle-cache \
	config/includes.chroot/usr/local/bin/dhb-bundle-cache \
	|| fail "dhb-bundle-cache mirror differs"
grep -q -- '--download-only' scripts/dhb-bundle-cache \
	|| fail "dhb-bundle-cache lost download-only fetch"
grep -q -- '--no-download' scripts/dhb-bundle-cache \
	|| fail "dhb-bundle-cache lost no-download install"
if grep -q 'apt-get.*--allow-unauthenticated' scripts/dhb-bundle-cache; then
	fail "dhb-bundle-cache must never allow unauthenticated packages"
fi
grep -q '^scripts/dhb-bundle-cache usr/local/bin/' \
	packaging/dhb-welcome/debian/dhb-welcome.install \
	|| fail "dhb-welcome does not ship dhb-bundle-cache"
# Core edition: scope doc exists, site stays honest coming-soon.
[ -f docs/CORE-EDITION.md ] || fail "docs/CORE-EDITION.md missing"
grep -q 'DHB-OS Core' site/download.html \
	|| fail "download page lost the Core edition card"
grep -q 'Not built yet, not downloadable' site/download.html \
	|| fail "Core site copy must stay honest coming-soon"
# Hyprland stays gated on the KDE VM gate + tagged release.
grep -qi 'does \*\*not\*\* package Hyprland' docs/HYPRLAND-EDITION.md \
	|| fail "Hyprland doc lost the trixie packaging fact"
grep -q 'Cheat sheet (concrete' docs/HYPRLAND-EDITION.md \
	|| fail "Hyprland doc lost its concrete cheat-sheet plan"
echo "part B usbguard/offline/core/hyprland: ok"

# --- Task C 2026-12-22: CI/guards audit ---------------------------------
# Exact-string guards the earlier sections only prefix-checked, plus
# the smoke/verify wiring so the in-image assertions cannot be
# dropped silently. Seeds/docs/welcome are read, never edited here.
# Meta binding seed: [Shortcuts] global= on kickerdash applet 9 in
# BOTH panel seeds (xdg asserted above; skel is what new accounts
# actually copy), exact shortcut-mirror lines, _launch unbound so
# neither launcher steals Meta, and all four seeds packaged so APT
# updates can repair installed systems.
for seed in \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	config/includes.chroot/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc; do
	grep -A1 '^\[Containments\]\[3\]\[Applets\]\[9\]\[Shortcuts\]$' \
		"$seed" | grep -qx 'global=Meta,Alt+F1' \
		|| fail "kickerdash [Shortcuts] global=Meta,Alt+F1 missing in $seed"
done
tab=$(printf '\t')
for keys in config/includes.chroot/etc/xdg/kglobalshortcutsrc \
	config/includes.chroot/etc/skel/.config/kglobalshortcutsrc; do
	grep -qx "activate widget 9=Meta${tab}Alt+F1,none,Activate Application Dashboard Widget" \
		"$keys" \
		|| fail "exact Meta dashboard binding missing in $keys"
	grep -qx "activate application launcher=none,Meta${tab}Alt+F1,Activate Application Launcher" \
		"$keys" \
		|| fail "default launcher action not exactly unbound in $keys"
	for plugin in org.kde.plasma.kickerdash org.kde.plasma.kickoff; do
		grep -A1 "^\[$plugin\]\$" "$keys" | grep -qx '_launch=none' \
			|| fail "$plugin _launch not unbound in $keys"
	done
done
for src in \
	'config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc etc/xdg/' \
	'config/includes.chroot/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc etc/skel/.config/' \
	'config/includes.chroot/etc/xdg/kglobalshortcutsrc etc/xdg/' \
	'config/includes.chroot/etc/skel/.config/kglobalshortcutsrc etc/skel/.config/'; do
	grep -qxF "$src" packaging/dhb-defaults/debian/dhb-defaults.install \
		|| fail "dhb-defaults does not ship seed: $src"
done
# Dock Settings id on every surface that pins it (dock launchers,
# Kickoff favorites, dashboard favoriteApps), never the nonexistent
# org.kde.systemsettings.desktop, in either seed; the dhb-defaults
# migration for already-installed accounts stays exact.
for seed in \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	config/includes.chroot/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc; do
	for key in launchers favorites favoriteApps; do
		grep -q "^$key=.*applications:systemsettings\\.desktop" "$seed" \
			|| fail "$key missing systemsettings.desktop in $seed"
	done
	if grep -q 'org\.kde\.systemsettings\.desktop' "$seed"; then
		fail "nonexistent org.kde.systemsettings.desktop pinned in $seed"
	fi
done
grep -qx 'systemsettings' config/package-lists/dhb-core.list.chroot \
	|| fail "systemsettings package missing from core (dock id would dangle)"
grep -qF "sed -i 's/applications:org\\.kde\\.systemsettings\\.desktop/applications:systemsettings.desktop/g'" \
	packaging/dhb-defaults/debian/postinst \
	|| fail "dhb-defaults postinst lost exact dock Settings id migration"
# GRUB DHB-OS on every identity surface: EFI entry, installer entry
# name, theme title in both copies, timeout/os-prober, splash
# cmdline, and the grub.d drop-in packaged for APT updates.
grep -qx 'efiBootloaderId: "DHB-OS"' \
	config/includes.chroot/etc/calamares/modules/bootloader.conf \
	|| fail "EFI bootloader id is not DHB-OS"
grep -qx '  bootloaderEntryName: "DHB-OS"' \
	config/includes.chroot/etc/calamares/branding/dhb/branding.desc \
	|| fail "installer bootloader entry name is not DHB-OS"
for theme in config/includes.binary/boot/grub/themes/dhb/theme.txt \
	config/includes.chroot/usr/share/grub/themes/dhb/theme.txt; do
	grep -qx 'title-text: "DHB-OS"' "$theme" \
		|| fail "GRUB theme title is not DHB-OS in $theme"
done
grep -qx 'GRUB_TIMEOUT=5' \
	config/includes.chroot/etc/default/grub.d/10-dhb.cfg \
	|| fail "GRUB_TIMEOUT is not 5"
grep -qx 'GRUB_DISABLE_OS_PROBER=false' \
	config/includes.chroot/etc/default/grub.d/10-dhb.cfg \
	|| fail "os-prober disabled in GRUB defaults (dual-boot entries vanish)"
grep -qx 'GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"' \
	config/includes.chroot/etc/default/grub \
	|| fail "GRUB cmdline lost quiet splash"
grep -qxF 'config/includes.chroot/etc/default/grub.d/10-dhb.cfg etc/default/grub.d/' \
	packaging/dhb-defaults/debian/dhb-defaults.install \
	|| fail "dhb-defaults does not ship the GRUB drop-in"
# Plymouth gate: theme descriptor exact, plymouth in core, the only
# enable path is the human-run helper (which refuses blind), its
# disable path returns to spinner, and no shipped config preselects
# Theme=dhb. Hook/postinst non-enablement is asserted above.
grep -qx 'Name=DHB-OS Falcon' \
	config/includes.chroot/usr/share/plymouth/themes/dhb/dhb.plymouth \
	|| fail "Plymouth theme name is not DHB-OS Falcon"
grep -qx 'ModuleName=script' \
	config/includes.chroot/usr/share/plymouth/themes/dhb/dhb.plymouth \
	|| fail "Plymouth theme module is not script"
grep -qx 'ScriptFile=/usr/share/plymouth/themes/dhb/dhb.script' \
	config/includes.chroot/usr/share/plymouth/themes/dhb/dhb.plymouth \
	|| fail "Plymouth ScriptFile path wrong"
grep -qx 'plymouth' config/package-lists/dhb-core.list.chroot \
	|| fail "plymouth missing from core list"
grep -q 'plymouth-set-default-theme -R dhb' \
	config/includes.chroot/usr/local/bin/dhb-plymouth \
	|| fail "dhb-plymouth lost its (only) falcon enable path"
grep -q 'plymouth-set-default-theme -R spinner' \
	config/includes.chroot/usr/local/bin/dhb-plymouth \
	|| fail "dhb-plymouth lost its spinner fallback"
grep -q 'refusing' config/includes.chroot/usr/local/bin/dhb-plymouth \
	|| fail "dhb-plymouth lost its refuse-when-incomplete guard"
if grep -rqs '^Theme=dhb$' config/includes.chroot/etc/; then
	fail "shipped config preselects Plymouth Theme=dhb (gate bypassed)"
fi
# Core gate: scope-only until the main KDE VM gate + tagged release.
# The edition switch may recognise DHB_EDITION=core only to REFUSE
# it (never fake a Core ISO from main), no Core package list may
# sit in config/package-lists/ (live-build would fold it into main
# builds), no Core ISO name on the download page, doc keeps saying
# so; main edition keeps To Do in the dock meanwhile.
grep -q 'No Core ISO exists' docs/CORE-EDITION.md \
	|| fail "CORE-EDITION doc no longer says no Core ISO exists"
grep -q 'Gate: Core builds only after' docs/CORE-EDITION.md \
	|| fail "CORE-EDITION doc lost its build gate"
grep -q 'DHB-OS Core is not built yet (scope only)' build.sh \
	|| fail "build.sh lost its DHB_EDITION=core refusal"
grep -q 'Refusing' build.sh \
	|| fail "build.sh Core branch no longer refuses to fake a Core ISO"
for core_list in config/package-lists/*core-edition* \
	config/package-lists/dhb-edition-core*; do
	[ -e "$core_list" ] \
		&& fail "Core package list in live-build path before its gate: $core_list"
done
if grep -q 'dhb-os-core' site/download.html; then
	fail "Core ISO referenced as downloadable before its gate"
fi
grep -q '^launchers=.*applications:com\.eddahby\.todo\.desktop' \
	config/includes.chroot/etc/xdg/plasma-org.kde.plasma.desktop-appletsrc \
	|| fail "main-edition dock lost To Do (Core strip leaked into main)"
# Smoke/verify wiring: in-image seed assertions exist, CI requires
# their marker (not just autologin OK), verify-iso mirrors them.
grep -q 'DHB-SMOKE-SEEDS-OK' \
	config/includes.chroot/usr/local/bin/dhb-smoke-check \
	|| fail "dhb-smoke-check lost DHB-SMOKE-SEEDS-OK marker"
grep -q 'DHB-SMOKE-SEEDS-OK' scripts/ci-smoke-boot.sh \
	|| fail "ci-smoke-boot.sh does not require the seeds marker"
grep -q 'seeds-marker-missing' scripts/ci-smoke-boot.sh \
	|| fail "ci-smoke-boot.sh lost seeds-marker-missing failure"
grep -q 'plymouth.enable=0' scripts/ci-smoke-boot.sh \
	|| fail "ci-smoke-boot.sh lost deliberate plymouth.enable=0"
for needle in 'global=Meta,Alt+F1' 'org.kde.systemsettings.desktop' \
	'efiBootloaderId: "DHB-OS"' 'Theme=dhb' \
	'com.eddahby.todo.desktop'; do
	grep -qF "$needle" scripts/verify-iso.sh \
		|| fail "verify-iso.sh lost Task C assertion: $needle"
done
grep -q 'assert_not_in_squashfs' scripts/verify-iso.sh \
	|| fail "verify-iso.sh lost assert_not_in_squashfs helper"
echo "task C ci/guards audit: ok"
