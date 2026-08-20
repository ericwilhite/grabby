#!/usr/bin/env bash
# Builds Grabby in release mode and assembles build/Grabby.app.
# Set GRABBY_SIGN_IDENTITY to a Keychain "Code Signing" identity for a stable signature
# (otherwise ad-hoc, which makes macOS re-ask for Screen Recording after each rebuild).
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release 2>&1 | grep -v '^\[' || true
BIN=$(swift build -c release --show-bin-path)/Grabby
[ -x "$BIN" ] || { echo "build failed: $BIN missing" >&2; exit 1; }

APP=build/Grabby.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Grabby"
cp Resources/Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# Prefer an explicit identity, else the "Grabby Dev" identity from `make cert` if present, else ad-hoc.
SIGN_ID="${GRABBY_SIGN_IDENTITY:-}"
if [ -z "$SIGN_ID" ] && security find-identity -p codesigning 2>/dev/null | grep -q '"Grabby Dev"'; then
  SIGN_ID="Grabby Dev"
fi
SIGN_ID="${SIGN_ID:--}"
codesign --force --sign "$SIGN_ID" "$APP"
echo "Built $APP (signed with: $([ "$SIGN_ID" = "-" ] && echo ad-hoc || echo "$SIGN_ID"))"
