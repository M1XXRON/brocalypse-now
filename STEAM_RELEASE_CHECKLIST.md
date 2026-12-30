# BROCALYPSE NOW — Steamworks Release Checklist

## 1. Switch from Test AppID (`480`) to Your Production Steam AppID
1. Download the official **Steamworks SDK** from Steamworks Partner and place the runtime libraries into:
   - Windows x64: `third_party/steamworks/redistributable_bin/win64/steam_api64.dll`
   - macOS: `third_party/steamworks/redistributable_bin/osx/libsteam_api.dylib`
   - Linux: `third_party/steamworks/redistributable_bin/linux64/libsteam_api.so`
2. Put your numeric Steam AppID into:
   - `steam_appid.txt` (remove before uploading the final Steam Depot, or keep only for local testing)
   - `src/net/steam_ffi.odin` -> `STEAM_PRODUCTION_APP_ID :: u32(<YOUR_APP_ID>)`
   *(When `STEAM_PRODUCTION_APP_ID > 0`, the game calls `SteamAPI_RestartAppIfNecessary` automatically before opening the window. Pass `--dev` or `--lan` during local development to bypass it.)*

## 2. Steam Achievements Configuration (20 API Names)
Create these exact 20 Achievement API Names in **Steamworks Partner -> Stats & Achievements -> Achievements** (every unlock in-game automatically calls `ISteamUserStats::SetAchievement` + `StoreStats`, and offline unlocks sync automatically on launch):

| # | Steam API Name | Display Title | Description |
|---|---|---|---|
| 1 | `ACH_FIRST_BLOOD` | FIRST BLOOD | Eliminate your first enemy soldier in combat. |
| 2 | `ACH_TOTAL_DEMOLITION` | TOTAL DEMOLITION | Destroy 500+ terrain tiles across your career. |
| 3 | `ACH_LIBERATION_SQUAD` | LIBERATION SQUAD | Rescue 5 Bros from enemy POW cages. |
| 4 | `ACH_CRYO_SHATTERED` | CRYO SHATTERED | Defeat an Act 2 Cryo unit or survive a cryo freeze. |
| 5 | `ACH_DRONE_SWATTER` | DRONE SWATTER | Blast an Act 3 Flying Sawblade Drone out of the sky. |
| 6 | `ACH_IRON_BOAR` | IRON BOAR SCRAPPED | Destroy the Act 1 Iron Boar Armored Guntruck. |
| 7 | `ACH_VIPER_DOWN` | CHOPPER DOWN | Shoot down the Act 1 Viper Huey War-Chopper. |
| 8 | `ACH_IRONCLAD_CRUSHED` | IRONCLAD CRUSHED | Obliterate the Act 2 Ironclad Tank MK-IV. |
| 9 | `ACH_AVALANCHE_MELTED` | AVALANCHE MELTED | Shatter Glacier Drill-Mech Avalanche in Act 2. |
| 10 | `ACH_FLAME_BARGE_SUNK` | FLAME-BARGE SUNK | Sink the Act 3 Flame-Barge Destroyer. |
| 11 | `ACH_SKY_REAPER` | SKY REAPER | Bring down the Apocalypse Gunship MK-II. |
| 12 | `ACH_GOLIATH_FELLED` | GOLIATH FELLED | Silence Siege Rail-Cannon Goliath in Act 4. |
| 13 | `ACH_OMEGA_SLAYER` | OMEGA SLAYER | Defeat Omega-Mech Dreadnought & General Ironclaw! |
| 14 | `ACH_COOL_GUYS` | COOL GUYS DON'T LOOK | Trigger 25+ massive explosions across your career. |
| 15 | `ACH_DEFLECT_MASTER` | DEFLECT MASTER | Deflect an enemy projectile with The Brode's Katana. |
| 16 | `ACH_UNTOUCHABLE_BRO` | UNTOUCHABLE BRO | Complete any mission without losing a single Bro. |
| 17 | `ACH_RANK_S_PLUS` | S+ FREEDOM LEGEND | Earn the legendary S+ Rank on any mission. |
| 18 | `ACH_HARDCORE_HERO` | HARDCORE HERO | Complete any mission on HARDCORE difficulty. |
| 19 | `ACH_FRIENDLY_FIRE_MVP` | FRIENDLY FIRE MVP | Accidentally blast a fellow Bro in friendly fire. |
| 20 | `ACH_ONE_MAN_ARMY` | ONE-MAN ARMY | Rack up 100 career enemy eliminations. |

## 3. Steam Auto-Cloud Save Paths (All 3 Operating Systems)
Configure **Steamworks Partner -> Steam Cloud -> Auto-Cloud** with:
- **Windows:** Root `WinAppDataRoaming` -> Subdirectory `BrocalypseNow` -> Pattern `brocalypse_save.json`
- **macOS:** Root `MacAppSupport` -> Subdirectory `BrocalypseNow` -> Pattern `brocalypse_save.json`
- **Linux / SteamOS (Steam Deck):** Root `LinuxXdgDataHome` -> Subdirectory `BrocalypseNow` -> Pattern `brocalypse_save.json`

## 4. Release Hygiene & Store Page
- **Debug Cheats (`F1–F5`):** Disabled by default in Release builds (enabled only in `ODIN_DEBUG` or via `--dev`). Only `F6` (CRT Overlay), `F9` (FPS Telemetry), and `F11` (Fullscreen) remain active for players.
- **Automated 3-OS CI Builds:** Push a git tag `v1.0.0` (or trigger **Build Windows, macOS & Linux Releases** manually in GitHub Actions) to build & test `BrocalypseNow-Windows-x64.zip`, `BrocalypseNow-macOS-universal.dmg/.zip`, and `BrocalypseNow-Linux-x64.tar.gz`.
- **Valve AI-Generated Content Disclosure:** Complete the Steam store questionnaire noting pre-generated 2K pixel art assets and locally generated voiceover/music tracks.
