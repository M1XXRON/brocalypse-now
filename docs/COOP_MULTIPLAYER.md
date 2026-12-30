# 🤝 Online & LAN Co-op Guide (2–3 Players) / Гайд по кооперативу

**BROCALYPSE NOW** supports **2 to 3 players** across **3 dedicated Co-op Raids** with:
- **Full Friendly Fire** — bullets, rockets, explosions, falling boulders, and sticky dynamite hurt everyone!
- **POW Cage Revives** — rescuing a POW cage grants `+1 Life` and revives a fallen squadmate on the spot.
- **Post-Mission Awards** — including **`FRIENDLY FIRE MVP`** and squad kill stats.
- **No Auto-Pause on Alt-Tab** — Co-op stays synchronized even if a player tabs out.

---

## Mode 1: Direct UDP / LAN Co-op (Recommended — Works Without Steam!)

Works on local Wi-Fi/Ethernet **and** over the internet using any virtual LAN (ZeroTier, Radmin VPN, Tailscale) or port forwarding.

### Step 1 — Enter UDP LAN Mode
- Launch the game normally → open **ONLINE CO-OP MISSIONS (2–3P)** → press **`[TAB]`** to switch transport to **`UDP LAN`**
- *Or* launch directly from terminal with `./brocalypse_now --lan` (`brocalypse_now.exe --lan` on Windows).

### Step 2 — Host Creates a Lobby
1. One player presses **`[H]` (HOST)**.
2. The host opens UDP port **`27015`** and displays the lobby waiting for 1–2 friends.
3. Make sure your OS firewall allows `brocalypse_now` on **UDP 27015**.

### Step 3 — Friends Join the Host
1. Friends press **`[J]` (JOIN)** and enter the Host's IP address:
   - **Same Wi-Fi / LAN:** Host's local IP (e.g. `192.168.1.42`).
     - *Find local IP on macOS:* `ipconfig getifaddr en0`
     - *Find local IP on Windows:* `ipconfig` → `IPv4 Address`
     - *Find local IP on Linux:* `hostname -I`
   - **Same PC testing:** `127.0.0.1`
   - **Over the Internet (Easiest — ZeroTier / Radmin VPN / Tailscale):**
     1. All players join the same virtual network (e.g. free **ZeroTier** or **Tailscale** for Windows+Mac+Linux, or **Radmin VPN** for Windows).
     2. Copy the Host's virtual IPv4 address (e.g. `10.147.x.x` or `100.x.y.z`) and connect on port `27015`.
   - **Over the Internet (Router Port Forwarding):** Forward **UDP port `27015`** on the Host's router to the Host's local IP, then give friends the Host's public IP.
2. Once squadmates are in the lobby, the Host starts the raid!

---

## Mode 2: Steamworks P2P Lobbies (AppID 480 Spacewar / Steam)

If you have the official Valve Steamworks SDK redistributables:
1. Place the Steamworks library for your OS into `third_party/steamworks/redistributable_bin/` (or next to the executable):
   - **Windows:** `steam_api64.dll`
   - **macOS:** `libsteam_api.dylib` (inside `Brocalypse Now.app/Contents/MacOS/`)
   - **Linux:** `libsteam_api.so`
2. Ensure `steam_appid.txt` (`480` for dev/Spacewar testing) is next to the executable and Steam client is running.
3. Open **ONLINE CO-OP MISSIONS (2–3P)** → keep transport on **`STEAMWORKS`** → `[H]` Host / `[J]` Join via Steam lobby.

---

## Русская памятка (как быстро поиграть с другом через интернет)

1. Самый простой способ для **Mac + Windows + Linux** — поставить бесплатный **ZeroTier** или **Tailscale** (для Windows+Windows также отлично работает **Radmin VPN**).
2. Создайте общую виртуальную сеть и подключитесь оба.
3. В игре зайдите в **ONLINE CO-OP MISSIONS (2–3P)** и нажмите **`[TAB]`** (переключится на `UDP LAN`).
4. **Хост** жмёт **`[H]`** (игра слушает порт `UDP 27015`) и кидает другу свой виртуальный IP из ZeroTier/Tailscale/Radmin.
5. **Друг** жмёт **`[J]`**, вводит этот IP и подключается. Готово — можно разносить джунгли и взрывать друг друга!

### Troubleshooting / Решение проблем
- **Can't connect / Timeout:** Check that Windows Defender Firewall or macOS Firewall allows incoming UDP connections on port **`27015`** for `brocalypse_now`.
- **Both players must run the same version** (`v1.0.0`) so network packets and level seeds match cleanly.
