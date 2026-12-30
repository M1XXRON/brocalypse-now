# Steamworks SDK Drop-In Guide

Place the Valve Steamworks SDK (`sdk/`) files here so BROCALYPSE NOW automatically loads Steam Lobbies, Friends Invite, and SteamNetworkingSockets at runtime (no recompile needed!).

Expected runtime binaries:
- **macOS (Universal arm64/x64):** `third_party/steamworks/redistributable_bin/osx/libsteam_api.dylib`
- **Windows (x64):** `third_party/steamworks/redistributable_bin/win64/steam_api64.dll`
- **Linux (x64):** `third_party/steamworks/redistributable_bin/linux64/libsteam_api.so`

You can also drop `libsteam_api.dylib` / `steam_api64.dll` directly next to the executable.

### Testing with AppID 480 (Spacewar)
1. Ensure Steam client is running and you are logged in.
2. `steam_appid.txt` in the project root is already set to `480` (Spacewar).
3. Launch `./brocalypse_now` -> **CO-OP MISSIONS** -> select **STEAM** transport -> **CREATE LOBBY** and invite friends or share Lobby ID!
4. To test 2–3 windows locally on one machine without multiple Steam accounts, switch transport to **UDP / LAN** in the Co-op menu (or pass `--lan`).
