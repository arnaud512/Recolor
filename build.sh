#!/bin/bash
# ./build.sh          builds build/Recolor.app (ad-hoc signed, this Mac's architecture)
# ./build.sh run      same, then restarts the app
# ./build.sh release  universal build, Developer ID signature, notarization, build/Recolor-<version>.zip
#
# Release needs a "Developer ID Application" certificate in the keychain and notarization credentials:
#   NOTARY_PROFILE=<name>                                 (stored with `xcrun notarytool store-credentials`), or
#   NOTARY_KEY=<AuthKey.p8> NOTARY_KEY_ID=<id> NOTARY_ISSUER=<issuer id>   (App Store Connect API key)
set -euo pipefail
cd "$(dirname "$0")"
MODE=${1:-}
APP=build/Recolor.app

if [[ $MODE == release ]]; then
  swift build -c release --arch arm64 --arch x86_64
  BIN=$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/Recolor
else
  swift build -c release
  BIN=.build/release/Recolor
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
cp -R Resources/AppIcon.icns Resources/*.lproj "$APP/Contents/Resources/"

if [[ $MODE != release ]]; then
  codesign --force --sign - "$APP"
  if [[ $MODE == run ]]; then
    pkill -x Recolor || true
    sleep 0.5
    open "$APP"
  fi
  echo "OK: $APP"
  exit 0
fi

# Release: sign with hardened runtime, notarize, staple, zip.
codesign --force --options runtime --timestamp --sign "${SIGN_IDENTITY:-Developer ID Application}" "$APP"
codesign --verify --strict --verbose=2 "$APP"
VERSION=$(plutil -extract CFBundleShortVersionString raw Info.plist)
ZIP=build/Recolor-$VERSION.zip
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
if [[ -n ${NOTARY_PROFILE:-} ]]; then
  AUTH=(--keychain-profile "$NOTARY_PROFILE")
else
  AUTH=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
fi
xcrun notarytool submit "$ZIP" "${AUTH[@]}" --wait
xcrun stapler staple "$APP"
rm "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
spctl --assess --type execute --verbose=2 "$APP"
echo "OK: $ZIP"
