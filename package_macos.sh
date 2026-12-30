#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# BROCALYPSE NOW — macOS .app / .dmg / .zip Website Release Packager
# Usage:
#   ./package_macos.sh            # Native arch (arm64 on Apple Silicon, amd64 on Intel)
#   ./package_macos.sh universal  # Universal2 binary (Apple Silicon M1-M4 + Intel x86_64)
#   ./package_macos.sh arm64      # Apple Silicon only
#   ./package_macos.sh amd64      # Intel x86_64 only
# ============================================================================

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "[ERROR] This script must be run on macOS (or via .github/workflows/build-macos.yml)."
    exit 1
fi

ARCH_MODE="${1:-native}"
VERSION="${VERSION:-1.0.0}"
APP_NAME="Brocalypse Now"
BUNDLE_ID="com.brocalypse.now"
DIST_DIR="dist"
APP_DIR="${DIST_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RES_DIR="${CONTENTS_DIR}/Resources"

rm -rf "${APP_DIR}" "${DIST_DIR}/dmg_stage"
mkdir -p "${MACOS_DIR}" "${RES_DIR}"

echo "[1/5] Building Odin release binary (${ARCH_MODE})..."
if [[ "${ARCH_MODE}" == "universal" ]]; then
    odin build src -o:speed -target:darwin_arm64 -out:"${DIST_DIR}/brocalypse_arm64"
    odin build src -o:speed -target:darwin_amd64 -out:"${DIST_DIR}/brocalypse_amd64"
    lipo -create -output "${MACOS_DIR}/brocalypse_now" \
        "${DIST_DIR}/brocalypse_arm64" \
        "${DIST_DIR}/brocalypse_amd64"
    rm -f "${DIST_DIR}/brocalypse_arm64" "${DIST_DIR}/brocalypse_amd64"
    ARCH_TAG="universal"
elif [[ "${ARCH_MODE}" == "arm64" ]]; then
    odin build src -o:speed -target:darwin_arm64 -out:"${MACOS_DIR}/brocalypse_now"
    ARCH_TAG="arm64"
elif [[ "${ARCH_MODE}" == "amd64" ]]; then
    odin build src -o:speed -target:darwin_amd64 -out:"${MACOS_DIR}/brocalypse_now"
    ARCH_TAG="x86_64"
else
    odin build src -o:speed -out:"${MACOS_DIR}/brocalypse_now"
    ARCH_TAG="$(uname -m)"
fi
chmod +x "${MACOS_DIR}/brocalypse_now"

# Bundle optional Steamworks macOS runtime if present
STEAM_LIB="third_party/steamworks/redistributable_bin/osx/libsteam_api.dylib"
if [[ -f "${STEAM_LIB}" ]]; then
    cp -f "${STEAM_LIB}" "${MACOS_DIR}/libsteam_api.dylib"
    cp -f steam_appid.txt "${RES_DIR}/steam_appid.txt" 2>/dev/null || true
    echo "[STEAM] Bundled libsteam_api.dylib inside .app"
fi

echo "[2/5] Copying runtime 2K Hi-Bit & Audio assets (excluding heavy source files)..."
rsync -a \
    --exclude='*.aseprite' \
    --exclude='aseprite_examples/' \
    --exclude='reference/' \
    --exclude='macos/' \
    --exclude='*_1024.png' \
    assets/ "${RES_DIR}/assets/"

# Keep the hero 1024 portrait used in Main Menu & Controls screen!
if [[ -f "assets/hibit_2k_models/01_rambro_1024.png" ]]; then
    mkdir -p "${RES_DIR}/assets/hibit_2k_models"
    cp -f "assets/hibit_2k_models/01_rambro_1024.png" "${RES_DIR}/assets/hibit_2k_models/01_rambro_1024.png"
fi

echo "[3/5] Generating native AppIcon.icns & Info.plist..."
if [[ -f "assets/macos/AppIcon_1024.png" ]]; then
    ICONSET="${DIST_DIR}/AppIcon.iconset"
    rm -rf "${ICONSET}"
    mkdir -p "${ICONSET}"
    sips -z 16 16     assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_16x16.png"      >/dev/null
    sips -z 32 32     assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_16x16@2x.png"   >/dev/null
    sips -z 32 32     assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_32x32.png"      >/dev/null
    sips -z 64 64     assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_32x32@2x.png"   >/dev/null
    sips -z 128 128   assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_128x128.png"    >/dev/null
    sips -z 256 256   assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_128x128@2x.png" >/dev/null
    sips -z 256 256   assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_256x256.png"    >/dev/null
    sips -z 512 512   assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_256x256@2x.png" >/dev/null
    sips -z 512 512   assets/macos/AppIcon_1024.png --out "${ICONSET}/icon_512x512.png"    >/dev/null
    cp -f             assets/macos/AppIcon_1024.png       "${ICONSET}/icon_512x512@2x.png"
    iconutil -c icns "${ICONSET}" -o "${RES_DIR}/AppIcon.icns"
    rm -rf "${ICONSET}"
fi

cat > "${CONTENTS_DIR}/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>brocalypse_now</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.action-games</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

echo "[4/5] Ad-hoc signing ${APP_NAME}.app for Apple Silicon..."
xattr -cr "${APP_DIR}" 2>/dev/null || true
codesign --force --deep --sign - "${APP_DIR}"

echo "[5/5] Creating website-ready .zip and .dmg packages..."
ZIP_OUT="${DIST_DIR}/BrocalypseNow-macOS-${ARCH_TAG}.zip"
DMG_OUT="${DIST_DIR}/BrocalypseNow-macOS-${ARCH_TAG}.dmg"
rm -f "${ZIP_OUT}" "${DMG_OUT}"

# Website ZIP (preserves macOS executable bits & code signature cleanly!)
ditto -c -k --sequesterRsrc --keepParent "${APP_DIR}" "${ZIP_OUT}"

# Website DMG (drag-and-drop installer with /Applications symlink!)
DMG_STAGE="${DIST_DIR}/dmg_stage"
mkdir -p "${DMG_STAGE}"
cp -R "${APP_DIR}" "${DMG_STAGE}/"
ln -s /Applications "${DMG_STAGE}/Applications"
hdiutil create -volname "${APP_NAME}" \
    -srcfolder "${DMG_STAGE}" \
    -ov -format UDZO \
    "${DMG_OUT}" >/dev/null
rm -rf "${DMG_STAGE}"

echo "============================================================================"
echo "[SUCCESS] macOS build ready for website upload!"
echo "  App Bundle : ${APP_DIR}"
echo "  ZIP Archive: ${ZIP_OUT} ($(du -h "${ZIP_OUT}" | cut -f1))"
echo "  DMG Image  : ${DMG_OUT} ($(du -h "${DMG_OUT}" | cut -f1))"
echo "============================================================================"
