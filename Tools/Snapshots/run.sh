#!/bin/bash
# Usage: Tools/Snapshots/run.sh SIMULATOR_UDID OUTPUT_DIR   (macOS with Xcode; the simulator must be booted)
set -euo pipefail
cd "$(dirname "$0")/../.."
udid=$1; out=$2; app=$(mktemp -d)/Snapshots.app; id=com.einikarimkandi.keyboardsnapshots
mkdir -p "$app" "$out"
xcrun --sdk iphonesimulator swiftc -O -swift-version 5 -module-name Snapshots -target "$(uname -m)-apple-ios16.0-simulator" \
  -o "$app/Snapshots" Tools/Snapshots/main.swift Keyboard/*.swift
cp Keyboard/lexicon.bin Fonts/*.ttf "$app/"
plutil -create xml1 "$app/Info.plist"
plutil -insert CFBundleIdentifier -string "$id" "$app/Info.plist"
plutil -insert CFBundleExecutable -string Snapshots "$app/Info.plist"
plutil -insert CFBundleName -string Snapshots "$app/Info.plist"
plutil -insert CFBundlePackageType -string APPL "$app/Info.plist"
plutil -insert CFBundleVersion -string 1 "$app/Info.plist"
plutil -insert CFBundleShortVersionString -string 1.0 "$app/Info.plist"
plutil -insert UILaunchScreen -json '{}' "$app/Info.plist"
plutil -insert UIAppFonts -json '["Vazirmatn-Regular.ttf","Vazirmatn-Medium.ttf","Vazirmatn-Bold.ttf"]' "$app/Info.plist"
codesign --force --sign - "$app"
xcrun simctl install "$udid" "$app"
xcrun simctl launch --console-pty "$udid" "$id"
cp "$(xcrun simctl get_app_container "$udid" "$id" data)"/Documents/*.png "$out/"
ls -la "$out"
