#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_PATH="${REPO_ROOT}/Wheelify.app"
BG_PATH="${REPO_ROOT}/00-dmg-background.png"
VOL_NAME="Wheelify Installer"
DMG_FINAL="${REPO_ROOT}/Wheelify.dmg"
DMG_VERSIONED="${REPO_ROOT}/Wheelify-2.0.0.dmg"
STAGING_DIR="$(mktemp -d /tmp/wheelify-dmg-staging.XXXXXX)"
RW_DMG="/tmp/wheelify-rw-$$.dmg"

cleanup() {
    if mount | grep -q "/Volumes/${VOL_NAME}"; then
        hdiutil detach "/Volumes/${VOL_NAME}" -force >/dev/null 2>&1 || true
    fi
    rm -rf "${STAGING_DIR}" "${RW_DMG}"
}
trap cleanup EXIT

if [[ ! -d "${APP_PATH}" ]]; then
    echo "Error: ${APP_PATH} not found" >&2
    exit 1
fi

if [[ ! -f "${BG_PATH}" ]]; then
    echo "Error: ${BG_PATH} not found" >&2
    exit 1
fi

echo "▸ Verifying signed & notarized ${APP_PATH}…"
codesign --verify --deep --strict --verbose=2 "${APP_PATH}"
xcrun stapler validate "${APP_PATH}" || true

echo "▸ Preparing DMG staging directory…"
mkdir -p "${STAGING_DIR}/.background"
# Use ditto to preserve Developer ID signature, extended attributes, and stapled notarization ticket
ditto "${APP_PATH}" "${STAGING_DIR}/Wheelify.app"
ln -s /Applications "${STAGING_DIR}/Applications"
cp "${BG_PATH}" "${STAGING_DIR}/.background/background.png"

# Detach any existing mounted volume with the same name
if [[ -d "/Volumes/${VOL_NAME}" ]]; then
    hdiutil detach "/Volumes/${VOL_NAME}" -force >/dev/null 2>&1 || true
fi

echo "▸ Creating read-write disk image…"
hdiutil create \
    -volname "${VOL_NAME}" \
    -srcfolder "${STAGING_DIR}" \
    -ov \
    -format UDRW \
    -fs HFS+ \
    "${RW_DMG}" >/dev/null

echo "▸ Mounting disk image to configure Finder layout & background…"
MOUNT_DIR="/Volumes/${VOL_NAME}"
hdiutil attach -readwrite -noverify -noautoopen "${RW_DMG}" >/dev/null

# Hide .background directory
SetFile -a V "${MOUNT_DIR}/.background" 2>/dev/null || chflags hidden "${MOUNT_DIR}/.background"

# Apply Finder window bounds, background image, and icon positions
osascript <<EOF || true
tell application "Finder"
    tell disk "${VOL_NAME}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {220, 160, 820, 588}
        set theViewOptions to the icon view options of container window
        set arrangement of theViewOptions to not arranged
        set icon size of theViewOptions to 120
        set text size of theViewOptions to 13
        set background picture of theViewOptions to file ".background:background.png"
        set position of item "Wheelify.app" of container window to {165, 175}
        set position of item "Applications" of container window to {435, 175}
        close
        open
        update without registering applications
        delay 2
        close
    end tell
end tell
EOF

# Remove extra Finder trash/fsevents metadata before finalizing
rm -rf "${MOUNT_DIR}/.fseventsd" "${MOUNT_DIR}/.Trashes" 2>/dev/null || true
sync

echo "▸ Detaching and compressing into final UDZO DMG…"
hdiutil detach "${MOUNT_DIR}" -force >/dev/null

rm -f "${DMG_FINAL}" "${DMG_VERSIONED}"
hdiutil convert "${RW_DMG}" -format UDZO -imagekey zlib-level=9 -o "${DMG_FINAL}" >/dev/null
cp "${DMG_FINAL}" "${DMG_VERSIONED}"

echo "✔ Created: ${DMG_FINAL}"
echo "✔ Created: ${DMG_VERSIONED}"
ls -lh "${DMG_FINAL}" "${DMG_VERSIONED}"
