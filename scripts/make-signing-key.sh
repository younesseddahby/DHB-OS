#!/bin/sh
# DHB-OS APT archive signing key ceremony. RUN BY YOUNESS, once,
# on his own machine. Nobody else generates or holds this key.
#
# What it does:
#   1. Creates a dedicated ed25519 sign-only key
#      "DHB-OS Archive Signing Key" in ~/.gnupg-dhb-apt
#      (passphrase prompted; 5-year expiry, renew before it lapses).
#   2. Exports the PUBLIC key to
#      packaging/dhb-defaults/dhb-archive-keyring.asc and wires it
#      into dhb-defaults.install (-> /usr/share/keyrings/).
#      The public key is safe to commit and ship in the ISO.
#   3. Exports the passphrase-protected PRIVATE key + revocation
#      certificate to ~/dhb-apt-signing-key-backup/ (chmod 600).
#      Back that folder up offline in two places. Never commit it,
#      never send it in chat, never put it on the server/VM.
#   4. Prints the exact GitHub Actions secrets to create so CI can
#      sign publishes: DHB_APT_SIGNING_KEY (contents of the private
#      backup file) and DHB_APT_SIGNING_PASSPHRASE.
#
# Losing the private key + passphrase = installed systems stop
# trusting DHB updates; recovery means shipping a new keyring in a
# new ISO. Treat the backup like the distro itself.
set -eu
umask 077
cd "$(dirname "$0")/.."
export GNUPGHOME="${GNUPGHOME:-$HOME/.gnupg-dhb-apt}"
backup="$HOME/dhb-apt-signing-key-backup"
pub="packaging/dhb-defaults/dhb-archive-keyring.asc"
install_file="packaging/dhb-defaults/debian/dhb-defaults.install"

if [ -e "$pub" ]; then
  echo "FAIL: $pub already exists. A signing key already exists;" >&2
  echo "rotating it is a deliberate ceremony, not this script." >&2
  exit 1
fi
mkdir -p "$GNUPGHOME" "$backup"
chmod 700 "$GNUPGHOME" "$backup"

echo "Creating DHB-OS archive signing key (you will set its passphrase)..."
gpg --quick-generate-key "DHB-OS Archive Signing Key <y.eddahby@edu.umi.ac.ma>" \
    ed25519 sign 5y
fpr="$(gpg --list-keys --with-colons | awk -F: '/^fpr:/{print $10; exit}')"
echo "Fingerprint: $fpr"

gpg --armor --export "$fpr" > "$pub"
chmod 644 "$pub"
if ! grep -q 'dhb-archive-keyring.asc' "$install_file"; then
  printf 'packaging/dhb-defaults/dhb-archive-keyring.asc usr/share/keyrings/\n' \
    >> "$install_file"
fi
gpg --armor --export-secret-keys "$fpr" > "$backup/dhb-apt-signing-key-private.asc"
cp "$GNUPGHOME/openpgp-revocs.d/$fpr.rev" "$backup/dhb-apt-signing-key-revocation.asc" 2>/dev/null || true
printf '%s\n' "$fpr" > "$backup/FINGERPRINT.txt"
chmod 600 "$backup"/*

cat <<EOF

Done. Public key: $pub (commit this + the .install change)
Private backup:   $backup (NEVER commit/send; back up offline x2)

Next, exactly:
1. GitHub repo younesseddahby/DHB-OS -> Settings -> Secrets and
   variables -> Actions -> New repository secret:
     DHB_APT_SIGNING_KEY        = full contents of
                                  $backup/dhb-apt-signing-key-private.asc
     DHB_APT_SIGNING_PASSPHRASE = the passphrase you just set
     DHB_APT_KEY_ID             = $fpr
2. Commit the public key + .install change (or ask Muse to push).
3. Enable the sources entry + hosting per docs/PACKAGE-REPO.md.
EOF
