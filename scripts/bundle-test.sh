#!/bin/sh
# DHB-OS bundle test — run in a VM SNAPSHOT (it installs and removes).
# For each bundle in welcome/bundles.json: install apt packages, check a
# launch binary exists, remove, check system still clean.
#   sudo sh bundle-test.sh [bundle-id]
# Without argument: tests all bundles one by one. Snapshot first!
set -u
[ "$(id -u)" = 0 ] || { echo "run with sudo (installs/removes packages)"; exit 1; }
command -v python3 >/dev/null || { echo "python3 required"; exit 1; }
bundles_json="${BUNDLES_JSON:-/usr/share/dhb-welcome/bundles.json}"
[ -f "$bundles_json" ] || bundles_json="welcome/bundles.json"
only="${1:-}"

python3 - "$bundles_json" "$only" <<'PY'
import json, shutil, subprocess, sys
data = json.load(open(sys.argv[1]))
only = sys.argv[2]
# representative launch binary per bundle
binary = {"office": "soffice", "dev": "git", "media": "vlc",
          "creative": "gimp", "gaming": "steam",
          "communication": "thunderbird", "printing": "cupsd",
          "accessibility": "orca", "usbguard": "usbguard"}
results = []
for b in data["bundles"]:
    if only and b["id"] != only:
        continue
    pkgs = b.get("apt", [])
    print(f"== bundle {b['id']}: {pkgs}")
    if b["id"] == "gaming":
        subprocess.run(["dpkg", "--add-architecture", "i386"], check=False)
        subprocess.run(["apt-get", "update"], check=False)
    r = subprocess.run(["apt-get", "install", "-y", "--no-install-recommends"] + pkgs)
    installed = r.returncode == 0
    launched = shutil.which(binary.get(b["id"], "")) is not None
    print(f"   install: {'ok' if installed else 'FAILED'}  binary {binary.get(b['id'])}: {'found' if launched else 'MISSING'}")
    if b.get("flatpak"):
        print(f"   flatpak (manual check): {b['flatpak']}")
    r2 = subprocess.run(["apt-get", "remove", "-y"] + pkgs)
    removed = r2.returncode == 0
    print(f"   remove: {'ok' if removed else 'FAILED'}")
    results.append((b["id"], installed and launched and removed))
print("== bundle results ==")
for bid, ok in results:
    print(f"{'PASS' if ok else 'FAIL'}: {bid}")
sys.exit(0 if all(ok for _, ok in results) else 1)
PY
