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
	welcome/bundles.json docs/PLAN.md docs/PACKAGE-POLICY.md; do
	[ -f "$f" ] || fail "missing file: $f"
done

# Shell syntax.
sh -n build.sh
sh -n auto/config
sh -n scripts/check.sh
sh -n config/hooks/normal/0100-dhb-defaults.hook.chroot
bash -n config/includes.chroot/usr/local/bin/dhb-welcome

# Package lists: valid names, no duplicates, no Snap, live packages stay live.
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
for required in ("plasma-desktop", "sddm", "dolphin", "firefox-esr",
                 "plasma-discover", "network-manager", "pipewire"):
    if required not in core:
        sys.exit(f"CHECK FAILED: core package missing: {required}")
for required in ("live-boot", "live-config", "calamares"):
    if required not in live:
        sys.exit(f"CHECK FAILED: live package missing: {required}")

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

echo "DHB-OS scaffold check: PASS"
