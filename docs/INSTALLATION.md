# 📦 Installation & First Launch Guide / Инструкция по установке

> **Download latest builds:** [GitHub Releases](https://github.com/M1XXRON/brocalypse-now/releases/latest)

---

## 🍎 macOS (Apple Silicon M1–M4 & Intel — Universal2) {#macos}

### English
1. Download **`BrocalypseNow-macOS-universal.dmg`** (recommended) or **`BrocalypseNow-macOS-universal.zip`**.
2. Open the `.dmg` and drag **`Brocalypse Now.app`** into the **Applications** folder.
3. **First Launch (Gatekeeper bypass for unsigned/ad-hoc indie builds):**
   - Because this indie release is ad-hoc signed rather than notarized with a paid Apple Developer certificate, macOS may show *"Apple could not verify Brocalypse Now"* or *"App is damaged"*.
   - **Option A (GUI):** Open **Applications**, **Right-Click** (or `Control+Click`) `Brocalypse Now.app` → click **Open** → confirm **Open**.
   - **Option B (macOS Sequoia 15+ System Settings):** After trying to launch once, open **System Settings → Privacy & Security**, scroll down to the Security section, and click **Open Anyway** next to *Brocalypse Now*.
   - **Option C (1-line Terminal command — always works):**
     ```bash
     xattr -cr "/Applications/Brocalypse Now.app"
     open "/Applications/Brocalypse Now.app"
     ```

### Русский (Инструкция для друзей на Mac)
1. Скачай **`BrocalypseNow-macOS-universal.dmg`** (удобный установщик) или **`BrocalypseNow-macOS-universal.zip`**.
2. Открой `.dmg` и перетащи **`Brocalypse Now.app`** в папку **`Программы` (`Applications`)**.
3. **Первый запуск (если macOS ругается на неизвестного разработчика / Gatekeeper):**
   - **Способ 1 (самый быстрый — через Терминал):** открой `Терминал` и вставь одну команду:
     ```bash
     xattr -cr "/Applications/Brocalypse Now.app" && open "/Applications/Brocalypse Now.app"
     ```
   - **Способ 2 (через Настройки):** попробуй открыть игру → закрой окно предупреждения → открой **Системные настройки → Конфиденциальность и безопасность** → пролистай вниз и нажми **Всё равно открыть** напротив *Brocalypse Now*.

---

## 🪟 Windows (Windows 10 / 11 x64) {#windows}

### English
1. Download **`BrocalypseNow-Windows-x64.zip`**.
2. Right-click the ZIP → **Extract All...** into a folder (e.g. `C:\Games\BrocalypseNow`). *(Do not run directly from inside the ZIP preview!)*
3. Double-click **`brocalypse_now.exe`**.
4. If Windows Defender SmartScreen appears on first launch, click **More info** → **Run anyway**.

### Русский
1. Скачай **`BrocalypseNow-Windows-x64.zip`**.
2. Распакуй архив целиком в любую папку (например, `C:\Games\BrocalypseNow`). **Не запускай `.exe` прямо изнутри открытого архива**, иначе игра не увидит папку `assets/`.
3. Запусти **`brocalypse_now.exe`**.
4. Если появится синее окно Windows SmartScreen, нажми **Подробнее** → **Выполнить в любом случае**.

---

## 🐧 Linux & Steam Deck (SteamOS) {#linux}

### English
1. Download **`BrocalypseNow-Linux-x64.tar.gz`**.
2. Extract and run:
   ```bash
   tar -xzf BrocalypseNow-Linux-x64.tar.gz
   cd BrocalypseNow-Linux-x64
   ./run.sh
   ```
3. **Runtime Libraries:** Requires standard X11, OpenGL, and ALSA/PipeWire runtime libraries (pre-installed on Ubuntu, Fedora, Arch, and SteamOS).
4. **Steam Deck Setup:**
   - Switch to **Desktop Mode**, extract `BrocalypseNow-Linux-x64.tar.gz` into `~/Games/BrocalypseNow-Linux-x64`.
   - Open Steam → **Add a Non-Steam Game** → select `run.sh`.
   - Switch back to **Gaming Mode** and play! The engine automatically detects Steam Deck's `1280×800` screen (`≤840p`) and enables optimized battery-friendly defaults (60 FPS + V-Sync + Medium/High preset).

### Русский
1. Скачай **`BrocalypseNow-Linux-x64.tar.gz`**.
2. Распакуй и запусти через скрипт:
   ```bash
   tar -xzf BrocalypseNow-Linux-x64.tar.gz
   cd BrocalypseNow-Linux-x64
   ./run.sh
   ```
3. **Для Steam Deck:** перейди в Desktop Mode, распакуй архив в `~/Games/BrocalypseNow-Linux-x64`, добавь `run.sh` как стороннюю игру в Steam и вернись в Gaming Mode. Движок сам определит разрешение Steam Deck (`≤840p`) и включит оптимальный пресет с V-Sync и экономией батареи.

---

## 💾 Save File & Settings Locations / Где лежат сохранения

Your campaign progress, achievements, Codex unlocks, and AAA graphics settings are stored in `brocalypse_save.json` in your OS-native user data folder:

| OS | Save File Path |
|---|---|
| **Windows** | `%APPDATA%\BrocalypseNow\brocalypse_save.json` |
| **macOS** | `~/Library/Application Support/BrocalypseNow/brocalypse_save.json` |
| **Linux / SteamOS** | `$XDG_DATA_HOME/BrocalypseNow/brocalypse_save.json` *(defaults to `~/.local/share/BrocalypseNow/brocalypse_save.json`)* |

> To reset all settings or start a fresh save, delete or rename `brocalypse_save.json` while the game is closed (or press `[R]` inside **OPTIONS** to reset settings to smart OS defaults).
