#!/usr/bin/env bash
# Creates a self-signed "Grabby Dev" code-signing identity in your login keychain so
# builds have a stable signature (macOS then remembers the Screen Recording grant
# across rebuilds). Run once, then: GRABBY_SIGN_IDENTITY="Grabby Dev" make app
# macOS may ask for your login keychain password once when importing.
set -euo pipefail
NAME="${1:-Grabby Dev}"
if security find-identity -v -p codesigning | grep -q "\"$NAME\""; then
  echo "Identity \"$NAME\" already exists."; exit 0
fi
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
  -keyout "$TMP/key.pem" -out "$TMP/cert.pem" -subj "/CN=$NAME" \
  -addext "keyUsage=critical,digitalSignature" -addext "extendedKeyUsage=critical,codeSigning" >/dev/null 2>&1
openssl pkcs12 -export -legacy -out "$TMP/id.p12" -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -passout pass:grabby 2>/dev/null \
  || openssl pkcs12 -export -out "$TMP/id.p12" -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -passout pass:grabby
security import "$TMP/id.p12" -k "$HOME/Library/Keychains/login.keychain-db" -P grabby -T /usr/bin/codesign >/dev/null
# Trust it for code signing. Without this macOS ignores Screen Recording grants for apps signed with it
# (you get prompted on every capture and get wallpaper-only images). May ask for your login password.
security add-trusted-cert -r trustRoot -p codeSign -k "$HOME/Library/Keychains/login.keychain-db" "$TMP/cert.pem"
# Allow codesign to use the key without a per-build keychain prompt.
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "" "$HOME/Library/Keychains/login.keychain-db" >/dev/null 2>&1 || true
echo "Created and trusted identity \"$NAME\". 'make app' will now use it automatically."
echo "If you previously granted Screen Recording to an ad-hoc build, clear the stale entry with:"
echo "  tccutil reset ScreenCapture com.grabby.Grabby"
