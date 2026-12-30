# Changelog

All notable milestones and changes in **BROCALYPSE NOW — 2K Hi-Bit Edition**.

---

## [v1.0.0] — 2026-12-30 — Initial Public Release

### Campaign, Combat & Content
- **4-Act × 10-Level Solo Campaign (40 Levels)** across 4 distinct visual biomes:
  - *Act 1 — Vietnam Jungle*: Iron Boar Guntruck (Lv.5), Viper Huey War-Chopper (Lv.10).
  - *Act 2 — Iron Peak (Alpine Cryo Base)*: Ironclad Tank MK-IV (Lv.5), Glacier Drill-Mech *Avalanche* (Lv.10), Cryo slow/shatter hazards.
  - *Act 3 — Midnight Refinery (Oil Rig & Port)*: Flame-Barge Destroyer (Lv.5), Apocalypse Gunship MK-II (Lv.10), napalm fires & sawblade drones.
  - *Act 4 — General's Citadel (Volcanic Fortress)*: Siege Rail-Cannon *Goliath* (Lv.5), Omega-Mech Dreadnought (Lv.10 Final Boss) + Grand Epilogue.
- **3 Online Co-op Raids (2–3 Players)** with Full Friendly Fire, POW cage teammate revives, UDP LAN transport, Steamworks P2P lobby FFI, and `FRIENDLY FIRE MVP` post-match awards.
- **6 Playable Bros** (`Rambro`, `Commando Bro`, `The Brode`, `MacBrover`, `Ash Brolliams`, `Snibro`) with 16-frame 2K Hi-Bit animations, acrobatic double-jump flips, wall climbing, and unique specials/melees.
- **24 Act-Themed 2K Enemies** (6 bespoke classes per Act) with 8-frame animations and destructible terrain interaction.
- **4-Tab Bro Codex** (Squad, 24 Enemies & 8 Bosses Bestiary with roar audition, 41-Scene Story Archive, 20 Arcade Achievements) + **3 Difficulty Modes** (`RECRUIT`, `CLASSIC BRO`, `HARDCORE`).

### Story & Audio Engine
- **41 Animated 2K Comic Scenes** (13 full 3-panel cutscenes + 28 tactical mini-cuts) for *OP: BRO-CLONE RECKONING*.
- **100% Word-for-Word Voiceover:** All **123 dialogue beats** fully voiced across **8 character voices** (all 6 Bros + Monster HQ Commander + Cyborg General Ironclaw) with zero-cutoff audio-driven pacing and synchronized typewriter captions.
- **13 Original 80s Action-Metal OST Tracks** + full weapon/explosion/destruction SFX + Monster Announcer VO (`MISSION ACCOMPLISHED!`, `BRO DOWN!`, `LIBERATED!`).

### AAA Graphics Settings & Cross-Platform Optimization
- **4-Tab AAA Options Suite (`DISPLAY | GRAPHICS | AUDIO | GAMEPLAY`)** with live animated 2K engine preview, `PERFORMANCE IMPACT` badges, and 15-second Display Apply/Auto-Revert confirmation modal.
- **20+ Engine-Wired Settings:** Presets (`LOW`–`ULTRA` + `CUSTOM`), Windowed/Borderless/Fullscreen, `720p`–`4K` resolutions, V-Sync, FPS cap, live `.POINT`/`.BILINEAR` texture filter switching across 134 textures, particles, dynamic lighting, weather, parallax, gore, hitstop, screen shake, brightness, 1-draw-call GPU CRT scanlines, and `[F9]` Performance Telemetry Overlay.
- **Engine & Battery Optimizations:**
  - Camera frustum culling (`78–83%` off-screen draw calls eliminated).
  - `O(1)` cached `sky_top_y` heightmap & tight active-tile FX bounds (`0.012 ms/tick` combat benchmark).
  - Smart Desktop vs Steam Deck auto-detect defaults, Alt-Tab Solo auto-pause, background FPS throttle, and `MUTE IN BACKGROUND`.
- **Native 3-OS Support:** Windows x64, macOS Universal2 (`arm64 + x86_64` with Retina HighDPI parity), and Linux x64 / SteamOS with native per-OS save paths (`%APPDATA%` / `Application Support` / `$XDG_DATA_HOME`).
- **Quality Assurance:** 19/19 Odin unit tests passing with 0 memory leaks, headless `--benchmark`, and 38 automated Retina QA shots (`--autotest-shots`).
