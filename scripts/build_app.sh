#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "▸ Building Wheelify (Release)…"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/Wheelify"
APP_DIR="$ROOT_DIR/Wheelify.app"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

cp "$BIN_PATH" "$APP_DIR/Contents/MacOS/Wheelify"
chmod +x "$APP_DIR/Contents/MacOS/Wheelify"
cp "$ROOT_DIR/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
cp "$ROOT_DIR/Resources/WheelifyLogo.png" "$APP_DIR/Contents/Resources/WheelifyLogo.png"

codesign --force --deep --sign - --entitlements "$ROOT_DIR/Resources/Wheelify.entitlements" "$APP_DIR"

echo "✔ Built and signed: $APP_DIR"

if [[ "${1:-}" == "--install" ]]; then
    echo "▸ Installing Wheelify.app to /Applications/Wheelify.app…"
    rm -rf "/Applications/Wheelify.app"
    cp -R "$APP_DIR" "/Applications/Wheelify.app"
    echo "✔ Installed: /Applications/Wheelify.app"
fi
