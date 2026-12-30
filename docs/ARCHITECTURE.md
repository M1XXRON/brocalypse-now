# 🏗️ Engine Architecture & Technical Overview

**BROCALYPSE NOW** is built as a single-binary, data-oriented 2D game engine in **Odin + `vendor:raylib` 6.2** with zero custom GLSL shaders (guaranteeing rock-solid driver stability across macOS Metal/OpenGL, Windows, Linux, and Proton/Steam Deck).

---

## 1. Repository Layout

```text
brocalypse-now/
├── src/                        # Pure Odin game & engine source (27 modules)
│   ├── main.odin               # Entry point, game loop, Alt-Tab power saving, CLI (--lan/--benchmark/--autotest-shots)
│   ├── types.odin              # Core POD structs, enums, Graphics_Settings, entity pools
│   ├── world.odin              # Destructible 32×32 tile grid, fire/crater gravity, O(1) sky_top_y cache
│   ├── levelgen.odin           # Deterministic procedural generator for 40 Solo levels + 3 Co-op Raids
│   ├── world_dressing.odin     # Biome decors, foreground turf grounding, props, critters
│   ├── bros.odin               # 6 playable Bros, 16-frame anim state machine, wall-climb & double-jump flip
│   ├── enemies.odin            # 24 Act-themed enemies + 8 multi-phase bosses + AI state machines
│   ├── projectiles.odin        # Bullets, rockets, katana deflection, airstrikes, railguns, explosions
│   ├── particles.odin          # Pooled particles, gibs, shell casings, blood splatters, VFX bursts
│   ├── render.odin             # Layered 2K Hi-Bit renderer, camera frustum culling, Retina DPI scaling
│   ├── sprites.odin            # Preloaded 134-texture 2K atlas/sheet manager + live texture filtering
│   ├── fonts.odin              # Custom Bungee / Silkscreen / Chakra Petch 2K arcade font renderer
│   ├── graphics_settings.odin  # AAA presets, Display Apply/15s Revert state machine, GPU CRT, [F9] telemetry
│   ├── options_ui.odin         # 4-tab AAA Options UI with live animated 2K engine preview viewport
│   ├── audio.odin              # 13 OST tracks, pooled SFX, Monster Announcer + 123 preloaded story WAVs
│   ├── story_data.odin         # 41-scene OP: BRO-CLONE RECKONING script & character voice mapping
│   ├── story_cutscene.odin     # Animated 3-panel 2K comic engine with zero-cutoff audio-driven pacing
│   ├── intro.odin              # Pre-menu animated 2K assault & title slam intro sequence
│   ├── campaign.odin           # 4-Act progression, difficulty scaling, scoring & victory flow
│   ├── codex_options.odin      # 4-tab Bro Codex (Squad, Bestiary, Story Archive, Achievements)
│   ├── achievements.odin       # 20 Arcade Achievements tracker & golden 80s toast popups
│   ├── ui.odin                 # Main menu, campaign map, HUD, pause & mission summary screens
│   ├── input.odin              # Unified Keyboard + Gamepad input abstraction
│   ├── save.odin               # 3-OS native save paths (%APPDATA% / Application Support / XDG)
│   ├── debug.odin              # Debug overlays (F1–F6) & hitboxes
│   ├── net_session.odin        # Co-op session orchestration (2–3P Friendly Fire & revives)
│   ├── net/
│   │   ├── protocol.odin       # Binary packet serialization
│   │   ├── udp_transport.odin  # Cross-platform core:net UDP LAN/Direct transport (port 27015)
│   │   └── steam_ffi.odin      # Dynamic Steamworks Flat C API loader (AppID 480 / Production)
│   └── tests.odin              # 19 deterministic unit tests (0 memory leaks)
├── assets/                     # 2K Hi-Bit sprites, biome tiles, parallax, fonts, OST, SFX & 123 story WAVs
├── tools/                      # Offline Python pipelines (2K sprite baking, comic assembly, VoiceStudio VO)
├── docs/                       # Player & developer guides + 2K screenshot gallery
├── build.sh / build.bat        # Local debug/release build scripts
├── package_macos.sh            # Universal2 (arm64 + x86_64) .app / .dmg / .zip packager
├── package_windows.ps1         # Windows x64 .zip packager
├── package_linux.sh            # Linux x64 / SteamOS .tar.gz packager
└── .github/workflows/          # 3-OS CI tests & automated multi-platform release builds
```

