#!/bin/sh
# Fixture test for dhb-launcher repair (Super key, 2026-12-22).
# Simulates the drifted real account: kickerdash applet 171 (seed
# says 9), stale "activate widget 9" Meta binding, launcher action
# still on Meta/Alt+F1. No D-Bus: DHB_NO_DBUS=1 (files only).
set -eu
cd "$(dirname "$0")/.."
helper=$PWD/config/includes.chroot/usr/local/bin/dhb-launcher
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp XDG_CONFIG_HOME=$tmp/.config DHB_NO_DBUS=1
mkdir -p "$XDG_CONFIG_HOME"
cat > "$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc" <<'FIXTURE'
[Containments][120][Applets][145]
plugin=org.kde.plasma.kickoff

[Containments][121][Applets][171]
plugin=org.kde.plasma.kickerdash

[Containments][121][Applets][171][Configuration][General]
icon=/usr/share/pixmaps/dhb-falcon.png
FIXTURE
printf '[plasmashell]\nactivate application launcher=Meta\tAlt+F1,Meta\tAlt+F1,Activate Application Launcher\nactivate widget 9=Meta\tAlt+F1,none,Activate Application Dashboard Widget\nactivate widget 145=none,none,Activate Application Launcher Widget\n' \
	> "$XDG_CONFIG_HOME/kglobalshortcutsrc"

[ "$(sh "$helper" id)" = "121 171" ] || { echo "FAIL id discovery"; exit 1; }
sh "$helper" repair
grep -A1 '^\[Containments\]\[121\]\[Applets\]\[171\]\[Shortcuts\]$' \
	"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc" \
	| grep -qx 'global=Meta,Alt+F1' \
	|| { echo "FAIL appletsrc Shortcuts global"; exit 1; }
grep -q '^activate widget 171=Meta' "$XDG_CONFIG_HOME/kglobalshortcutsrc" \
	|| { echo "FAIL widget 171 binding"; exit 1; }
grep -q '^activate application launcher=none' \
	"$XDG_CONFIG_HOME/kglobalshortcutsrc" \
	|| { echo "FAIL launcher not unbound"; exit 1; }
grep -q '^activate widget 9=none' "$XDG_CONFIG_HOME/kglobalshortcutsrc" \
	|| { echo "FAIL stale widget 9 not cleared"; exit 1; }
grep -q '^plugin=org.kde.plasma.kickoff$' \
	"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc" \
	|| { echo "FAIL top-bar kickoff lost"; exit 1; }
[ "$(cat "$XDG_CONFIG_HOME/dhb-super-repair-v3")" = "171" ] \
	|| { echo "FAIL marker"; exit 1; }

# User rebinds afterwards: repair must respect it (same applet ID).
sed -i 's/^global=Meta,Alt+F1$/global=Meta+F9/' \
	"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
sh "$helper" repair
grep -qx 'global=Meta+F9' \
	"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc" \
	|| { echo "FAIL user rebind overridden"; exit 1; }

# ID drifts again (dashboard re-added as 200): repair re-runs once.
sed -i 's/\[Applets\]\[171\]/[Applets][200]/g' \
	"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
sh "$helper" repair
grep -A1 '^\[Containments\]\[121\]\[Applets\]\[200\]\[Shortcuts\]$' \
	"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc" \
	| grep -qx 'global=Meta,Alt+F1' \
	|| { echo "FAIL re-drift repair"; exit 1; }

# D-Bus actionId order regression guard (v3 root cause).
grep -q '4 plasmashell "$action" plasmashell "$friendly"' "$helper" \
	|| { echo "FAIL actionId order"; exit 1; }
echo "super-repair fixture: PASS"
