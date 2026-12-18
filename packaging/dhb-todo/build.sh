#!/bin/sh
# Build dhb-todo_<version>_amd64.deb from pinned To Do source.
#
# Why not a release .deb? v0.2.0 (2026-12-02) is 34 commits behind
# main and v0.3.0 (2026-12-03) shipped Mac-only, so neither carries
# the Dec 7 + Dec 15 feature rounds. Why not `cargo tauri build
# --bundles deb`? It needs tauri-cli installed, produces updater
# artifacts (createUpdaterArtifacts: true -> signing key required),
# and names the desktop file after the product name. A plain
# `cargo build --release` embeds the frontend the same way; this
# script then assembles the .deb with dpkg-deb, like
# scripts/build-dhb-packages.sh does for the other dhb-* packages.
# No signing key is needed or wanted anywhere in this path.
#
# Usage: sh packaging/dhb-todo/build.sh [output-dir]   (default: dist/)
# Env:   DHB_TODO_WORK   scratch dir (default: mktemp -d; needs ~2 GB,
#                        so do not point it at a small tmpfs)
#        DHB_TODO_SRC    existing ToDo-APP checkout to build instead
#                        of cloning (HEAD must still equal the pin)
#
# Build deps (Debian trixie): git python3 pkg-config build-essential
#   libwebkit2gtk-4.1-dev libjavascriptcoregtk-4.1-dev
#   libsoup-3.0-dev libgtk-3-dev libayatana-appindicator3-dev
#   librsvg2-dev libssl-dev libxdo-dev file
#   + a current stable Rust (rustup; trixie's rustc 1.85 is older
#   than the locked Tauri 2.13 dependency tree expects).
set -eu
umask 022

TODO_REPO="https://github.com/younesseddahby/ToDo-APP.git"
TODO_COMMIT="8775cc9c1e0fb3c8bf41792db7467428cc0517c5"
TODO_UPSTREAM_VERSION="0.3.0"
PKG_VERSION="0.3.0+git20261218.8775cc9-1"

here="$(cd "$(dirname "$0")" && pwd)"
out="${1:-dist}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"

for tool in git cargo python3 dpkg-deb; do
	command -v "$tool" >/dev/null 2>&1 || {
		echo "FAIL: $tool not found (see build deps in this script)" >&2
		exit 1
	}
done

work="${DHB_TODO_WORK:-$(mktemp -d)}"
mkdir -p "$work"
src="${DHB_TODO_SRC:-$work/ToDo-APP}"
if [ -z "${DHB_TODO_SRC:-}" ]; then
	rm -rf "$src"
	git clone --quiet "$TODO_REPO" "$src"
	git -C "$src" checkout --quiet "$TODO_COMMIT"
fi

head="$(git -C "$src" rev-parse HEAD)"
[ "$head" = "$TODO_COMMIT" ] || {
	echo "FAIL: source HEAD $head != pinned $TODO_COMMIT" >&2
	exit 1
}
grep -q "\"version\": \"$TODO_UPSTREAM_VERSION\"" "$src/src-tauri/tauri.conf.json" || {
	echo "FAIL: upstream version is not $TODO_UPSTREAM_VERSION; update the pin" >&2
	exit 1
}
echo "source: ToDo-APP @ $TODO_COMMIT (upstream $TODO_UPSTREAM_VERSION)"

# Disable the in-app updater in the build copy only: on DHB-OS apt
# owns updates, and install_update would try to replace /usr/bin.
# The check is user-triggered (Settings), never automatic, so with
# the plugin inactive it simply reports an error if pressed.
# createUpdaterArtifacts is irrelevant here (no tauri-cli bundling),
# but turn it off too so nobody re-enables signing by accident.
python3 - "$src/src-tauri/tauri.conf.json" <<'PY'
import json, sys
path = sys.argv[1]
cfg = json.load(open(path, encoding="utf-8"))
if cfg["plugins"]["updater"]["active"] or cfg["bundle"]["createUpdaterArtifacts"]:
    cfg["plugins"]["updater"]["active"] = False
    cfg["bundle"]["createUpdaterArtifacts"] = False
    json.dump(cfg, open(path, "w", encoding="utf-8"), indent=2)
PY

# Icons: src-tauri/icons/*.png are not in the upstream repo, but
# tauri::generate_context!() opens icons/32x32.png at compile time
# (verified: the build panics without it), so generate them from
# the upstream SVG before building. rsvg-convert (librsvg2-bin in
# trixie) is the supported rasterizer; ImageMagick is a fallback.
icon_png_dir="$work/icons"
mkdir -p "$icon_png_dir" "$src/src-tauri/icons"
rasterize() { # size output
	if command -v rsvg-convert >/dev/null 2>&1; then
		rsvg-convert -w "$1" -h "$1" "$here/todo-app.svg" -o "$2"
	elif command -v convert >/dev/null 2>&1; then
		convert -background none -resize "${1}x${1}" \
			"$here/todo-app.svg" "$2"
	else
		echo "FAIL: need rsvg-convert (librsvg2-bin) to generate icons" >&2
		exit 1
	fi
}
# Skip existing files so cached CI runs do not touch mtimes and
# force a full todo-app recompile.
[ -f "$src/src-tauri/icons/32x32.png" ] \
	|| rasterize 32 "$src/src-tauri/icons/32x32.png"
[ -f "$src/src-tauri/icons/128x128.png" ] \
	|| rasterize 128 "$src/src-tauri/icons/128x128.png"
[ -f "$src/src-tauri/icons/icon.png" ] \
	|| rasterize 512 "$src/src-tauri/icons/icon.png"
