#!/bin/sh
# Fetch + assemble WhiteSur-dark (icons + KDE Plasma theme), dark
# variant only, into a usr/share-shaped destination.
#
# Why: WhiteSur is not packaged in Debian trixie. Youness runs
# WhiteSur Dark on Arch; DHB-OS defaults to the same look.
# Upstream is GPL-3.0 (vinceliuice/WhiteSur-icon-theme and
# WhiteSur-kde); license texts are installed alongside the themes.
# Pinned commits, data files only: upstream install scripts are
# never executed, assembly below replicates the dark variant.
#
# Usage: sh scripts/fetch-whitesur.sh <dest-usr-share-dir>
#   ISO build:  config/includes.chroot/usr/share
#   dhb-branding .deb stage: $stage/usr/share
set -eu

dest="${1:?usage: fetch-whitesur.sh <dest-usr-share-dir>}"
mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"

ICON_COMMIT=73d8040da51a9ed74e47c7366e7e9ff437601a5c
KDE_COMMIT=cf4df59ce91004f7ea39358b1b8ff917d5c329f7

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fetch() { # repo commit, rest: paths to extract (data only)
	repo="$1"; commit="$2"; shift 2
	curl -fsSL --retry 3 --retry-delay 5 "https://codeload.github.com/vinceliuice/$repo/tar.gz/$commit" \
		-o "$work/$repo.tar.gz"
	for path in "$@"; do
		tar --no-same-owner --no-same-permissions -xzf "$work/$repo.tar.gz" \
			-C "$work" "$repo-$commit/$path"
	done
}
fetch WhiteSur-icon-theme "$ICON_COMMIT" src links plasma COPYING
fetch WhiteSur-kde "$KDE_COMMIT" plasma aurorae color-schemes sddm Kvantum LICENSE
icons="$work/WhiteSur-icon-theme-$ICON_COMMIT"
kde="$work/WhiteSur-kde-$KDE_COMMIT"

# ---- Icons: WhiteSur-dark only -----------------------------------
theme="$dest/icons/WhiteSur-dark"
rm -rf "$theme"
mkdir -p "$theme/apps" "$theme/categories" "$theme/emblems" \
	"$theme/devices" "$theme/mimes" "$theme/places" "$theme/status"
cp -dR --no-preserve=all "$icons/src/actions" "$theme/"
cp -dR --no-preserve=all "$icons/src/animations" "$icons/src/emotes" \
	"$icons/src/preferences" "$theme/"
for d in 16 22 32 symbolic scalable; do
	cp -dR --no-preserve=all "$icons/src/apps/$d" "$theme/apps/"
done
for d in 22 32 symbolic; do cp -dR --no-preserve=all "$icons/src/categories/$d" "$theme/categories/"; done
for d in 16 22 24 symbolic; do cp -dR --no-preserve=all "$icons/src/emblems/$d" "$theme/emblems/"; done
for d in 16 22 24 32 symbolic scalable; do cp -dR --no-preserve=all "$icons/src/devices/$d" "$theme/devices/"; done
for d in 16 22 scalable symbolic; do cp -dR --no-preserve=all "$icons/src/mimes/$d" "$theme/mimes/"; done
for d in 16 22 24 scalable symbolic; do cp -dR --no-preserve=all "$icons/src/places/$d" "$theme/places/"; done
for d in 16 22 24 32 symbolic; do cp -dR --no-preserve=all "$icons/src/status/$d" "$theme/status/"; done
# KDE Plasma logo instead of Apple logo (upstream -p option).
cp -dR --no-preserve=all "$icons/plasma/." "$theme/"
mv -f "$theme/places/scalable/user-trash-dark.svg" \
	"$theme/places/scalable/user-trash.svg"
mv -f "$theme/places/scalable/user-trash-full-dark.svg" \
	"$theme/places/scalable/user-trash-full.svg"
# Dark variant recolor: near-black glyphs to light silver.
find "$theme" -name '*.svg' -exec sed -i 's/#363636/#dedede/g' {} +
# Alias links (upstream links/ tree, symlinks preserved).
for ctx in actions devices places apps categories emblems mimes status; do
	(cd "$icons/links/$ctx" && tar cf - .) | (cd "$theme/$ctx" && tar --no-same-owner --no-same-permissions -xf -)
done
for ctx in actions animations apps categories devices emotes emblems \
		mimes places preferences status; do
	ln -sfn "$ctx" "$theme/$ctx@2x"
done
cp "$icons/src/index.theme" "$theme/index.theme"
sed -i 's/^Name=.*/Name=WhiteSur-dark/; s/^Inherits=.*/Inherits=breeze-dark,hicolor/' \
	"$theme/index.theme"
rm -f "$theme/icon-theme.cache"

# ---- KDE Plasma theme: dark variant only -------------------------
mkdir -p "$dest/Kvantum/WhiteSurDark"
cp "$kde/Kvantum/WhiteSur/WhiteSurDark.kvconfig" "$kde/Kvantum/WhiteSur/WhiteSurDark.svg" "$dest/Kvantum/WhiteSurDark/"
mkdir -p "$dest/plasma/desktoptheme" "$dest/plasma/look-and-feel" \
	"$dest/color-schemes" "$dest/aurorae/themes" "$dest/sddm/themes"
