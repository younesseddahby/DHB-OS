#!/bin/sh
# Prove the Phase D apt repo end to end with a THROWAWAY key:
# build dhb-* .debs -> signed flat repo -> apt update verifies the
# signature -> apt downloads a package -> tampered .deb is rejected
# -> tampered Release is rejected. No real key, no network.
set -eu
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT INT TERM
export GNUPGHOME="$tmp/gnupg"
mkdir -p "$GNUPGHOME"; chmod 700 "$GNUPGHOME"

gpg --batch --pinentry-mode loopback --passphrase '' \
  --quick-generate-key "DHB-OS Test Key <test@example.invalid>" ed25519 sign 1d >/dev/null 2>&1
fpr="$(gpg --list-keys --with-colons | awk -F: '/^fpr:/{print $10; exit}')"
gpg --armor --export "$fpr" > "$tmp/keyring.asc"

sh scripts/build-dhb-packages.sh "$tmp/debs" >/dev/null
DHB_APT_KEY_ID="$fpr" sh scripts/apt-repo.sh "$tmp/debs" "$tmp/repo" >/dev/null
echo "ok: signed flat repo built"

apt_opts="-o Dir::State::lists=$tmp/lists -o Dir::Cache=$tmp/cache
  -o Dir::Etc::sourcelist=$tmp/dhb.list -o Dir::Etc::sourceparts=-
  -o APT::Get::List-Cleanup=0 -o Acquire::AllowInsecureRepositories=false"
mkdir -p "$tmp/lists/partial" "$tmp/cache/archives/partial"
printf 'deb [signed-by=%s] file://%s ./\n' "$tmp/keyring.asc" "$tmp/repo" > "$tmp/dhb.list"

# shellcheck disable=SC2086
apt-get $apt_opts update >/dev/null
echo "ok: apt update verified InRelease signature"
# shellcheck disable=SC2086
(cd "$tmp" && apt-get $apt_opts download dhb-welcome >/dev/null)
ls "$tmp"/dhb-welcome_*.deb >/dev/null
echo "ok: apt downloaded dhb-welcome from the signed repo"

# Tamper 1: flip bytes in a published .deb -> hash mismatch, refused.
cp -r "$tmp/repo" "$tmp/repo-tampered"
for f in "$tmp/repo-tampered"/dhb-welcome_*.deb; do printf 'tamper' >> "$f"; done
printf 'deb [signed-by=%s] file://%s ./\n' "$tmp/keyring.asc" "$tmp/repo-tampered" > "$tmp/dhb.list"
rm -rf "$tmp/lists"; mkdir -p "$tmp/lists/partial"
# shellcheck disable=SC2086
apt-get $apt_opts update >/dev/null
mkdir -p "$tmp/dl2"; rm -rf "$tmp/cache"; mkdir -p "$tmp/cache/archives/partial"
if (cd "$tmp/dl2" && apt-get $apt_opts download dhb-welcome >/dev/null 2>&1); then
  echo "FAIL: apt accepted a tampered .deb" >&2; exit 1
fi
echo "ok: tampered .deb rejected (hash mismatch)"

# Tamper 2: edit Release after signing -> signature failure on update.
cp -r "$tmp/repo" "$tmp/repo-badsig"
printf 'X-Evil: yes\n' >> "$tmp/repo-badsig/Release"
cp "$tmp/repo-badsig/Release" "$tmp/repo-badsig/InRelease"
printf 'deb [signed-by=%s] file://%s ./\n' "$tmp/keyring.asc" "$tmp/repo-badsig" > "$tmp/dhb.list"
rm -rf "$tmp/lists"; mkdir -p "$tmp/lists/partial"
# shellcheck disable=SC2086
if apt-get $apt_opts update >/dev/null 2>&1; then
  echo "FAIL: apt accepted a tampered Release" >&2; exit 1
fi
echo "ok: tampered Release rejected (signature failure)"

# The shipped sources entry is enabled at the live Pages repo
# (hosting + signing key went live 2026-12-18).
grep -qx 'Enabled: yes' config/includes.chroot/etc/apt/sources.list.d/dhb.sources
grep -qx 'URIs: https://younesseddahby.github.io/DHB-OS/apt/' config/includes.chroot/etc/apt/sources.list.d/dhb.sources
echo "ok: shipped dhb.sources is enabled at the live Pages apt repo"
echo "apt repo test: PASS"
