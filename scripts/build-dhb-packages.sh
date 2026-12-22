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
	# Kernel postinst hooks must stay executable or run-parts
	# skips them (zzz-dhb-grub-branding shipped 644 and the GRUB
	# "Loading DHB-OS" line silently never applied via APT).
	if [ -d "$stage/etc/kernel/postinst.d" ]; then
		chmod 755 "$stage"/etc/kernel/postinst.d/*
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
	fi
	dpkg-deb --root-owner-group --build "$stage" "$out/${pkg}_${version}_all.deb" >/dev/null
	echo "built $out/${pkg}_${version}_all.deb"
	rm -rf "$stage"
done
# Carry dhb-todo over: it builds only on include_todo runs, but every
# publish rebuilds the flat repo — without this, a site-only publish
# silently drops dhb-todo from the APT repo (2026-12-19).
if ! ls "$out"/dhb-todo_*.deb >/dev/null 2>&1; then
	repo="https://dhb.eddahby.dev/apt"
	stanza="$(curl -fsSL --retry 3 "$repo/Packages" 2>/dev/null \
		| awk 'BEGIN{RS=""} /^Package: dhb-todo\n/{print; exit}' || true)"
	file="$(printf '%s\n' "$stanza" | sed -n 's|^Filename: \./||p')"
	sha="$(printf '%s\n' "$stanza" | sed -n 's|^SHA256: ||p')"
	if [ -n "$file" ] && [ -n "$sha" ]; then
		curl -fsSL --retry 3 "$repo/$file" -o "$out/$file"
		echo "$sha  $out/$file" | sha256sum -c - >/dev/null \
			|| { echo "FAIL: carried dhb-todo sha256 mismatch" >&2; exit 1; }
		echo "carried over $file from live repo"
	else
		echo "WARNING: no dhb-todo in live repo to carry over;" >&2
		echo "run publish-apt once with include_todo=true to reseed" >&2
	fi
fi
echo "dhb packages: PASS"
