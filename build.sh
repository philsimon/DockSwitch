#!/bin/bash
# Builds "Dock Switch.app" into ./build. Requires Xcode or the Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Dock Switch.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -parse-as-library -target "$(uname -m)-apple-macos13.0" Sources/DockSwitch.swift \
  -o "$APP/Contents/MacOS/DockSwitch"

cp Info.plist "$APP/Contents/Info.plist"

swift Tools/make_icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

codesign --force --sign - "$APP"
echo "Built: $PWD/$APP"
