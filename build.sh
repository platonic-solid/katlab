#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION=$(sed -n 's/.*static let version = "\([^"]*\)".*/\1/p' Sources/Version.swift)
[ -n "$VERSION" ] || { echo "could not read version from Sources/Version.swift"; exit 1; }

APP="build/KATLab.app"
BIN="$APP/Contents/MacOS/KATLab"
OBJ="build/.obj"

rm -rf "$APP"
rm -rf "$OBJ"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OBJ"
cp Assets/AppIcon.icns "$APP/Contents/Resources/"
cp Assets/AppIcon-1024.png "$APP/Contents/Resources/"

MIN_MACOS="13.0"
for arch in arm64 x86_64; do
  swiftc -swift-version 5 -parse-as-library -O \
    -target "${arch}-apple-macosx${MIN_MACOS}" \
    -module-cache-path "$OBJ/.mc-${arch}" \
    -o "$OBJ/KATLab-${arch}" \
    Sources/*.swift
done
lipo -create "$OBJ"/KATLab-* -output "$BIN"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>KATLab</string>
  <key>CFBundleIdentifier</key><string>io.github.platonic-solid.katlab</string>
  <key>CFBundleName</key><string>KATLab</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleDisplayName</key><string>KATLab</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSHumanReadableCopyright</key><string>Copyright © 2026 platonic-solid. Independent fan-made project.</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" >/dev/null
echo "built $APP ($(lipo -archs "$BIN"))"
