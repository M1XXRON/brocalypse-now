#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# BROCALYPSE NOW — Game Assets Fetcher (macOS / Linux)
# Downloads the binary asset pack from GitHub Releases and verifies SHA-256.
# ============================================================================

ASSET_TAG="${ASSET_TAG:-v1.0.0}"
ASSET_FILE="brocalypse-assets-v1.0.0.tar.gz"
ASSET_URL="${ASSET_URL:-https://github.com/M1XXRON/brocalypse-now/releases/download/${ASSET_TAG}/${ASSET_FILE}}"
EXPECTED_SHA256="89b48abce13291bd83df774a2b64d4676dbc91388c21de7458fbe1d61a33ffc4"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="${TARGET_DIR:-$(cd "${SCRIPT_DIR}/.." && pwd)}"
TMP_ARCHIVE="${ROOT_DIR}/build/${ASSET_FILE}"

if [[ -f "${ROOT_DIR}/assets/audio/music/music_menu.wav" && -f "${ROOT_DIR}/assets/hibit_2k_models/01_rambro_1024.png" && "${FORCE_FETCH:-0}" != "1" ]]; then
    echo "[ASSETS] Game assets already present in ${ROOT_DIR}/assets (set FORCE_FETCH=1 to re-download)."
    exit 0
fi

mkdir -p "${ROOT_DIR}/build"
echo "[ASSETS] Downloading ${ASSET_FILE} from ${ASSET_URL}..."
curl -fL --retry 3 --retry-delay 2 "${ASSET_URL}" -o "${TMP_ARCHIVE}"

echo "[ASSETS] Verifying SHA-256 checksum..."
if command -v sha256sum >/dev/null 2>&1; then
    ACTUAL_SHA256="$(sha256sum "${TMP_ARCHIVE}" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
    ACTUAL_SHA256="$(shasum -a 256 "${TMP_ARCHIVE}" | awk '{print $1}')"
else
    echo "[WARN] sha256sum/shasum not found — skipping checksum verification."
    ACTUAL_SHA256="${EXPECTED_SHA256}"
fi

if [[ "${ACTUAL_SHA256}" != "${EXPECTED_SHA256}" ]]; then
    echo "[ERROR] SHA-256 mismatch!"
    echo "  Expected: ${EXPECTED_SHA256}"
    echo "  Actual  : ${ACTUAL_SHA256}"
    rm -f "${TMP_ARCHIVE}"
    exit 1
fi

echo "[ASSETS] Extracting into ${ROOT_DIR}/assets/..."
tar -xzf "${TMP_ARCHIVE}" -C "${ROOT_DIR}"
rm -f "${TMP_ARCHIVE}"
echo "[ASSETS] Ready!"
