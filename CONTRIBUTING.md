# Contributing to BROCALYPSE NOW

Thanks for your interest in **BROCALYPSE NOW**! Contributions to engine code, bug fixes, Linux/Windows/macOS portability, controller support, and documentation are very welcome.

## Development Setup

1. Install **Odin (`dev-2026-12` or newer)** — see [docs/BUILDING.md](docs/BUILDING.md).
2. Clone the repository and download the binary asset pack (~172 MB, SHA-256 verified) from GitHub Releases:
   - **macOS / Linux:** `./scripts/fetch_assets.sh`
   - **Windows (PowerShell):** `.\scripts\fetch_assets.ps1`
3. Run the full test suite before making changes:
   - **macOS / Linux:** `odin test src`
   - **Windows:** `odin test src -define:RAYLIB_SHARED=true`

## Project Conventions

- **In-Game UI & Text:** Strictly **80s English Action-Arcade** (`MISSION ACCOMPLISHED!`, `BRO DOWN!`, `FRIENDLY FIRE MVP`).
- **Zero Custom GLSL Shaders for Graphics Settings:** Keep visual effects native to 2D Raylib calls for 100% cross-driver stability on Windows, macOS Metal/OpenGL, Linux, and Proton.
- **macOS Retina HighDPI Invariants:**
  - Preserve `render_cam` DPI scaling (`dpi_scale = rw / sw`) inside `BeginMode2D` on `ODIN_OS == .Darwin`.
  - Never use `rl.TakeScreenshot()` in autotest/capture code; always use `rl.LoadImageFromScreen()` + `rl.ExportImage()` + `rl.UnloadImage()`.
- **Clean Assets & Git Hygiene:** Binary game assets under `assets/` are distributed via GitHub Releases (`brocalypse-assets-v1.0.0.tar.gz`) and gitignored so the repository stays lightweight (~2.5 MB). Never commit large binary assets, temporary outputs, or audition files into Git.

## Required Verification Before Opening a PR

Run all checks below and include results in your PR description:

```bash
# 1. Unit tests (must pass 19/19 with 0 memory leaks)
odin test src                           # macOS / Linux
# odin test src -define:RAYLIB_SHARED=true   # Windows

# 2. Cross-platform type checks (must report 0 errors)
odin check src -target:windows_amd64
odin check src -target:linux_amd64

# 3. Release build & engine benchmark
./build.sh release && ./brocalypse_now --benchmark
```

## Licensing Note

By submitting a pull request to `src/`, `tools/`, or build scripts, you agree to license your code contributions under the **MIT License** (see [LICENSE](LICENSE)). Game artwork, audio, and story assets under `assets/` remain **All Rights Reserved**.
