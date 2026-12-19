#!/bin/sh
# Build the dhb-* .deb packages without debhelper.
#
# Why not dpkg-buildpackage? The packaging/ skeletons are debhelper-style
# (debian/control + .install), but debhelper is not always available
# (minimal containers, this build VM). This script assembles the same
# packages with dpkg-deb directly: binary control stanza from
# packaging/<pkg>/debian/control, version from debian/changelog, files
# from debian/<pkg>.install (paths relative to repo root).
#
# Usage: sh scripts/build-dhb-packages.sh [output-dir]   (default: dist/)
set -eu
umask 022
cd "$(dirname "$0")/.."
out="${1:-dist}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"

for pkg in dhb-welcome dhb-defaults dhb-branding dhb-control; do
	version="$(sed -n '1s/.*(\([^)]*\)).*/\1/p' "packaging/$pkg/debian/changelog")"
	[ -n "$version" ] || { echo "FAIL: no version in $pkg changelog" >&2; exit 1; }
	stage="$(mktemp -d)"
	chmod 755 "$stage"
	mkdir -p "$stage/DEBIAN"; chmod 755 "$stage/DEBIAN"
	# Binary stanza only; drop ${misc:Depends} (debhelper substitution).
	awk 'BEGIN{RS="";FS="\n"} /^Package:/{print}' "packaging/$pkg/debian/control" \
		| sed 's/\${misc:Depends}, //; s/, \${misc:Depends}//' > "$stage/DEBIAN/control"
	# Insert Version + Maintainer (maintainer lives in source stanza).
	maintainer="$(grep '^Maintainer:' "packaging/$pkg/debian/control")"
	sed -i "2i Version: $version\n$maintainer" "$stage/DEBIAN/control"
	grep -q '^Package:' "$stage/DEBIAN/control" || { echo "FAIL: bad control for $pkg" >&2; exit 1; }
	# Copy files per .install (glob support, repo-root relative).
	while read -r src dest; do
		case "$src" in ''|'#'*) continue;; esac
		mkdir -p "$stage/$dest"
		# shellcheck disable=SC2086
		cp $src "$stage/$dest"
	done < "packaging/$pkg/debian/$pkg.install"
	# Maintainer scripts, when the package has them.
	for script in postinst postrm prerm; do
		if [ -f "packaging/$pkg/debian/$script" ]; then
			cp "packaging/$pkg/debian/$script" "$stage/DEBIAN/$script"
		fi
	done
	# Normalize permissions (source tree may carry restrictive modes).
	find "$stage" -type d -exec chmod 755 {} +
	find "$stage" -type f -exec chmod 644 {} +
	if [ -d "$stage/usr/local/bin" ]; then
		chmod 755 "$stage"/usr/local/bin/*
	fi
	for script in postinst postrm prerm; do
		[ -f "$stage/DEBIAN/$script" ] && chmod 755 "$stage/DEBIAN/$script"
	done
	# Conffiles: everything under etc/ is a conffile by policy for dpkg-deb
	# only if listed; generate the list.
	(cd "$stage" && find etc -type f 2>/dev/null | sed 's|^|/|' > DEBIAN/conffiles) || true
	[ -s "$stage/DEBIAN/conffiles" ] || rm -f "$stage/DEBIAN/conffiles"
	if [ "$pkg" = dhb-branding ]; then
		sh scripts/fetch-whitesur.sh "$stage/usr/share"
		# DHB global-theme preview: falcon logo (binary, generated
		# at build time so no binary needs pushing to the repo).
		mkdir -p "$stage/usr/share/plasma/look-and-feel/me.eddahby.dhb/contents/previews"
		cp branding/falcon-logo.png \
			"$stage/usr/share/plasma/look-and-feel/me.eddahby.dhb/contents/previews/preview.png"
		# Default wallpaper everywhere (desktop, login/lock, GRUB
		# via default.jpg postinst symlink, SDDM background).
		sh scripts/fetch-default-wallpaper.sh \
			"$stage/usr/share/wallpapers/dhb"
		cp "$stage/usr/share/wallpapers/dhb/default.jpg" \
			"$stage/usr/share/sddm/themes/WhiteSur-dark/background.jpeg"
		# DHB decoration: WhiteSur frame + our mac-style circle
		# buttons (upstream ships no button SVGs, KWin fell back
		# to old Breeze buttons; VM report 2026-12-19).
		cp "$stage/usr/share/aurorae/themes/WhiteSur-dark/decoration.svg" \
			"$stage/usr/share/aurorae/themes/DHB-dark/decoration.svg"
	fi
	dpkg-deb --root-owner-group --build "$stage" "$out/${pkg}_${version}_all.deb" >/dev/null
	echo "built $out/${pkg}_${version}_all.deb"
	rm -rf "$stage"
done
echo "dhb packages: PASS"
