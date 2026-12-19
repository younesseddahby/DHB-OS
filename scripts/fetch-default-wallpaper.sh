#!/bin/sh
# Fetch the DHB-OS default wallpaper (Youness's pick 2026-12-19,
# replacing the moon/desert-night default): black diagonal wavy
# lines by Adrien Olichon on Pexels (free license), photo 2387532.
# Pinned by URL + sha256; installed as default.jpg (desktop +
# GRUB background) and login.jpg (SDDM/lock) in the given dir.
# Usage: sh scripts/fetch-default-wallpaper.sh <wallpapers/dhb dir>
set -eu
dest=${1:?usage: fetch-default-wallpaper.sh <dest-dir>}
url=https://images.pexels.com/photos/2387532/pexels-photo-2387532.jpeg
sha=b0142f7f0a7c5e29dc4c75043087e9ced471bb0ffad1d97e55dcfb228748b7cd
mkdir -p "$dest"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl -fsSL --retry 3 --retry-delay 5 -o "$tmp" "$url"
echo "$sha  $tmp" | sha256sum -c - >/dev/null
cp "$tmp" "$dest/default.jpg"
cp "$tmp" "$dest/login.jpg"
echo "default wallpaper installed into $dest (Pexels 2387532, sha256 verified)"
