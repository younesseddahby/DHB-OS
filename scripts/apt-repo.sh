#!/bin/sh
# Build a signed FLAT apt repository from a directory of .deb files.
#
# Why flat (deb <url> ./) and not dists/pool: DHB-OS publishes five
# small dhb-* packages for one suite (trixie) and one architecture set
# (all + amd64). A flat repo is Packages + signed Release/InRelease +
# the .debs in one directory: trivial to host as static files anywhere
# (VM path today, GitHub Releases/R2 at reveal), trivial to mirror,
# nothing to configure. dists/pool earns its complexity with multiple
# suites/components; we have neither. Migration later = publish the
# same .debs in a dists layout and update the sources entry.
#
# Usage:
#   DHB_APT_KEY_ID=<fingerprint-or-uid> sh scripts/apt-repo.sh <deb-dir> <repo-out-dir>
# Environment:
#   GNUPGHOME                 keyring holding the private signing key
#   DHB_APT_PASSPHRASE_FILE   optional file with the key passphrase (CI)
#   DHB_APT_VALID_DAYS        Release Valid-Until horizon (default 90;
#                             the publish workflow also runs weekly)
#
# The private key is read from the GPG keyring only. It is never
# written to the repo output, this git repo, or the ISO.
set -eu
umask 022
deb_dir="${1:?usage: apt-repo.sh <deb-dir> <repo-out-dir>}"
out="${2:?usage: apt-repo.sh <deb-dir> <repo-out-dir>}"
key="${DHB_APT_KEY_ID:?set DHB_APT_KEY_ID to the signing key fingerprint}"
valid_days="${DHB_APT_VALID_DAYS:-90}"

command -v dpkg-scanpackages >/dev/null || { echo "FAIL: dpkg-scanpackages missing (dpkg-dev)" >&2; exit 1; }
command -v apt-ftparchive >/dev/null || { echo "FAIL: apt-ftparchive missing (apt-utils)" >&2; exit 1; }
command -v gpg >/dev/null || { echo "FAIL: gpg missing" >&2; exit 1; }
ls "$deb_dir"/*.deb >/dev/null 2>&1 || { echo "FAIL: no .deb files in $deb_dir" >&2; exit 1; }

mkdir -p "$out"
# Start clean so removed packages really disappear from the repo.
rm -f "$out"/*.deb "$out/Packages" "$out/Packages.gz" \
      "$out/Release" "$out/Release.gpg" "$out/InRelease"
cp "$deb_dir"/*.deb "$out/"

cd "$out"
dpkg-scanpackages . /dev/null > Packages
gzip -9 -kf Packages

valid_until="$(date -u -d "+${valid_days} days" '+%a, %d %b %Y %H:%M:%S UTC' 2>/dev/null \
  || date -u -v "+${valid_days}d" '+%a, %d %b %Y %H:%M:%S UTC')"
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin="DHB-OS" \
  -o APT::FTPArchive::Release::Label="DHB-OS" \
  -o APT::FTPArchive::Release::Suite="dhb" \
  -o APT::FTPArchive::Release::Codename="trixie" \
  -o APT::FTPArchive::Release::Architectures="amd64 all" \
  -o APT::FTPArchive::Release::Components="main" \
  -o APT::FTPArchive::Release::Description="DHB-OS dhb-* package updates" \
  -o APT::FTPArchive::Release::ValidUntil="$valid_until" \
  release . > Release

gpg_opts="--batch --yes --pinentry-mode loopback --local-user $key"
if [ -n "${DHB_APT_PASSPHRASE_FILE:-}" ]; then
  gpg_opts="$gpg_opts --passphrase-file $DHB_APT_PASSPHRASE_FILE"
fi
# shellcheck disable=SC2086
gpg $gpg_opts --clearsign -o InRelease Release
# shellcheck disable=SC2086
gpg $gpg_opts --detach-sign --armor -o Release.gpg Release

echo "apt repo built in $out:"
ls -1 ./*.deb Packages Packages.gz Release InRelease Release.gpg
echo "signed with key: $key (valid until $valid_until)"
