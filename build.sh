#!/bin/bash
# Builds build/Recolor.app (ad-hoc signed). ./build.sh run  → also restarts the app.
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
APP=build/Recolor.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/Recolor "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
mkdir -p "$APP/Contents/Resources"
cp -R Resources/AppIcon.icns Resources/*.lproj "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
if [[ ${1:-} == run ]]; then
  pkill -x Recolor || true
  sleep 0.5
  open "$APP"
fi
echo "OK: $APP"
