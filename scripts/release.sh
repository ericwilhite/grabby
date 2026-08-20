#!/usr/bin/env bash
# Builds a distributable, universal Grabby.app and zips it for GitHub Releases.
#
#   ./scripts/release.sh [VERSION]        VERSION defaults to CFBundleShortVersionString in Resources/Info.plist
#
#   DEVELOPER_ID="Developer ID Application: Your Name (TEAMID)"   sign with a real identity (hardened runtime + timestamp)
#   NOTARY_PROFILE=<notarytool keychain profile name>            also notarize and staple (requires DEVELOPER_ID)
#
# Without DEVELOPER_ID the app is ad-hoc signed. It runs fine, but Gatekeeper shows the
# "Apple could not verify…" warning on first launch; see docs/DEVELOPMENT.md.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${1:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)}"
APP=build/Grabby.app

export GRABBY_UNIVERSAL=1 GRABBY_HARDENED=1 GRABBY_VERSION="$VERSION"
export GRABBY_SIGN_IDENTITY="${DEVELOPER_ID:--}"   # never the local dev cert: it means nothing on other Macs
./scripts/bundle.sh

if [ -n "${DEVELOPER_ID:-}" ] && [ -n "${NOTARY_PROFILE:-}" ]; then
  echo "Notarizing…"
  ditto -c -k --keepParent "$APP" build/notarize.zip
  xcrun notarytool submit build/notarize.zip --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  rm -f build/notarize.zip
fi

ZIP="build/Grabby-$VERSION.zip"
rm -f "$ZIP" "$ZIP.sha256"
ditto -c -k --keepParent "$APP" "$ZIP"      # ditto preserves the code signature; plain `zip` can break it
(cd build && shasum -a 256 "Grabby-$VERSION.zip" > "Grabby-$VERSION.zip.sha256")
codesign --verify --deep --strict "$APP"
echo "Release artifact: $ZIP ($(du -h "$ZIP" | cut -f1))"
cat "$ZIP.sha256"
