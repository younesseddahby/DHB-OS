#!/bin/sh
# Version-bump flow for dhb-* packages: prepend a changelog entry.
# Usage: sh scripts/bump-dhb-package.sh <pkg> <new-version> "<change>"
# Example: sh scripts/bump-dhb-package.sh dhb-welcome 0.3.1-1 "Fix bundle sizes"
# Then: build (scripts/build-dhb-packages.sh), publish (CI workflow),
# installed systems get it via apt/Discover. Never reuse a version:
# apt will not reinstall the same version with different contents.
set -eu
cd "$(dirname "$0")/.."
pkg="${1:?usage: bump-dhb-package.sh <pkg> <version> <change>}"
version="${2:?usage: bump-dhb-package.sh <pkg> <version> <change>}"
change="${3:?usage: bump-dhb-package.sh <pkg> <version> <change>}"
changelog="packaging/$pkg/debian/changelog"
[ -f "$changelog" ] || { echo "FAIL: no such package: $pkg" >&2; exit 1; }
current="$(sed -n '1s/.*(\([^)]*\)).*/\1/p' "$changelog")"
if [ "$current" = "$version" ]; then
  echo "FAIL: $pkg is already $version; pick a higher version" >&2; exit 1
fi
date="$(date -u '+%a, %d %b %Y %H:%M:%S +0000')"
tmp="$(mktemp)"
{
  printf '%s (%s) trixie; urgency=medium\n\n  * %s\n\n -- Youness Eddahby <y.eddahby@edu.umi.ac.ma>  %s\n\n' \
    "$pkg" "$version" "$change" "$date"
  cat "$changelog"
} > "$tmp"
mv "$tmp" "$changelog"
echo "bumped $pkg: $current -> $version"
