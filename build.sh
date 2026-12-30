#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-release}"
OUT="brocalypse_now"

mkdir -p build

FLAGS="-out:${OUT}"
if [[ "$MODE" == "debug" ]]; then
    FLAGS="-debug -out:${OUT}"
    echo "[BUILD] Debug build -> ${OUT}"
else
    FLAGS="-o:speed -out:${OUT}"
    echo "[BUILD] Release build -> ${OUT}"
fi

# Copy Steamworks runtime binary next to executable if present
UNAME="$(uname -s)"
if [[ "$UNAME" == "Darwin" ]]; then
    STEAM_LIB="third_party/steamworks/redistributable_bin/osx/libsteam_api.dylib"
    if [[ -f "$STEAM_LIB" ]]; then
        cp -f "$STEAM_LIB" ./libsteam_api.dylib
        echo "[STEAM] Found macOS libsteam_api.dylib -> copied next to binary"
    else
        echo "[STEAM] libsteam_api.dylib not found in third_party/steamworks/ (will run in UDP/LAN co-op mode)"
    fi
elif [[ "$UNAME" == "Linux" ]]; then
    STEAM_LIB="third_party/steamworks/redistributable_bin/linux64/libsteam_api.so"
    if [[ -f "$STEAM_LIB" ]]; then
        cp -f "$STEAM_LIB" ./libsteam_api.so
        echo "[STEAM] Found Linux libsteam_api.so -> copied next to binary"
    fi
fi

odin build src ${FLAGS}
echo "[BUILD] Success: ./${OUT}"
