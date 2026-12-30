<div align="center">

[![English](https://img.shields.io/badge/Language-🇬🇧_English-1f2937?style=for-the-badge)](README.md)
[![Русский](https://img.shields.io/badge/Язык-🇷🇺_Русский-d93829?style=for-the-badge)](README.ru.md)

<br/>

<img src="docs/screenshots/01_hero_banner.jpg" alt="BROCALYPSE NOW — 2K Hi-Bit Edition Баннер" width="100%"/>

# 🦅 BROCALYPSE NOW — 2K Hi-Bit Edition

**Ураганный 80s Action-Arcade ран-энд-ган с полной разрушаемостью на чистом Odin + Raylib 6.2**

[![Release](https://img.shields.io/github/v/release/M1XXRON/brocalypse-now?style=flat-square&color=d93829&label=Релиз)](https://github.com/M1XXRON/brocalypse-now/releases/latest)
[![Build & Test CI](https://img.shields.io/github/actions/workflow/status/M1XXRON/brocalypse-now/ci.yml?style=flat-square&label=3-OS%20CI)](https://github.com/M1XXRON/brocalypse-now/actions/workflows/ci.yml)
[![Language](https://img.shields.io/badge/Движок-Odin_%2B_Raylib_6.2-1d4ed8?style=flat-square)](https://odin-lang.org/)
[![Platforms](https://img.shields.io/badge/Платформы-Windows_%7C_macOS_Universal2_%7C_Linux_SteamOS-16a34a?style=flat-square)](#-скачать-и-играть)
[![License](https://img.shields.io/badge/Лицензия-MIT_Код_%2B_ARR_Ассеты-f59e0b?style=flat-square)](LICENSE)

[**Скачать и играть**](#-скачать-и-играть) •
[**Особенности**](#-ключевые-фичи) •
[**Скриншоты**](#-скриншоты) •
[**Отряд Бро**](#-отряд-из-6-бро) •
[**Кооп с друзьями**](#-онлайн-и-lan-кооп-23-игрока) •
[**Управление**](#-управление-и-горячие-клавиши) •
[**Сборка из исходников**](#-сборка-и-тесты-из-исходников)

</div>

---

## 🔥 Что такое BROCALYPSE NOW?

**BROCALYPSE NOW** — это взрывной 2D action-arcade боевик в духе *Broforce*, *Metal Slug* и *Huntdown*, написанный с нуля на языке **Odin** + `vendor:raylib 6.2` без тяжёлых сторонних движков.

Здесь разлетается в щепки абсолютно весь уровень, каждая миссия открывается полностью озвученным анимированным 2K-комиксом, в каждом акте ждёт новая уникальная армия врагов и многофазные боссы, а за кадром гремит хэви-метал 80-х и рычащий голос диктора-монстра в стиле *Broforce / Kratos*: **`MISSION ACCOMPLISHED!`**

### Главные цифры проекта
| Параметр | Значение |
|---|---|
| **Контент кампании** | **40 одиночных уровней** (4 Акта × 10 миссий) + **3 Кооп-рейда** (2–3 игрока) |
| **Играбельные герои** | **6 уникальных Бро** с 16-кадровой 2K Hi-Bit анимацией и акробатическим двойным сальто |
| **Враги и Боссы** | **24 тематических 2K-врага** (по 6 на каждый Акт) + **8 многофазных 2K-боссов** |
| **Сюжет и Озвучка** | **41 анимированная комикс-сцена** — **123/123 реплики озвучены слово в слово** (8 разных голосов) |
| **Аудио-движок** | **13 авторских метал-треков 80-х** + сочные SFX + хриплый Monster Announcer VO |
| **Оптимизация** | **83 000+ тиков/сек** (`0.012 мс/тик`), отсечение **78–83%** невидимых объектов, **19/19** тестов с 0 утечек памяти |

---

## 📦 Скачать и играть

Скачай готовую сборку под свою систему в разделе [**GitHub Releases (v1.0.0)**](https://github.com/M1XXRON/brocalypse-now/releases/latest):

| Платформа | Файл релиза | Архитектура | Как запустить |
|---|---|---|---|
| **macOS** | `BrocalypseNow-macOS-universal.dmg` / `.zip` | **Universal2** (Apple Silicon M1–M4 + Intel) | Перетащи `Brocalypse Now.app` в `Программы`. При первом запуске: ПКМ → **Открыть** (подробно в [Гайде по установке](docs/INSTALLATION.md#macos)). |
| **Windows** | `BrocalypseNow-Windows-x64.zip` | **x64** (Windows 10 / 11) | Распакуй архив в любую папку и запусти `brocalypse_now.exe`. |
| **Linux / SteamOS** | `BrocalypseNow-Linux-x64.tar.gz` | **x64** (Ubuntu, Arch, Fedora, Steam Deck) | Распакуй и запусти `./run.sh` (на Steam Deck добавь `run.sh` как стороннюю игру в Steam). |

> 💡 **Если отправляешь игру другу на Mac:** из-за того, что сборка подписана локально без платного сертификата Apple Developer, macOS при первом запуске может показать предупреждение Gatekeeper. Решение в 1 клик (или одной командой в терминале `xattr -cr "/Applications/Brocalypse Now.app"`) подробно расписано в [**docs/INSTALLATION.md**](docs/INSTALLATION.md).

---

## ⚡ Ключевые фичи

### 🌍 4 Театра Военных Действий (40 уровней + 8 боссов)
Каждый акт полностью меняет визуальный биом, погоду, ловушки и армию врагов:
1. **Акт 1 — Джунгли Вьетнама:** партизаны, миномётчики, боевые псы → **Iron Boar Guntruck** (Ур. 5) и **Viper Huey War-Chopper** (Ур. 10).
2. **Акт 2 — Железный Пик (Альпийская крио-база):** ледяные штурмовики (замедляют и замораживают), снайперы, крио-гончие → **Ironclad Tank MK-IV** (Ур. 5) и **Glacier Drill-Mech *Avalanche*** (Ур. 10).
3. **Акт 3 — Полуночный НПЗ (Нефтяная платформа и порт):** огнемётчики, разливы напалма, летающие дроны с циркулярными пилами → **Flame-Barge Destroyer** (Ур. 5) и **Apocalypse Gunship MK-II** (Ур. 10).
4. **Акт 4 — Цитадель Генерала (Вулканическая крепость):** пробивающие стены рельсотроны, лавовые дроиды, кибер-псы → **Siege Rail-Cannon *Goliath*** (Ур. 5) и финальный босс **Omega-Mech Dreadnought** (Ур. 10) + **Грандиозный Эпилог**!

### 🎬 Полностью озвученный сюжет — *OP: BRO-CLONE RECKONING*
- **13 больших 3-панельных анимированных 2K-комиксов** (старт актов, мини-боссы, главные боссы и финал) + **28 тактических мини-сцен** перед каждым обычным уровнем.
- **100% озвучка каждой реплики:** все **123 сюжетные фразы** проговариваются до конца синхронно с печатью текста — отдельными голосами всех 6 Бро, брутального Командира HQ и Киборг-Генерала Ironclaw.

### 🖥️ Полноценные AAA-настройки графики и оптимизация под любые ПК
- **4-вкладочное меню настроек (`DISPLAY | GRAPHICS | AUDIO | GAMEPLAY`)** с **живым анимированным 2K-превью движка**, бейджами нагрузки `PERFORMANCE IMPACT` и 15-секундным окном подтверждения смены разрешения (с автооткатом).
- **20+ реальных параметров движка:** пресеты (`LOW` / `MEDIUM` / `HIGH` / `ULTRA` / `CUSTOM`), Windowed / Borderless / Fullscreen, разрешения от `720p` до `4K`, V-Sync и лимит FPS (`30`–`240` / `UNLIMITED`), переключение фильтрации всех 134 текстур (`CRISP PIXEL` / `SMOOTH BILINEAR`), частицы, динамический свет, погода, параллакс, кровь/гибы, хитстоп, яркость, аппаратный CRT-эффект за 1 draw call и **`[F9]` оверлей телеметрии производительности**.
- **Умная экономия батареи и кроссплатформенность:** авто-определение пресета для Desktop (`≥1080p`) и Steam Deck (`≤840p`), авто-пауза в Solo при Alt-Tab, сброс FPS в фоне (~20 FPS), `MUTE IN BACKGROUND`, Frustum Culling (`78–83%` экономии отрисовки) и нативные папки сохранений на Windows / macOS / Linux.

### 📚 4-вкладочный Bro Codex, сложность и ачивки
- **3 уровня сложности:** `RECRUIT` (6 жизней), `CLASSIC BRO` (4 жизни), `HARDCORE` (3 жизни, злее и быстрее враги/боссы, `+30% Freedom Score`).
- **Bro Codex:** живая витрина отряда из 6 Бро, бестиарий 24 врагов и 8 боссов с кнопкой прослушивания рыка босса, архив всех 41 комикс-сцен с запуском в 1 клик и **20 аркадных ачивок** с золотыми всплывающими тостами 80-х.

---

## 🖼️ Скриншоты

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/02_main_menu.jpg" alt="Главное меню 2K"/>
      <p align="center"><b>Главное меню и отряд из 6 Бро</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/03_act1_jungle_combat.jpg" alt="Акт 1 — Джунгли и разрушаемость"/>
      <p align="center"><b>Акт 1 — Разрушаемые джунгли Вьетнама</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/04_act1_viper_chopper_boss.jpg" alt="Босс Акта 1 — Viper Huey War-Chopper"/>
      <p align="center"><b>Босс Акта 1 — Viper Huey War-Chopper</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/05_act2_iron_peak_boss.jpg" alt="Босс Акта 2 — Glacier Drill-Mech Avalanche"/>
      <p align="center"><b>Босс Акта 2 — Glacier Drill-Mech Avalanche</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/06_act3_refinery_boss.jpg" alt="Босс Акта 3 — Apocalypse Gunship MK-II"/>
      <p align="center"><b>Босс Акта 3 — Apocalypse Gunship MK-II</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/07_act4_omega_mech_final_boss.jpg" alt="Финальный босс Акта 4 — Omega-Mech Dreadnought"/>
      <p align="center"><b>Финальный босс Акта 4 — Omega-Mech Dreadnought</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/08_story_comic_cutscene.jpg" alt="Анимированная 2K комикс-катсцена"/>
      <p align="center"><b>41 анимированная 2K комикс-сцена (123 реплики озвучки)</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/09_aaa_graphics_options.jpg" alt="AAA-настройки графики с живым превью"/>
      <p align="center"><b>AAA-настройки графики с живым 2K-превью движка</b></p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/10_bro_codex.jpg" alt="4-вкладочный Bro Codex"/>
      <p align="center"><b>4-вкладочный Bro Codex и архив ачивок</b></p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/11_crt_and_telemetry.jpg" alt="CRT-сканлайны и F9 телеметрия"/>
      <p align="center"><b>CRT-сканлайны и [F9] телеметрия производительности</b></p>
    </td>
  </tr>
</table>

---

## 💪 Отряд из 6 Бро

Освобождай пленников из клеток на уровне — это даёт **`+1 жизнь`**, мгновенно меняет Бро (а в коопе воскрешает павшего товарища):

| Бро | Основное оружие | Спецспособность | Ближний бой | Стиль игры |
|---|---|---|---|---|
| **Rambro** | Тяжёлый пулемёт M60 | Осколочная граната | Боевой нож | Шквальный огонь и быстрое крошение земли |
| **Commando Bro** | Тяжёлая базука | Залп самонаводящихся ракет | Штык-нож | Гигантские кратеры, сплэш-урон и ракетные прыжки |
| **The Brode** | Огненная катана *(отбивает пули!)* | Теневой рывок сквозь стены и врагов | Метательный нож | Молниеносное отражение пуль и рубилово |
| **MacBrover** | Липучий динамит | Индейка-бомба *(приманивает врагов)* | Бросок бочки / удар | Ловушки, цепные взрывы и полный хаос |
| **Ash Brolliams** | Дробовик Boomstick | Коктейль Молотова (напалм) | **Бензопила** *(пилит стены и врагов)* | Брутальный ближний бой и огненный шторм |
| **Snibro** | Бронебойная снайперка *(сквозь стены)* | **Ковровый авиаудар** | Тактический нож | Снайперский прострел укрытий и бомбардировка с неба |

---

## 🤝 Онлайн и LAN Кооп (2–3 игрока)

**3 кооперативных рейда** с **полным Friendly Fire** и номинацией **`FRIENDLY FIRE MVP`** в конце миссии!

- **Быстрый LAN / UDP-режим (без Steam):**
  1. Запусти игру с флагом `--lan` (или в меню **ONLINE CO-OP MISSIONS** нажми `[TAB]`, чтобы переключиться на `UDP LAN`).
  2. **Хост:** нажми `[H]` — сервер откроется на порту `UDP 27015`.
  3. **Друзья:** нажмите `[J]`, введите IP хоста (локальный `192.168.x.x` в одной сети или виртуальный IP из **ZeroTier / Radmin VPN / Tailscale** для игры через интернет) и в бой!
- **Steamworks P2P-режим (AppID 480 Spacewar):** положи библиотеку Steamworks SDK рядом с исполняемым файлом и приглашай друзей напрямую через Steam-лобби.

> 📖 **Подробнейший гайд по игре с друзьями (LAN, ZeroTier/Radmin VPN, проброс портов, Steamworks):** [**docs/COOP_MULTIPLAYER.md**](docs/COOP_MULTIPLAYER.md).

---

## 🎮 Управление и горячие клавиши

| Действие | Клавиатура | Геймпад (Xbox / DualSense / Steam Deck) |
|---|---|---|
| Движение / Прицел | `A` `D` или `←` `→` | Левый стик / Крестовина |
| Карабкаться по стенам и лестницам / Присесть | `W` `S` или `↑` `↓` | Левый стик / Крестовина |
| Прыжок / Двойное сальто / Отскок от стены | `Space` / `Z` / `K` | `A` (Нижняя кнопка) |
| Основное оружие | `J` / `X` / `F` | `X` (Левая) / `RT` |
| Спецспособность | `L` / `C` / `E` | `Y` (Верхняя) / `RB` |
| Ближний бой / Бензопила / Бросок бочки | `H` / `V` / `Shift` | `B` (Правая) / `LB` |
| Боевой клич (Freedom Taunt) | `Q` / `T` | `LT` |
| Следующая реплика / Пропуск катсцены | `Space` / `Клик` / `Esc` | `A` / `Start` |
| Пауза / AAA-настройки | `Esc` | `Start` |
| Полный экран | `F11` / `Alt+Enter` / `Cmd+F` | — |
| Оверлей телеметрии (FPS / Culling / ms) | `F9` | — |

<details>
<summary><b>🛠️ Горячие клавиши разработчика и CLI-флаги</b></summary>

- **Отладка в игре:** `F1` Хитбоксы и FPS · `F2` Сменить Бро · `F3` Режим бога · `F4` Телепорт к боссу/эвакуации · `F5` Новый сид · `F6` Переключить CRT · `F9` Телеметрия
- **CLI-флаги:**
  - `--lan` — запуск сразу в режиме UDP LAN коопа
  - `--benchmark` — консольный бенчмарк движка (600 тяжёлых тиков + `O(1)` кэш неба + frustum culling)
  - `--autotest-shots` — авторендер всех 38 2K/Retina скриншотов в `build/autotest_shots/`

</details>

---

## 🛠️ Сборка и тесты из исходников

Требуется компилятор **Odin (`dev-2026-12` или новее)** со встроенным `vendor:raylib` 6.2.

### macOS (Apple Silicon & Universal2)
```bash
git clone https://github.com/M1XXRON/brocalypse-now.git
cd brocalypse-now

# Запуск всех 19 юнит-тестов (0 утечек памяти)
odin test src

# Сборка и запуск релизного бинарника
./build.sh release && ./brocalypse_now

# Бенчмарк движка
./brocalypse_now --benchmark

# Сборка подписанного Universal2 (arm64 + x86_64) .app, .dmg и .zip
./package_macos.sh universal
```

### Windows (PowerShell / CMD)
```powershell
git clone https://github.com/M1XXRON/brocalypse-now.git
cd brocalypse-now

# Запуск всех 19 юнит-тестов (на Windows нужен shared raylib)
odin test src -define:RAYLIB_SHARED=true

# Сборка релизного .exe
.\build.bat release
.\brocalypse_now.exe

# Упаковка Windows x64 ZIP-релиза
.\package_windows.ps1
```

### Linux / SteamOS
```bash
# Установка системных библиотек X11/OpenGL/ALSA (пример для Ubuntu/Debian)
sudo apt-get install -y libasound2-dev libx11-dev libxrandr-dev libxi-dev \
    libgl1-mesa-dev libglu1-mesa-dev libxcursor-dev libxinerama-dev

odin test src
./build.sh release && ./brocalypse_now

# Упаковка Linux x64 / SteamOS .tar.gz
./package_linux.sh
```

> 📖 **Полная документация по сборке, кросс-компиляции и решению проблем:** [**docs/BUILDING.md**](docs/BUILDING.md).

---

## 📚 Навигация по документации

| Документ | О чём внутри |
|---|---|
| [**README.md**](README.md) | English showcase & overview |
| [**docs/INSTALLATION.md**](docs/INSTALLATION.md) | Подробная установка на Windows, macOS (включая обход Gatekeeper), Linux и Steam Deck + где лежат сохранения |
| [**docs/COOP_MULTIPLAYER.md**](docs/COOP_MULTIPLAYER.md) | Пошаговый запуск коопа с друзьями (LAN, ZeroTier / Radmin VPN, проброс портов, Steamworks) |
| [**docs/BUILDING.md**](docs/BUILDING.md) | Сборка из исходников, 19 тестов, бенчмарк, кросс-проверка 3 ОС и упаковка |
| [**docs/ARCHITECTURE.md**](docs/ARCHITECTURE.md) | Архитектура движка на Odin + Raylib 6.2, карта модулей `src/`, оптимизации и аудио-пайплайн |
| [**STEAM_RELEASE_CHECKLIST.md**](STEAM_RELEASE_CHECKLIST.md) | Чеклист релиза в Steam (Store Capsules, Auto-Cloud пути, Steam Deck) |
| [**CHANGELOG.md**](CHANGELOG.md) | Полная история изменений релиза v1.0.0 |
| [**CONTRIBUTING.md**](CONTRIBUTING.md) | Правила контрибьюции, стиль кода и обязательные проверки |

---

## 📄 Лицензия

**Гибридная лицензия** — подробности в [**LICENSE**](LICENSE):
- **Исходный код (`src/`, `tools/`, скрипты сборки):** [MIT License](LICENSE#part-1-source-code--mit-license) — свободно для изучения и личной сборки.
- **Игровые ассеты (`assets/`, 2K-спрайты, музыка, озвучка, комиксы и бренд):** **All Rights Reserved** — © 2026 Micheilo (`M1XXRON`).
