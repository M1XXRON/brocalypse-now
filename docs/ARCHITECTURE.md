# Engine Architecture

**Brocalypse Now** is a single-binary 2D game written in **Odin** using `vendor:raylib` (Raylib 6.2). All gameplay code lives in `package main` (split into focused files by responsibility) with a separate `src/net` package for networking. Visual effects use standard 2D Raylib draw calls rather than custom GLSL shaders to keep driver behavior uniform across macOS, Windows, Linux, and Proton.

---

## 1. Repository & Module Layout

```text
brocalypse-now/
├── src/                        # Odin source (~20k LOC across 33 files)
│   ├── main.odin               # Entry point, fixed-timestep loop, focus throttling, CLI flags
│   ├── types.odin              # Data structures, enums, Graphics_Settings, fixed entity pools
│   ├── world.odin              # 32×32 destructible tile grid, fire/crater physics, O(1) sky_top_y cache
│   ├── levelgen.odin           # Deterministic procedural generator (40 solo levels + 3 co-op raids)
│   ├── world_dressing.odin     # Biome decors, foreground turf grounding, props, village critters
│   ├── bros.odin               # 6 playable characters, animation state machine, wall-climb & flips
│   ├── enemies.odin            # 24 act-themed enemy classes, alert/line-of-sight/fire-panic AI
│   ├── bosses.odin             # 8 multi-phase bosses and evacuation chopper loop
│   ├── projectiles.odin        # Projectiles, bullet deflection, airstrikes, railguns, explosions
│   ├── particles.odin          # Pooled particles, gibs, shell casings, blood splatters, VFX bursts
│   ├── render.odin             # Main render pipeline, frustum bounds, grounding helpers, weather
│   ├── render_world.odin       # Parallax backgrounds, tileset rendering, mission core, props, decors
│   ├── render_actors.odin      # Player, enemy, boss, and evacuation chopper sprite rendering
│   ├── render_fx_hud.odin      # Projectiles, particles, explosions, gibs, lights, floating text, HUD
│   ├── sprites.odin            # Preloaded 134-texture sprite/atlas registry + live filter switching
│   ├── fonts.odin              # Bungee / Silkscreen / Chakra Petch font loading & outlined text helpers
│   ├── graphics_settings.odin  # Presets, Display Apply/15s Revert state machine, GPU CRT, [F9] telemetry
│   ├── options_ui.odin         # 4-tab Options screen with live animated engine preview viewport
│   ├── ui.odin                 # UI screen router, shared widget primitives, main menu, input helpers
│   ├── ui_menus.odin           # Solo campaign select, co-op lobby, pause overlay, controls roster
│   ├── ui_mission_end.odin     # Mission complete debriefing/fireworks and mission failed screens
│   ├── codex_options.odin      # 4-tab Codex (Squad, Bestiary, Story Archive, Achievements)
│   ├── audio.odin              # 13 OST tracks, pooled SFX, announcer & 123 preloaded story WAVs
│   ├── story_data.odin         # 41-scene storyline script and character voice mappings
│   ├── story_cutscene.odin     # Animated comic cutscene player with audio-driven beat pacing
│   ├── intro.odin              # Pre-menu animated intro sequence
│   ├── campaign.odin           # 4-Act progression, difficulty scaling, scoring
│   ├── achievements.odin       # 20 achievements tracker & HUD toast notifications
│   ├── input.odin              # Unified Keyboard + Gamepad input polling
│   ├── save.odin               # OS-native save paths (%APPDATA% / Application Support / XDG)
│   ├── debug.odin              # Debug overlays (F1–F6) and hitboxes
│   ├── net_session.odin        # Co-op session management (2–3P friendly fire & revives)
│   ├── net/
│   │   ├── protocol.odin       # Binary packet serialization
│   │   ├── udp_transport.odin  # Cross-platform core:net UDP transport (port 27015)
│   │   └── steam_ffi.odin      # Dynamic Steamworks Flat C API loader
│   └── tests.odin              # 19 unit tests (verified with Odin's tracking allocator, 0 leaks)
├── assets/                     # Sprites, tilesets, parallax layers, fonts, OST, SFX & story WAVs
├── tools/                      # Offline Python scripts (sprite baking, comic assembly, VO rendering)
├── docs/                       # Player/developer guides and README screenshots
├── build.sh / build.bat        # Local debug/release build scripts
├── package_macos.sh            # Universal2 (arm64 + x86_64) .app / .dmg / .zip packager
├── package_windows.ps1         # Windows x64 .zip packager
├── package_linux.sh            # Linux x64 / SteamOS .tar.gz packager
└── .github/workflows/          # 3-OS CI tests & release packaging workflows
```

---

## 2. Key Engine Notes

### Camera Frustum Culling (`src/render.odin`, `src/render_*.odin`)
- Computes world-space `Render_View_Bounds` once per frame from camera zoom and viewport size.
- Decors, props, critters, gibs, enemies, projectiles, particles, explosions, VFX bursts, death anims, and dynamic lights check `view_in_bounds(...)` before drawing (typically culling ~78–83% of off-screen objects on full campaign maps; live counters are shown in the `[F9]` overlay).

### `O(1)` Sky Heightmap Cache & Active Tile FX Bounds (`src/world.odin`)
- `sky_top_y` caches the topmost solid tile per column and updates incrementally when tiles are destroyed, placed, or shifted by crater gravity, avoiding repeated vertical scans (verified against a full scan in `tests.odin`).
- `world_update` tracks `active_fx_count` and tight active tile bounds so fire and tile physics skip idle areas.

### Single-Draw-Call CRT Scanlines (`src/graphics_settings.odin`)
- Generates a small tiled scanline texture once and draws it across the viewport in a single `DrawTexturePro` call instead of drawing per-row rectangles.

### macOS Retina (`WINDOW_HIGHDPI`) Scaling (`src/render.odin`)
- In Raylib 6.2 on macOS Retina (`rw > sw`), `rl.BeginMode2D(cam)` resets `screenScale` to identity.
- Logical `cam` (`sw × sh`) is used for tile culling and `rl.GetWorldToScreen2D`, while `render_cam` (`offset = {rw*0.5, rh*0.5}`, `zoom = zoom * dpi_scale`) is passed to `rl.BeginMode2D` on `ODIN_OS == .Darwin`.

### Focus & Power Management (`src/main.odin`, `src/audio.odin`)
- Auto-pauses solo gameplay when the window loses focus or is minimized (co-op sessions stay running).
- Throttles background rendering to ~20 FPS and optionally mutes audio while unfocused.

---

## 3. Audio & Story Dialogue System

- All 13 music tracks, combat SFX, announcer callouts, and 123 story dialogue clips (`assets/audio/vo/story/s00_b0.wav` .. `s40_b2.wav`) are preloaded at startup to avoid streaming hitches during combat or Codex browsing.
- `story_cutscene.odin` uses each clip's WAV duration (captured via `LoadWave` at load time) to pace typewriter text and hold beats until speech finishes, with `[SPACE / CLICK]` to advance and `[ESC]` to skip.
