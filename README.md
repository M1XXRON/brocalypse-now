<div align="center">

[![English](https://img.shields.io/badge/Language-🇬🇧_English-d93829?style=for-the-badge)](README.md)
[![Русский](https://img.shields.io/badge/Язык-🇷🇺_Русский-1f2937?style=for-the-badge)](README.ru.md)

<br/>

<img src="docs/screenshots/01_hero_banner.jpg" alt="BROCALYPSE NOW — 2K Hi-Bit Edition Banner" width="100%"/>

# 🦅 BROCALYPSE NOW — 2K Hi-Bit Edition

**Over-the-top 80s Action-Arcade Destructible Run-and-Gun built from scratch in Odin + Raylib 6.2**

[![Release](https://img.shields.io/github/v/release/M1XXRON/brocalypse-now?style=flat-square&color=d93829&label=Release)](https://github.com/M1XXRON/brocalypse-now/releases/latest)
[![Build & Test CI](https://img.shields.io/github/actions/workflow/status/M1XXRON/brocalypse-now/ci.yml?style=flat-square&label=3-OS%20CI)](https://github.com/M1XXRON/brocalypse-now/actions/workflows/ci.yml)
[![Language](https://img.shields.io/badge/Engine-Odin_%2B_Raylib_6.2-1d4ed8?style=flat-square)](https://odin-lang.org/)
[![Platforms](https://img.shields.io/badge/Platforms-Windows_%7C_macOS_Universal2_%7C_Linux_SteamOS-16a34a?style=flat-square)](#download--play)
[![License](https://img.shields.io/badge/License-MIT_Code_%2B_ARR_Assets-f59e0b?style=flat-square)](LICENSE)

[**Download & Play**](#-download--play) •
[**Features**](#-key-features) •
[**Screenshots**](#-screenshots) •
[**6-Bro Squad**](#-meet-the-6-bro-squad) •
[**Online Co-op**](#-online--lan-co-op-23-players) •
[**Controls**](#-controls--hotkeys) •
[**Build from Source**](#-build--test-from-source)

</div>

---

## 🔥 What is BROCALYPSE NOW?

**BROCALYPSE NOW** is a high-octane, Broforce-inspired 2D destructible run-and-gun action game written in pure **Odin** with `vendor:raylib 6.2` and zero external engine bloat.

Every tile can be blown to pieces. Every mission has a voiced animated comic briefing. Every act brings brand-new themed enemy armies, multi-phase bosses, heavy 80s action-metal riffs, and a booming Broforce/Kratos-style Monster Announcer screaming **`MISSION ACCOMPLISHED!`**

### Core Numbers
| Metric | Value |
|---|---|
| **Campaign Content** | **40 Solo Levels** (4 Acts × 10 Levels) + **3 Co-op Raids** (2–3P) |
| **Playable Heroes** | **6 Unique Bros** with 16-frame 2K Hi-Bit animations & double-jump flips |
| **Enemy Roster** | **24 Act-Themed 2K Enemies** + **8 Multi-Phase 2K Bosses** |
| **Story & Voiceover** | **41 Animated 2K Comic Scenes** with **123/123 word-for-word spoken lines** (8 unique character voices) |
| **Audio Engine** | **13 Original 80s Action-Metal OST tracks** + full SFX + Monster Announcer VO |
| **Simulation Speed** | **83,000+ sim ticks/sec** (`0.012 ms/tick`), **78–83%** frustum-culled draw calls, **19/19** leak-free unit tests |

---

## 📦 Download & Play

Grab the ready-to-play build for your OS from [**GitHub Releases (v1.0.0)**](https://github.com/M1XXRON/brocalypse-now/releases/latest):

| Platform | Package | Architectures | Quick Start |
|---|---|---|---|
| **macOS** | `BrocalypseNow-macOS-universal.dmg` / `.zip` | **Universal2** (Apple Silicon M1–M4 + Intel) | Drag `Brocalypse Now.app` to Applications. First launch: Right-click → **Open** (see [Installation Guide](docs/INSTALLATION.md#macos)). |
| **Windows** | `BrocalypseNow-Windows-x64.zip` | **x64** (Windows 10 / 11) | Extract anywhere and run `brocalypse_now.exe`. |
| **Linux / SteamOS** | `BrocalypseNow-Linux-x64.tar.gz` | **x64** (Ubuntu, Arch, Fedora, Steam Deck) | Extract and run `./run.sh` (or add `run.sh` as a Non-Steam Game on Steam Deck). |

> 📖 **Detailed setup, macOS Gatekeeper fix, Steam Deck setup & save file locations:** read [**docs/INSTALLATION.md**](docs/INSTALLATION.md).

---

## ⚡ Key Features

### 🌍 4 Theaters of War (40 Levels + 8 Bosses)
Each act replaces the enemy army with 6 bespoke act-themed enemy classes, weather systems, destructible props, and two multi-phase bosses:
1. **Act 1 — Vietnam Jungle:** Guerilla troopers, mortar teams, attack dogs → **Iron Boar Guntruck** (Lv.5) & **Viper Huey War-Chopper** (Lv.10).
2. **Act 2 — Iron Peak (Alpine Cryo Base):** Cryo-freezing snow troopers, alpine snipers, frost hounds → **Ironclad Tank MK-IV** (Lv.5) & **Glacier Drill-Mech *Avalanche*** (Lv.10).
3. **Act 3 — Midnight Refinery (Oil Rig & Port):** Pyro flamers, napalm hazards, flying sawblade drones → **Flame-Barge Destroyer** (Lv.5) & **Apocalypse Gunship MK-II** (Lv.10).
4. **Act 4 — General's Citadel (Volcanic Fortress):** Cover-piercing railgun snipers, lava droids, hellhound mechs → **Siege Rail-Cannon *Goliath*** (Lv.5) & **Omega-Mech Dreadnought** (Lv.10 Final Boss) + **Grand Victory Epilogue**!

### 🎬 Full Voiced Storyline — *OP: BRO-CLONE RECKONING*
- **13 full 3-panel 2K animated comic cutscenes** (act intros, minibosses, act bosses, and the Grand Epilogue) + **28 tactical comic mini-cuts** between levels.
- **100% Word-for-Word Voiceover:** All **123 dialogue lines** are fully voiced across **8 distinct voices** (all 6 playable Bros + Monster HQ Commander + Cyborg General Ironclaw) with zero-cutoff audio-driven pacing and synced typewriter captions.

### 🖥️ AAA PC Graphics Settings & Engine Optimization
- **4-Tab AAA Options Suite (`DISPLAY | GRAPHICS | AUDIO | GAMEPLAY`)** with a **live animated 2K engine preview viewport**, `PERFORMANCE IMPACT` badges, and a **15-second Display Apply / Auto-Revert confirmation modal**.
- **20+ Real Engine Knobs:** Presets (`LOW` / `MEDIUM` / `HIGH` / `ULTRA` / `CUSTOM`), Windowed / Borderless / Fullscreen, Resolutions (`720p` to `4K`), V-Sync & FPS Caps (`30`–`240` / `UNLIMITED`), Texture Filter (`CRISP PIXEL` vs `SMOOTH BILINEAR` across all 134 textures), Particles, Dynamic Lights, Weather, Weather/Parallax, Gore, Hitstop, Brightness, Single-Draw-Call GPU CRT Scanlines, and **`[F9]` Live Performance Telemetry Overlay**.
- **Smart Auto-Detect & Power Saving:** Automatically configures desktop (`≥1080p`) vs Steam Deck (`≤840p`) defaults, auto-pauses Solo on Alt-Tab, throttles background FPS to save laptop/Deck battery, and supports `MUTE IN BACKGROUND`.
- **Cross-Platform Engine Core:** Camera frustum culling (`78–83%` off-screen draws eliminated), `O(1)` cached sky heightmap, native 3-OS save directories (`%APPDATA%` / `Application Support` / `$XDG_DATA_HOME`), and Retina HighDPI parity on macOS.

### 📚 4-Tab Bro Codex, Difficulty Modes & Achievements
- **3 Difficulty Modes:** `RECRUIT` (6 lives), `CLASSIC BRO` (4 lives), `HARDCORE` (3 lives, faster/tougher enemies & bosses, `+30% Freedom Score`).
- **Bro Codex:** Animated 6-Bro Squad showcase, 24 Enemies & 8 Bosses bestiary with boss roar audition, 41-Scene Story & Comic Archive with 1-click replay, and **20 Arcade Achievements** with live golden 80s toast popups.

---

## 🖼️ Screenshots

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/02_main_menu.jpg" alt="Main Menu 2K"/>
      <p align="center"><b>Main Menu & 6-Bro Lineup</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/03_act1_jungle_combat.jpg" alt="Act 1 Jungle Destructible Combat"/>
      <p align="center"><b>Act 1 — Destructible Vietnam Jungle & Gore</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/04_act1_viper_chopper_boss.jpg" alt="Act 1 Boss Viper Huey Chopper"/>
      <p align="center"><b>Act 1 Boss — Viper Huey War-Chopper</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/05_act2_iron_peak_boss.jpg" alt="Act 2 Boss Glacier Drill-Mech Avalanche"/>
      <p align="center"><b>Act 2 Boss — Glacier Drill-Mech Avalanche</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/06_act3_refinery_boss.jpg" alt="Act 3 Boss Apocalypse Gunship MK-II"/>
      <p align="center"><b>Act 3 Boss — Apocalypse Gunship MK-II</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/07_act4_omega_mech_final_boss.jpg" alt="Act 4 Final Boss Omega-Mech Dreadnought"/>
      <p align="center"><b>Act 4 Final Boss — Omega-Mech Dreadnought</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/08_story_comic_cutscene.jpg" alt="2K Animated Story Comic Cutscene"/>
      <p align="center"><b>41 Animated 2K Comic Cutscenes (123 Voiced Lines)</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/09_aaa_graphics_options.jpg" alt="AAA PC Graphics Settings with Live 2K Preview"/>
      <p align="center"><b>AAA Graphics Settings with Live 2K Engine Preview</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/10_bro_codex.jpg" alt="4-Tab Bro Codex"/>
      <p align="center"><b>4-Tab Bro Codex & Achievement Archive</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/11_crt_and_telemetry.jpg" alt="CRT Scanlines & F9 Performance Telemetry"/>
      <p align="center"><b>GPU CRT Scanlines & [F9] Performance Telemetry</b></p>
    </td>
  </tr>
</table>

---

## 💪 Meet the 6-Bro Squad

Rescue POW cages mid-level to gain `+1 Life` and swap to a random Bro (or revive fallen squadmates in Co-op):

| Bro | Primary Weapon | Special Ability | Melee | Signature Playstyle |
|---|---|---|---|---|
| **Rambro** | M60 Heavy Machine Gun | Frag Grenade | Combat Knife | High fire-rate suppression & terrain shredding |
| **Commando Bro** | Heavy Bazooka | Homing Mini-Rocket Salvo | Bayonet | Massive craters, splash damage & recoil jumps |
| **The Brode** | Blazing Katana *(deflects bullets!)* | Shadow Dash through enemies & walls | Throwing Knife | High-speed bullet deflection & acrobatic slicing |
| **MacBrover** | Sticky Dynamite | Explosive Turkey Decoy | Barrel Toss / Bash | Traps, lure bombs & chain-reaction chaos |
| **Ash Brolliams** | Boomstick Shotgun | Molotov Napalm Cocktail | **Chainsaw** *(cuts walls & foes)* | Close-quarters devastation & firestorms |
| **Snibro** | Armor-Piercing Sniper *(wall-pierce)* | **Airstrike Carpet Bombing** | Tactical Knife | Long-range rail-shots & calling death from above |

---

## 🤝 Online & LAN Co-op (2–3 Players)

Play **3 dedicated Co-op Raids** with **Full Friendly Fire** and end-of-mission **`FRIENDLY FIRE MVP`** awards!

- **Instant LAN / Direct UDP Mode (No Steam Required):**
  1. Launch with `./brocalypse_now --lan` (or open **ONLINE CO-OP MISSIONS** and press `[TAB]` to switch to `UDP LAN`).
  2. **Host:** Press `[H]` to start hosting on UDP port `27015`.
  3. **Friends:** Press `[J]`, enter Host IP (e.g. `192.168.x.x` on LAN, or ZeroTier / Radmin VPN / Tailscale IP over the internet), and deploy!
- **Steamworks P2P Mode (AppID 480 Spacewar):** Place the Steamworks SDK library (`steam_api64.dll` / `libsteam_api.dylib` / `libsteam_api.so`) next to the executable and invite friends directly via Steam lobbies.

> 📖 **Full step-by-step multiplayer setup (LAN, ZeroTier/Radmin VPN, port forwarding & Steamworks):** see [**docs/COOP_MULTIPLAYER.md**](docs/COOP_MULTIPLAYER.md).

---

## 🎮 Controls & Hotkeys

| Action | Keyboard | Gamepad (Xbox / DualSense / Steam Deck) |
|---|---|---|
| Move / Aim | `A` `D` or `←` `→` | Left Stick / D-Pad |
| Climb Walls & Ladders / Crouch | `W` `S` or `↑` `↓` | Left Stick / D-Pad |
| Jump / Double-Jump Flip / Wall-Jump | `Space` / `Z` / `K` | `A` (South) |
| Primary Weapon | `J` / `X` / `F` | `X` (West) / `RT` |
| Special Ability | `L` / `C` / `E` | `Y` (North) / `RB` |
| Melee / Chainsaw / Barrel Toss | `H` / `V` / `Shift` | `B` (East) / `LB` |
| Freedom Taunt | `Q` / `T` | `LT` |
| Advance / Skip Cutscene | `Space` / `Click` / `Esc` | `A` / `Start` |
| Pause / AAA Options | `Esc` | `Start` |
| Toggle Fullscreen | `F11` / `Alt+Enter` / `Cmd+F` | — |
| Performance Telemetry HUD | `F9` | — |

<details>
<summary><b>🛠️ Developer & Debug Hotkeys / CLI Flags</b></summary>

- **In-Game Debug Keys:** `F1` Hitboxes & FPS · `F2` Swap Bro · `F3` God Mode · `F4` Warp Boss/Evac · `F5` New Seed · `F6` Toggle CRT Scanlines · `F9` Telemetry HUD
- **CLI Flags:**
  - `--lan` — Start directly in UDP LAN multiplayer mode
  - `--benchmark` — Run headless 600-tick combat + `O(1)` sky cache + frustum culling benchmark
  - `--autotest-shots` — Render all 38 Retina/2K QA verification screenshots into `build/autotest_shots/`

</details>

---

## 🛠️ Build & Test from Source

Requires **Odin (`dev-2026-12` or newer)** with bundled `vendor:raylib` 6.2.

### macOS (Apple Silicon & Universal2)
```bash
git clone https://github.com/M1XXRON/brocalypse-now.git
cd brocalypse-now

# Run all 19 unit tests (0 memory leaks)
odin test src

# Build & run native release binary
./build.sh release && ./brocalypse_now

# Run headless engine benchmark
./brocalypse_now --benchmark

# Package signed Universal2 (arm64 + x86_64) .app, .dmg & .zip
./package_macos.sh universal
```

### Windows (PowerShell / CMD)
```powershell
git clone https://github.com/M1XXRON/brocalypse-now.git
cd brocalypse-now

# Run all 19 unit tests (shared raylib required on Windows)
odin test src -define:RAYLIB_SHARED=true

# Build release binary
.\build.bat release
.\brocalypse_now.exe

# Package Windows x64 release ZIP
.\package_windows.ps1
```

### Linux / SteamOS
```bash
# Install X11/OpenGL/ALSA dev libs (Ubuntu/Debian example)
sudo apt-get install -y libasound2-dev libx11-dev libxrandr-dev libxi-dev \
    libgl1-mesa-dev libglu1-mesa-dev libxcursor-dev libxinerama-dev

odin test src
./build.sh release && ./brocalypse_now

# Package Linux x64 / SteamOS .tar.gz
./package_linux.sh
```

> 📖 **Complete build guide, cross-platform checks, packaging & troubleshooting:** see [**docs/BUILDING.md**](docs/BUILDING.md).

---

## 📚 Documentation Index

| Document | Description |
|---|---|
| [**README.ru.md**](README.ru.md) | Полное описание проекта на русском языке |
| [**docs/INSTALLATION.md**](docs/INSTALLATION.md) | Player installation guide for Windows, macOS (Gatekeeper fix), Linux & Steam Deck + save paths |
| [**docs/COOP_MULTIPLAYER.md**](docs/COOP_MULTIPLAYER.md) | Online & LAN Co-op setup (UDP LAN, ZeroTier/Radmin VPN, port forwarding, Steamworks P2P) |
| [**docs/BUILDING.md**](docs/BUILDING.md) | Developer build, test (`19/19`), benchmark, cross-check & 3-OS packaging guide |
| [**docs/ARCHITECTURE.md**](docs/ARCHITECTURE.md) | Engine architecture, `src/` module map, 2K Hi-Bit pipeline, frustum culling & audio VO system |
| [**STEAM_RELEASE_CHECKLIST.md**](STEAM_RELEASE_CHECKLIST.md) | Steamworks release readiness, store capsules & 3-OS Auto-Cloud checklist |
| [**CHANGELOG.md**](CHANGELOG.md) | Full v1.0.0 release notes and milestones |
| [**CONTRIBUTING.md**](CONTRIBUTING.md) | Code style, PR workflow, and test invariants |

---

## 📄 License

**Dual License** — see [**LICENSE**](LICENSE) for full details:
- **Source Code (`src/`, `tools/`, scripts):** [MIT License](LICENSE#part-1-source-code--mit-license) — free to study, compile, and learn from.
- **Game Assets (`assets/`, artwork, 2K sprites, OST, voiceovers, comics & branding):** **All Rights Reserved** — © 2026 Micheilo (`M1XXRON`).