---

## 2. Key Engine Optimizations

### Camera Frustum Culling (`src/render.odin`)
- Computes world-space `Render_View_Bounds` once per frame from the active camera zoom and viewport size.
- Every world layer — decors, destructible props, critters, gibs, enemies, projectiles, particles, explosions, VFX bursts, death anims, and dynamic additive lights — tests `view_in_bounds(...)` before issuing draw calls.
- **Measured savings:** **78%–83%** of off-screen draw calls eliminated on full campaign maps (visible live via `[F9]` `CULL:%`).

### `O(1)` Cached Sky Heightmap & Active FX Bounds (`src/world.odin`)
- `sky_top_y` caches the highest solid tile per column and updates incrementally whenever tiles are destroyed, placed, or shifted by crater gravity — replacing repeated vertical ray-scans with `O(1)` lookups (bit-exact verified in `tests.odin`).
- `world_update` tracks `active_fx_count` and tight active tile bounds so fire propagation and tile physics skip idle regions of the map.
- **Measured simulation speed (`--benchmark`):** 600 heavy combat ticks complete in **~7.2 ms** (`0.012 ms/tick`, **>83,000 sim ticks/sec**).

### Single-Draw-Call GPU CRT Scanlines (`src/graphics_settings.odin`)
- Instead of drawing hundreds of horizontal scanline rectangles per frame, the engine generates a small repeating tiled CRT scanline texture once and renders it across the entire screen in **1 GPU draw call** using `DrawTexturePro`.

### macOS Retina (`WINDOW_HIGHDPI`) Parity (`src/render.odin`, `src/main.odin`)
- In Raylib 6.2 on macOS Retina (`rw > sw`), `rl.BeginMode2D(cam)` resets `screenScale` to identity.
- The renderer preserves logical `cam` (`sw × sh`) for tile culling and `rl.GetWorldToScreen2D`, while passing a DPI-scaled `render_cam` (`offset = {rw*0.5, rh*0.5}`, `zoom = zoom * dpi_scale`) to `rl.BeginMode2D` on `ODIN_OS == .Darwin`.

### Battery & Focus Management (`src/main.odin`, `src/audio.odin`)
- Detects OS window focus / minimize state:
  - Auto-pauses **Solo Campaign** on Alt-Tab (never pauses active Co-op sessions).
  - Throttles background frame rate (~20 FPS) to keep laptop & Steam Deck fans silent.
  - Respects `MUTE IN BACKGROUND` (enabled by default).

---

## 3. Audio & 100% Word-for-Word Story VO Pipeline

- All **13 OST tracks** (80s action-metal), pooled combat SFX, Monster Announcer callouts, and all **123 story dialogue clips** (`assets/audio/vo/story/s00_b0.wav` .. `s40_b2.wav`) are preloaded cleanly to eliminate mid-combat or Codex hitching.
- During cutscenes (`src/story_cutscene.odin`), each beat measures its exact WAV duration via `LoadWave` at load time, paces the typewriter captions to match spoken delivery, and holds the beat until speech completes (with instant `[SPACE / CLICK]` skip-to-next-beat or `[ESC]` skip-scene).
- Offline generation and mastering scripts live in `tools/` (`render_all_story_dialogue.py`, `render_announcer_vo.py`, `render_biome_music.py`, `bake_hibit_2k_sprites.py`).
