#!/usr/bin/env bash
# Builds Grabby in release mode and assembles build/Grabby.app.
#
#   GRABBY_UNIVERSAL=1         build arm64 + x86_64 slices and lipo them (default: native arch only)
#   GRABBY_VERSION=1.2.3       stamp CFBundleShortVersionString/CFBundleVersion (default: Resources/Info.plist)
#   GRABBY_SIGN_IDENTITY=...   signing identity; "-" = ad-hoc. Default: "Grabby Dev" if present (see make cert), else ad-hoc
#   GRABBY_HARDENED=1          enable the hardened runtime (+ secure timestamp when using a real identity)
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/Grabby.app
mkdir -p build

build_slice() { # $1 = target triple ("" = native)
  if [ -n "$1" ]; then
    swift build -c release --triple "$1" 1>&2
    swift build -c release --triple "$1" --show-bin-path
  else
    swift build -c release 1>&2
    swift build -c release --show-bin-path
  fi
}

if [ "${GRABBY_UNIVERSAL:-0}" = "1" ]; then
  ARM="$(build_slice arm64-apple-macosx13.0)/Grabby"
  X86="$(build_slice x86_64-apple-macosx13.0)/Grabby"
  BIN=build/Grabby-universal
  lipo -create "$ARM" "$X86" -output "$BIN"
else
  BIN="$(build_slice "")/Grabby"
fi
[ -x "$BIN" ] || { echo "build failed: $BIN missing" >&2; exit 1; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Grabby"
cp Resources/Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
if [ -n "${GRABBY_VERSION:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $GRABBY_VERSION" "$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $GRABBY_VERSION" "$APP/Contents/Info.plist"
fi

# Signing identity: explicit > "Grabby Dev" dev identity (stable Screen Recording grants across rebuilds) > ad-hoc.
SIGN_ID="${GRABBY_SIGN_IDENTITY:-}"
if [ -z "$SIGN_ID" ] && security find-identity -p codesigning 2>/dev/null | grep -q '"Grabby Dev"'; then
  SIGN_ID="Grabby Dev"
fi
SIGN_ID="${SIGN_ID:--}"
FLAGS=(--force --sign "$SIGN_ID")
if [ "${GRABBY_HARDENED:-0}" = "1" ]; then
  FLAGS+=(--options runtime)
  [ "$SIGN_ID" != "-" ] && FLAGS+=(--timestamp)
fi
codesign "${FLAGS[@]}" "$APP"
echo "Built $APP ($( [ "$SIGN_ID" = "-" ] && echo ad-hoc || echo "$SIGN_ID" ); $(lipo -archs "$APP/Contents/MacOS/Grabby"); v$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist"))"
