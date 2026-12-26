#!/bin/bash
# Creates a certificate that only signs Clack on this Mac, and puts it in your login keychain.
# With it, macOS keeps the Accessibility permission when you rebuild. Run once:  bash tools/make_signing_cert.sh
# To undo: delete "Clack Local Signing" in Keychain Access.
set -euo pipefail
NAME="Clack Local Signing"

if security find-identity -p codesigning | grep -qF "\"$NAME\""; then
    echo "\"$NAME\" already exists. Nothing to do."
    exit 0
fi

umask 077
DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT
cat > "$DIR/cert.conf" <<CONF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CONF
/usr/bin/openssl req -x509 -newkey rsa:2048 -sha256 -nodes -days 3650 \
    -config "$DIR/cert.conf" -keyout "$DIR/key.pem" -out "$DIR/cert.pem" 2>/dev/null
/usr/bin/openssl rand -hex 24 > "$DIR/pass"
/usr/bin/openssl pkcs12 -export -name "$NAME" -inkey "$DIR/key.pem" -in "$DIR/cert.pem" \
    -out "$DIR/cert.p12" -passout "file:$DIR/pass"
# -x: the private key cannot be exported again. -T "": no program may use it without asking, not
# even Apple's `security` tool, so macOS asks at each build. Otherwise any program could sign
# itself as Clack and get its permission.
security import "$DIR/cert.p12" -k "$HOME/Library/Keychains/login.keychain-db" \
    -P "$(cat "$DIR/pass")" -x -T ""
echo "Created \"$NAME\"."