rm -rf "$dest/plasma/desktoptheme/WhiteSur-dark" \
	"$dest/plasma/look-and-feel/com.github.vinceliuice.WhiteSur-dark" \
	"$dest/aurorae/themes/WhiteSur-dark" \
	"$dest/sddm/themes/WhiteSur-dark"
cp -dR --no-preserve=all "$kde/plasma/desktoptheme/WhiteSur-dark" "$dest/plasma/desktoptheme/"
cp -dR --no-preserve=all "$kde/plasma/look-and-feel/com.github.vinceliuice.WhiteSur-dark" \
	"$dest/plasma/look-and-feel/"
cp "$kde/color-schemes/WhiteSurDark.colors" "$dest/color-schemes/"
cp -dR --no-preserve=all "$kde/aurorae/main/WhiteSur-dark" "$dest/aurorae/themes/"
# Replicate upstream install_aurorae() exactly (VM loop 2026-12-19:
# KWin log "Couldn't find QML Decoration" because we placed the rc
# beside the theme dir; aurorae.cpp only accepts the SVG theme when
# aurorae/themes/<name>/<name>rc exists INSIDE the theme dir).
# Buttons come from aurorae/common/assets-dark/, metadata from
# aurorae/ root with the theme name substituted.
cp "$kde/aurorae/common/assets-dark/"*.svg "$dest/aurorae/themes/WhiteSur-dark/"
cp "$kde/aurorae/metadata.desktop" "$kde/aurorae/metadata.json" \
	"$dest/aurorae/themes/WhiteSur-dark/"
cp "$kde/aurorae/main/WhiteSur-darkrc" \
	"$dest/aurorae/themes/WhiteSur-dark/WhiteSur-darkrc"
sed -i 's/WhiteSur/WhiteSur-dark/g' \
	"$dest/aurorae/themes/WhiteSur-dark/metadata.desktop" \
	"$dest/aurorae/themes/WhiteSur-dark/metadata.json"
# DHB-dark: same frame + buttons, our rc/metadata from the overlay
# (packaged by dhb-branding.install / ISO overlay).
mkdir -p "$dest/aurorae/themes/DHB-dark"
cp "$kde/aurorae/common/assets-dark/"*.svg "$dest/aurorae/themes/DHB-dark/"
cp "$dest/aurorae/themes/WhiteSur-dark/decoration.svg" \
	"$dest/aurorae/themes/DHB-dark/decoration.svg"
# DHB rc = WhiteSur rc verbatim: our trimmed rc lacked the
# Padding* shadow values, leaving buttons floating above the
# window (VM screenshot 2026-12-19).
cp "$kde/aurorae/main/WhiteSur-darkrc" \
	"$dest/aurorae/themes/DHB-dark/DHB-darkrc"
cp -dR --no-preserve=all "$kde/sddm/WhiteSur-6.2" "$dest/sddm/themes/WhiteSur-dark"
# Upstream Main.qml hardcodes /usr/share/sddm/themes/WhiteSur/assets/
# for the suspend/restart/shutdown/switch icons; we install the theme
# as WhiteSur-dark, so rewrite the paths or those buttons render
# icon-less (VM report 2026-12-19).
find "$dest/sddm/themes/WhiteSur-dark" -name '*.qml' -exec \
	sed -i 's|/usr/share/sddm/themes/WhiteSur/|/usr/share/sddm/themes/WhiteSur-dark/|g' {} +
if grep -rq '/usr/share/sddm/themes/WhiteSur/' "$dest/sddm/themes/WhiteSur-dark"; then
	echo "FAIL: SDDM theme still references unrenamed WhiteSur path" >&2
	exit 1
fi
cp "$kde/sddm/images/background-dark.jpeg" \
	"$dest/sddm/themes/WhiteSur-dark/background.jpeg"

# ---- Licenses (GPL-3.0, keep with the themes) --------------------
mkdir -p "$dest/doc/dhb-branding"
cp "$icons/COPYING" "$dest/doc/dhb-branding/WhiteSur-icon-theme-COPYING"
cp "$kde/LICENSE" "$dest/doc/dhb-branding/WhiteSur-kde-LICENSE"
cat > "$dest/doc/dhb-branding/WhiteSur-SOURCE" <<EOF
WhiteSur-dark icons + KDE theme, GPL-3.0, dark variant only.
Upstream: https://github.com/vinceliuice/WhiteSur-icon-theme @ $ICON_COMMIT
Upstream: https://github.com/vinceliuice/WhiteSur-kde @ $KDE_COMMIT
Assembled by scripts/fetch-whitesur.sh (data files only).
EOF

echo "WhiteSur-dark installed into $dest"
du -sh "$theme" "$dest/plasma/desktoptheme/WhiteSur-dark" \
	"$dest/plasma/look-and-feel/com.github.vinceliuice.WhiteSur-dark" \
	"$dest/aurorae/themes/WhiteSur-dark" "$dest/sddm/themes/WhiteSur-dark"
