#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# BROCALYPSE NOW — Linux x64 / SteamOS (Steam Deck) Release Packager
# Produces: dist/BrocalypseNow-Linux-x64.tar.gz
# ============================================================================

if [[ "$(uname -s)" != "Linux" ]]; then
    echo "[ERROR] This script must be run on Linux (or via .github/workflows/release-builds.yml)."
    exit 1
fi

VERSION="${VERSION:-1.0.0}"
DIST_DIR="dist"
STAGE_NAME="BrocalypseNow-Linux-x64"
STAGE_DIR="${DIST_DIR}/${STAGE_NAME}"
TAR_OUT="${DIST_DIR}/${STAGE_NAME}.tar.gz"

rm -rf "${STAGE_DIR}" "${TAR_OUT}"
mkdir -p "${STAGE_DIR}"

echo "[1/4] Building Odin release binary (linux_amd64 -o:speed)..."
odin build src -o:speed -out:"${STAGE_DIR}/brocalypse_now"
chmod +x "${STAGE_DIR}/brocalypse_now"

# Bundle optional Steamworks Linux runtime if present
STEAM_LIB="third_party/steamworks/redistributable_bin/linux64/libsteam_api.so"
if [[ -f "${STEAM_LIB}" ]]; then
    cp -f "${STEAM_LIB}" "${STAGE_DIR}/libsteam_api.so"
    cp -f steam_appid.txt "${STAGE_DIR}/steam_appid.txt" 2>/dev/null || true
    echo "[STEAM] Bundled libsteam_api.so"
fi

echo "[2/4] Copying runtime 2K Hi-Bit & Audio assets (excluding heavy source files)..."
rsync -a \
    --exclude='*.aseprite' \
    --exclude='aseprite_examples/' \
    --exclude='reference/' \
    --exclude='macos/' \
    --exclude='*_1024.png' \
    assets/ "${STAGE_DIR}/assets/"

# Keep the hero 1024 portrait used in Main Menu & Controls screen!
if [[ -f "assets/hibit_2k_models/01_rambro_1024.png" ]]; then
    mkdir -p "${STAGE_DIR}/assets/hibit_2k_models"
    cp -f "assets/hibit_2k_models/01_rambro_1024.png" "${STAGE_DIR}/assets/hibit_2k_models/01_rambro_1024.png"
fi
if [[ -f "assets/macos/AppIcon_1024.png" ]]; then
    cp -f "assets/macos/AppIcon_1024.png" "${STAGE_DIR}/icon.png"
fi

echo "[3/4] Writing SteamOS/Linux launcher (run.sh) & .desktop entry..."
cat > "${STAGE_DIR}/run.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LD_LIBRARY_PATH="${SCRIPT_DIR}:${LD_LIBRARY_PATH:-}"
cd "${SCRIPT_DIR}"
exec "${SCRIPT_DIR}/brocalypse_now" "$@"
EOF
chmod +x "${STAGE_DIR}/run.sh"

cat > "${STAGE_DIR}/brocalypse-now.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Brocalypse Now
Comment=2K Modern Hi-Bit Action-Arcade Run & Gun (v${VERSION})
Exec=sh -c '"\$(dirname "%k")/run.sh"'
Icon=icon
Categories=Game;ActionGame;
Terminal=false
EOF

echo "[4/4] Creating release tarball (${TAR_OUT})..."
tar -czf "${TAR_OUT}" -C "${DIST_DIR}" "${STAGE_NAME}"

echo "============================================================================"
echo "[SUCCESS] Linux x64 / SteamOS package ready!"
echo "  Folder : ${STAGE_DIR}"
echo "  Tarball: ${TAR_OUT} ($(du -h "${TAR_OUT}" | cut -f1))"
echo "============================================================================"
