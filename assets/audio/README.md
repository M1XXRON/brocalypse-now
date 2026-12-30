# Audio Assets (`assets/audio/`)

All game audio is loaded at startup from pre-rendered 16-bit PCM `.wav` files organized by category (no procedural audio synthesis at runtime):

| Directory | Files | Size | Contents |
|---|---:|---:|---|
| `music/` | 13 `.wav` | ~60 MB | Menu, intro, victory, 4 biome tracks, boss/evac track, and 5 comic cutscene tracks |
| `sfx/` | 76 `.wav` | ~4.7 MB | Weapons, explosions, impacts, tile destruction, loops (chainsaw, chopper, propane), UI clicks, alerts (`sfx_manifest.json`) |
| `vo/` | 68 `.wav` | ~6 MB | Monster Announcer callouts, boss roars, achievement announcements, character barks, and enemy chatter (`vo_manifest.json`) |
| `vo/story/` | 123 `.wav` | ~21 MB | Full word-for-word spoken dialogue for all 41 story scenes × 3 beats (`story_lines_manifest.json`) |

## Offline Generation & Mastering Scripts

Audio assets are generated and mastered offline via the Python pipelines in `tools/`:
- `tools/render_announcer_vo.py` — Monster Announcer VO synthesis & DSP mastering
- `tools/render_boss_ach_vo.py` — Boss & achievement VO lines
- `tools/render_all_story_dialogue.py` — 123 per-beat story dialogue clips across all 8 character voices
- `tools/render_biome_music.py` — Biome and cutscene soundtrack rendering

## Replacing Audio Locally

To swap a sound, music track, or voice line during local development, replace the corresponding `.wav` file in `music/`, `sfx/`, `vo/`, or `vo/story/` keeping the same filename (see `src/audio.odin` for the exact loaded paths).
