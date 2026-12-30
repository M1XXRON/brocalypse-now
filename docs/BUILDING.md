# 🛠️ Building, Testing & Packaging from Source

**BROCALYPSE NOW** is written in pure **Odin** using the bundled **`vendor:raylib` (Raylib 6.2)** — no CMake, no Unity/Godot, no external package managers required.

---

## Prerequisites

- **Odin Compiler:** `dev-2026-12` or newer ([Odin Releases](https://github.com/odin-lang/Odin/releases/latest))
  - Verify installation: `odin version`
- **System Graphics/Audio Libraries:**
  - **macOS:** Xcode Command Line Tools (`xcode-select --install`)
  - **Windows:** Visual Studio Build Tools (MSVC linker) — make sure `Odin` and `Odin\vendor\raylib\windows` are in `PATH`
  - **Linux (Ubuntu/Debian):**
    ```bash
    sudo apt-get update && sudo apt-get install -y \
      libasound2-dev libx11-dev libxrandr-dev libxi-dev \
      libgl1-mesa-dev libglu1-mesa-dev libxcursor-dev libxinerama-dev rsync
    ```

---

## 0. Fetching Binary Game Assets

Binary game assets (~172 MB compressed: sprites, tilesets, fonts, music, SFX, and voiceover WAVs) are hosted as a GitHub Release archive rather than committed to Git. Run the fetch script once after cloning:

```bash
# macOS / Linux
./scripts/fetch_assets.sh
```

```powershell
# Windows (PowerShell)
.\scripts\fetch_assets.ps1
```

Both scripts verify the archive's SHA-256 checksum and unpack directly into `assets/`.

---

## 1. Running Unit Tests (19 Tests, 0 Memory Leaks)

Every PR and release must pass the full Odin test suite with zero memory leaks:

```bash
# macOS & Linux
odin test src

# Windows (shared raylib is required on Windows Odin dev-2026-12a to avoid libucrt conflict)
odin test src -define:RAYLIB_SHARED=true
```

---

## 2. Building & Running Locally

### macOS & Linux
```bash
# Fast debug build
./build.sh debug

# Optimized release build (-o:speed)
./build.sh release

# Launch the game
./brocalypse_now
```

### Windows
```bat
build.bat release
brocalypse_now.exe
```

---

## 3. Headless Benchmark & Automated Retina QA

```bash
# Headless engine performance benchmark:
# - 600 heavy combat simulation ticks
# - O(1) sky heightmap cache vs full vertical scan
# - Camera frustum culling draw-call savings
./brocalypse_now --benchmark

# Automated 38-shot visual regression suite (outputs to build/autotest_shots/)
./brocalypse_now --autotest-shots
```

---

## 4. Cross-Platform Type Verification

From macOS or Linux, you can type-check Windows and Linux builds without leaving your terminal:

```bash
odin check src -target:windows_amd64
odin check src -target:linux_amd64
```

---

## 5. Packaging Distributable Releases (All 3 OSes)

All packaging scripts strip heavy source-only files (`.aseprite`, `*_1024.png` masters except the menu hero portrait, `reference/`, `aseprite_examples/`) while bundling all runtime 2K sprites, fonts, audio, and 123 voiced story lines.

### macOS Universal2 (`.app`, `.dmg`, `.zip`)
```bash
# Builds fat arm64 + x86_64 binary, generates AppIcon.icns, ad-hoc signs & packages
./package_macos.sh universal

# Verify code signature integrity
codesign --verify --deep --strict "dist/Brocalypse Now.app"
```
Outputs in `dist/`:
- `Brocalypse Now.app`
- `BrocalypseNow-macOS-universal.dmg`
- `BrocalypseNow-macOS-universal.zip`

### Windows x64 (`.zip`)
```powershell
.\package_windows.ps1
```
Output: `dist\BrocalypseNow-Windows-x64.zip`

### Linux x64 / SteamOS (`.tar.gz`)
```bash
./package_linux.sh
```
Output: `dist/BrocalypseNow-Linux-x64.tar.gz` (includes `run.sh`, `icon.png`, and `brocalypse-now.desktop`).

---

## 6. Automated 3-OS GitHub Actions CI/CD

- **`.github/workflows/ci.yml`** — Runs on every push and PR to `main`: compiles and runs all 19 Odin unit tests on **Windows x64**, **macOS**, and **Linux x64**, plus `--benchmark`.
- **`.github/workflows/release-builds.yml`** — Runs on `v*` git tags (or manual `workflow_dispatch`): tests, packages all 3 platforms, and automatically attaches `.zip`, `.dmg`, and `.tar.gz` builds to the GitHub Release.
