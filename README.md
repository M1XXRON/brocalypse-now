<div align="center">

**English** · [Русский](README.ru.md)

<br/>

<img src="docs/screenshots/01_hero_banner.jpg" alt="Brocalypse Now title screen" width="100%"/>

# Brocalypse Now

A 2D destructible run-and-gun action game written in **Odin** and **Raylib 6.2** (~20k LOC, zero external engine dependencies).

[![Release](https://img.shields.io/github/v/release/M1XXRON/brocalypse-now?style=flat-square&label=release)](https://github.com/M1XXRON/brocalypse-now/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/M1XXRON/brocalypse-now/ci.yml?style=flat-square&label=ci)](https://github.com/M1XXRON/brocalypse-now/actions/workflows/ci.yml)
[![Odin](https://img.shields.io/badge/odin-dev--2026--12-1d4ed8?style=flat-square)](https://odin-lang.org/)
[![License](https://img.shields.io/badge/license-MIT_code_%2F_ARR_assets-52525b?style=flat-square)](LICENSE)

[Download](#download) · [Overview](#overview) · [Screenshots](#screenshots) · [Playable Characters](#playable-characters) · [Co-op](#co-op-23-players) · [Controls](#controls) · [Build from Source](#build-from-source)

</div>

---

## Overview

Brocalypse Now is a side-scrolling run-and-gun game inspired by 80s action movies and classic destructible arcade shooters. The entire game and rendering layer are implemented in Odin using `vendor:raylib` without custom GLSL shaders.

**What's included in v1.0.0:**
- **Campaign:** 40 solo levels across 4 biomes (Jungle, Alpine Base, Oil Refinery, Volcanic Citadel) + 3 co-op raids (2–3 players, friendly fire enabled).
- **Characters & Combat:** 6 playable characters with 16-frame pixel-art animations, destructible tilemap with fire spread and falling boulders, 24 biome-specific enemies, and 8 multi-phase bosses.
- **Cutscenes & Audio:** 41 animated comic scenes (13 multi-panel cutscenes + 28 mission briefings) with all 123 dialogue lines voiced, 13 original metal tracks, combat SFX, and announcer callouts.
- **Settings & Codex:** 4-tab Options menu (Display, Graphics, Audio, Gameplay) with a live engine preview, 15-second display revert confirmation, texture filter toggle (`POINT` / `BILINEAR`), single-draw-call CRT scanlines, and an `[F9]` performance overlay. Includes a 4-tab Codex and 20 achievements.
- **Cross-Platform Engine:** Camera frustum culling, `O(1)` cached sky heightmap, native OS save paths, macOS Retina HighDPI scaling, background Alt-Tab pause / frame-rate throttling, 19/19 leak-free unit tests (`odin test src`), and a reproducible headless benchmark (`--benchmark`; ~75k sim ticks/sec measured on Apple Silicon M-series, machine-dependent).

---

## Download

Current release: [**v1.0.0**](https://github.com/M1XXRON/brocalypse-now/releases/tag/v1.0.0)

| Platform | Status in `v1.0.0` | How to Run |
|---|---|---|
| **macOS** (Universal2: Apple Silicon + Intel) | **Prebuilt binary available** (`BrocalypseNow-macOS-universal.dmg` / `.zip`) | Drag `Brocalypse Now.app` to Applications. First launch is ad-hoc signed — see [Gatekeeper instructions](docs/INSTALLATION.md#macos). |
| **Windows** (x64) | **Build from source** *(CI release package queued)* | Build locally with `.\build.bat release` or `.\package_windows.ps1` (see [Building Guide](docs/BUILDING.md)). |
| **Linux / SteamOS** (x64) | **Build from source** *(CI release package queued)* | Build locally with `./build.sh release` or `./package_linux.sh` (see [Building Guide](docs/BUILDING.md)). |

> Player setup notes, macOS first-launch steps, Steam Deck instructions, and save file paths are documented in [docs/INSTALLATION.md](docs/INSTALLATION.md).

---

## Screenshots

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/02_main_menu.jpg" alt="Main Menu"/>
      <p align="center">Main menu and character roster</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/03_act1_jungle_combat.jpg" alt="Act 1 Jungle Combat"/>
      <p align="center">Act 1 — Destructible jungle terrain</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/04_act1_viper_chopper_boss.jpg" alt="Act 1 Boss Viper Chopper"/>
      <p align="center">Act 1 boss — Viper Huey War-Chopper</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/05_act2_iron_peak_boss.jpg" alt="Act 2 Boss Avalanche"/>
      <p align="center">Act 2 boss — Glacier Drill-Mech Avalanche</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/06_act3_refinery_boss.jpg" alt="Act 3 Boss Apocalypse Gunship"/>
      <p align="center">Act 3 boss — Apocalypse Gunship MK-II</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/07_act4_omega_mech_final_boss.jpg" alt="Act 4 Final Boss Omega-Mech"/>
      <p align="center">Act 4 final boss — Omega-Mech Dreadnought</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/08_story_comic_cutscene.jpg" alt="Story Comic Cutscene"/>
      <p align="center">Animated comic cutscene (voiced dialogue)</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/09_aaa_graphics_options.jpg" alt="Graphics Options with Live Preview"/>
      <p align="center">Options menu with live engine preview</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/10_bro_codex.jpg" alt="Bro Codex"/>
      <p align="center">4-tab Codex and achievements</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/11_crt_and_telemetry.jpg" alt="CRT Scanlines and Performance Overlay"/>
      <p align="center">CRT scanlines and [F9] telemetry overlay</p>
    </td>
  </tr>
</table>

---

## Playable Characters

Rescuing a POW cage grants `+1` life and swaps to a random character (or revives a downed teammate in co-op):

| Character | Primary | Special | Melee |
|---|---|---|---|
| **Rambro** | M60 machine gun | Frag grenade | Combat knife |
| **Commando Bro** | Heavy bazooka | Homing mini-rocket salvo | Bayonet |
| **The Brode** | Katana (deflects enemy bullets) | Dash through enemies & thin walls | Throwing knife |
| **MacBrover** | Sticky dynamite | Explosive turkey decoy | Barrel toss / bash |
| **Ash Brolliams** | Heavy shotgun | Molotov napalm | Chainsaw (cuts terrain & enemies) |
| **Snibro** | Wall-piercing sniper rifle | Airstrike carpet bombing | Tactical knife |

---

## Co-op (2–3 Players)

3 co-op raids with friendly fire enabled and end-of-mission stats.

- **Direct UDP / LAN (no Steam required):**
  1. Launch with `--lan`, or open **Online Co-op Missions** and press `[TAB]` to switch to `UDP LAN`.
  2. Host presses `[H]` (listens on UDP port `27015`).
  3. Clients press `[J]` and enter the host's IP (local network, or a virtual LAN such as ZeroTier / Tailscale / Radmin VPN).
- **Steamworks P2P (optional):** Place the Steamworks SDK runtime next to the binary to use Steam lobbies (defaults to AppID `480`).

Detailed instructions and firewall/NAT notes: [docs/COOP_MULTIPLAYER.md](docs/COOP_MULTIPLAYER.md).

---

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move / Aim | `A` `D` or `←` `→` | Left Stick / D-Pad |
| Climb / Crouch | `W` `S` or `↑` `↓` | Left Stick / D-Pad |
| Jump / Double-Jump / Wall-Jump | `Space` / `Z` / `K` | `A` (South) |
| Primary Fire | `J` / `X` / `F` | `X` (West) / `RT` |
| Special Ability | `L` / `C` / `E` | `Y` (North) / `RB` |
| Melee / Chainsaw / Barrel Toss | `H` / `V` / `Shift` | `B` (East) / `LB` |
| Taunt | `Q` / `T` | `LT` |
| Advance / Skip Cutscene | `Space` / `Click` / `Esc` | `A` / `Start` |
| Pause / Options | `Esc` | `Start` |
| Toggle Fullscreen | `F11` / `Alt+Enter` / `Cmd+F` | — |
| Performance Overlay | `F9` | — |

<details>
<summary>Debug hotkeys & CLI flags</summary>

- **In-game debug keys:** `F1` Hitboxes & FPS · `F2` Swap character · `F3` God mode · `F4` Warp to boss/evac · `F5` New seed · `F6` Toggle CRT · `F9` Telemetry overlay
- **CLI flags:**
  - `--lan` — Start directly in UDP LAN co-op mode
  - `--benchmark` — Run headless 600-tick simulation, sky cache, and frustum culling benchmark
  - `--autotest-shots` — Capture all 38 verification screenshots into `build/autotest_shots/`

</details>

---

## Build from Source

Requires **Odin (`dev-2026-12` or newer)** with its bundled `vendor:raylib`.

> **Lightweight repository + release asset pack:** Binary artwork and audio (~172 MB compressed) are distributed via GitHub Releases (`brocalypse-assets-v1.0.0.tar.gz`) rather than tracked in Git, keeping `main` lightweight (~2.5 MB of code and preview screenshots). Fetch assets once after cloning:
> ```bash
> git clone --single-branch --branch main https://github.com/M1XXRON/brocalypse-now.git
> cd brocalypse-now
> ./scripts/fetch_assets.sh      # macOS / Linux (verifies SHA-256)
> # .\scripts\fetch_assets.ps1   # Windows PowerShell
> ```

### macOS
```bash
odin test src                  # 19 unit tests (0 leaks)
./build.sh release             # Release binary -> ./brocalypse_now
./brocalypse_now
./package_macos.sh universal   # Signed arm64 + x86_64 .app / .dmg / .zip
```

### Windows (PowerShell)
```powershell
odin test src -define:RAYLIB_SHARED=true
.\build.bat release
.\brocalypse_now.exe
.\package_windows.ps1          # Produces dist\BrocalypseNow-Windows-x64.zip
```

### Linux / SteamOS
```bash
# Ubuntu / Debian dependencies
sudo apt-get install -y libasound2-dev libx11-dev libxrandr-dev libxi-dev \
    libgl1-mesa-dev libglu1-mesa-dev libxcursor-dev libxinerama-dev

odin test src
./build.sh release && ./brocalypse_now
./package_linux.sh             # Produces dist/BrocalypseNow-Linux-x64.tar.gz
```

Full build, cross-check, and packaging details: [docs/BUILDING.md](docs/BUILDING.md).

---

## Documentation

- [README.ru.md](README.ru.md) — Russian overview
- [docs/INSTALLATION.md](docs/INSTALLATION.md) — Setup for macOS, Windows, Linux, Steam Deck, and save paths
- [docs/COOP_MULTIPLAYER.md](docs/COOP_MULTIPLAYER.md) — LAN, ZeroTier/Tailscale/Radmin VPN, port forwarding, and Steamworks setup
- [docs/BUILDING.md](docs/BUILDING.md) — Building, testing, benchmarking, and packaging
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Module layout (`src/`), rendering pipeline, and engine notes
- [CHANGELOG.md](CHANGELOG.md) — Release history
- [CONTRIBUTING.md](CONTRIBUTING.md) — Contribution guidelines

---

## License

Dual license — see [LICENSE](LICENSE):
- **Source code (`src/`, `tools/`, build scripts):** MIT License.
- **Game assets (`assets/`, artwork, sprites, music, voiceovers, comics):** All Rights Reserved © 2026 Micheilo (`M1XXRON`).