for size in 48 128 256; do
	[ -f "$icon_png_dir/todo-app-$size.png" ] \
		|| rasterize "$size" "$icon_png_dir/todo-app-$size.png"
done
echo "icons: generated src-tauri/icons PNGs + hicolor 48/128/256"

# NOTE: not --locked. The pinned Cargo.lock still says todo-app
# 0.2.0 while Cargo.toml says 0.3.0, so --locked refuses to build.
# Cargo fixes exactly that one line; assert nothing else drifted so
# dependency versions stay the locked ones.
echo "building (cargo build --release, first run takes minutes)..."
cargo build --release --manifest-path "$src/src-tauri/Cargo.toml"
changed="$(git -C "$src" diff --name-only)"
for f in $changed; do
	case "$f" in
	src-tauri/Cargo.lock | src-tauri/tauri.conf.json) ;;
	*)
		echo "FAIL: unexpected source change during build: $f" >&2
		exit 1
		;;
	esac
done
lock_diff="$(git -C "$src" diff -U0 src-tauri/Cargo.lock \
	| grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' || true)"
case "$lock_diff" in
'' | *'version = "0.2.0"'*'version = "0.3.0"'*) ;;
*)
	echo "FAIL: Cargo.lock drifted beyond the todo-app version line:" >&2
	echo "$lock_diff" >&2
	exit 1
	;;
esac

bin="$src/src-tauri/target/release/todo-app"
[ -x "$bin" ] || { echo "FAIL: binary missing: $bin" >&2; exit 1; }

stage="$work/stage"
rm -rf "$stage"
mkdir -p "$stage/DEBIAN" \
	"$stage/usr/bin" \
	"$stage/usr/share/applications" \
	"$stage/usr/share/icons/hicolor/scalable/apps" \
	"$stage/usr/share/doc/dhb-todo"
cp "$bin" "$stage/usr/bin/todo-app"
strip "$stage/usr/bin/todo-app" 2>/dev/null || true
chmod 755 "$stage/usr/bin/todo-app"
cp "$here/com.eddahby.todo.desktop" \
	"$stage/usr/share/applications/com.eddahby.todo.desktop"
cp "$here/todo-app.svg" \
	"$stage/usr/share/icons/hicolor/scalable/apps/todo-app.svg"
for size in 48 128 256; do
	if [ -f "$icon_png_dir/todo-app-$size.png" ]; then
		mkdir -p "$stage/usr/share/icons/hicolor/${size}x${size}/apps"
		cp "$icon_png_dir/todo-app-$size.png" \
			"$stage/usr/share/icons/hicolor/${size}x${size}/apps/todo-app.png"
	fi
done
cp "$here/debian/copyright" "$stage/usr/share/doc/dhb-todo/copyright"
gzip -9cn "$here/debian/changelog" \
	> "$stage/usr/share/doc/dhb-todo/changelog.gz"
find "$stage" -type d -exec chmod 755 {} +
find "$stage/usr/share" -type f -exec chmod 644 {} +

# Binary control stanza from debian/control (same extraction as
# scripts/build-dhb-packages.sh), with Version/Installed-Size added.
awk 'BEGIN{RS="";FS="\n"} /^Package:/{print}' "$here/debian/control" \
	| sed -e 's/^Depends: \${misc:Depends},$/Depends:/' \
		-e 's/\${misc:Depends}, //' -e 's/, \${misc:Depends}//' \
	> "$stage/DEBIAN/control"
if grep -q 'misc:Depends' "$stage/DEBIAN/control"; then
	echo "FAIL: unsubstituted \${misc:Depends} in control" >&2
	exit 1
fi
maintainer="$(grep '^Maintainer:' "$here/debian/control")"
installed_kb="$(du -sk "$stage/usr" | cut -f1)"
sed -i "2i Version: $PKG_VERSION\\n$maintainer\\nInstalled-Size: $installed_kb" \
	"$stage/DEBIAN/control"
grep -q '^Package: dhb-todo$' "$stage/DEBIAN/control" || {
	echo "FAIL: bad control stanza" >&2
	exit 1
}

deb="$out/dhb-todo_${PKG_VERSION}_amd64.deb"
dpkg-deb --root-owner-group --build "$stage" "$deb" >/dev/null

# Verify what we just built: metadata, payload, fake-root extract.
dpkg-deb -f "$deb" Package Version Architecture Depends
listing="$(dpkg-deb -c "$deb")"
for path in ./usr/bin/todo-app \
	./usr/share/applications/com.eddahby.todo.desktop \
	./usr/share/icons/hicolor/scalable/apps/todo-app.svg; do
	echo "$listing" | grep -q " $path\$" || {
		echo "FAIL: $path missing from .deb" >&2
		exit 1
	}
done
fake="$work/fake-root"
rm -rf "$fake"
mkdir -p "$fake"
dpkg-deb -x "$deb" "$fake"
[ -x "$fake/usr/bin/todo-app" ] || { echo "FAIL: binary not executable" >&2; exit 1; }
grep -qx 'Name=To Do' "$fake/usr/share/applications/com.eddahby.todo.desktop" || {
	echo "FAIL: desktop entry Name is not 'To Do'" >&2
	exit 1
}
grep -qx 'Exec=todo-app' "$fake/usr/share/applications/com.eddahby.todo.desktop" || {
	echo "FAIL: desktop entry Exec is not todo-app" >&2
	exit 1
}

echo "built $deb"
ls -lh "$deb"
sha256sum "$deb" 2>/dev/null || shasum -a 256 "$deb"
echo "dhb-todo package: PASS"
