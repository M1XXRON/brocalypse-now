<div align="center">

[English](README.md) · **Русский**

<br/>

<img src="docs/screenshots/01_hero_banner.jpg" alt="Brocalypse Now — заставка" width="100%"/>

# Brocalypse Now

2D ран-энд-ган с разрушаемым окружением, написанный на **Odin** и **Raylib 6.2** (~20 тыс. строк кода, без сторонних игровых движков).

[![Release](https://img.shields.io/github/v/release/M1XXRON/brocalypse-now?style=flat-square&label=релиз)](https://github.com/M1XXRON/brocalypse-now/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/M1XXRON/brocalypse-now/ci.yml?style=flat-square&label=ci)](https://github.com/M1XXRON/brocalypse-now/actions/workflows/ci.yml)
[![Odin](https://img.shields.io/badge/odin-dev--2026--12-1d4ed8?style=flat-square)](https://odin-lang.org/)
[![License](https://img.shields.io/badge/лицензия-MIT_код_%2F_ARR_ассеты-52525b?style=flat-square)](LICENSE)

[Скачать](#скачать) · [Обзор](#обзор) · [Скриншоты](#скриншоты) · [Персонажи](#персонажи) · [Кооператив](#кооператив-23-игрока) · [Управление](#управление) · [Сборка из исходников](#сборка-из-исходников)

</div>

---

## Обзор

Brocalypse Now — сайд-скроллер в духе боевиков 80-х и классических аркадных ран-энд-ганов с разрушаемым окружением. Весь геймплей, физика разрушения, интерфейс и рендер написаны на Odin поверх `vendor:raylib` без кастомных GLSL-шейдеров.

**Что есть в v1.0.0:**
- **Кампания:** 40 одиночных уровней в 4 биомах (Джунгли, Альпийская база, Нефтяной порт, Вулканическая цитадель) + 3 кооперативных рейда на 2–3 игрока с friendly fire.
- **Персонажи и боёвка:** 6 играбельных героев с 16-кадровыми пиксель-арт анимациями, разрушаемая тайловая сетка с распространением огня и падающими валунами, 24 уникальных врага (по 6 на каждый акт) и 8 многофазных боссов.
- **Сюжет и звук:** 41 анимированная комикс-сцена (13 больших катсцен + 28 брифингов перед миссиями) с озвучкой всех 123 реплик, 13 оригинальных метал-треков, звуковые эффекты и голос диктора.
- **Настройки и Кодекс:** 4-вкладочное меню настроек (Display, Graphics, Audio, Gameplay) с живым превью, 15-секундным окном подтверждения смены разрешения, переключением фильтрации текстур (`POINT` / `BILINEAR`), CRT-сканлайнами за 1 draw call и оверлеем телеметрии `[F9]`. Также есть 4-вкладочный Кодекс и 20 достижений.
- **Оптимизации и кроссплатформенность:** отсечение невидимых объектов по камере (frustum culling), `O(1)` кэш высоты неба, нативные пути сохранений под каждую ОС, поддержка macOS Retina HighDPI, авто-пауза и ограничение FPS при сворачивании окна, 19/19 юнит-тестов без утечек памяти (`odin test src`) и воспроизводимый консольный бенчмарк (`--benchmark`; ~75 тыс. тиков/сек на Apple Silicon M-series, зависит от железа).

---

## Скачать

Актуальный релиз: [**v1.0.0**](https://github.com/M1XXRON/brocalypse-now/releases/tag/v1.0.0)

| Платформа | Статус в `v1.0.0` | Как запустить |
|---|---|---|
| **macOS** (Universal2: Apple Silicon + Intel) | **Готовая сборка доступна** (`BrocalypseNow-macOS-universal.dmg` / `.zip`) | Перетащите `Brocalypse Now.app` в «Программы». При первом запуске требуется обойти Gatekeeper — см. [инструкцию](docs/INSTALLATION.md#macos). |
| **Windows** (x64) | **Сборка из исходников** *(CI-пакет в очереди сборки)* | Соберите локально через `.\build.bat release` или `.\package_windows.ps1` ([гайд по сборке](docs/BUILDING.md)). |
| **Linux / SteamOS** (x64) | **Сборка из исходников** *(CI-пакет в очереди сборки)* | Соберите локально через `./build.sh release` или `./package_linux.sh` ([гайд по сборке](docs/BUILDING.md)). |

> Подробная инструкция по установке, первому запуску на Mac (`xattr -cr`), Steam Deck и путям сохранений: [docs/INSTALLATION.md](docs/INSTALLATION.md).

---

## Скриншоты

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/02_main_menu.jpg" alt="Главное меню"/>
      <p align="center">Главное меню и отряд персонажей</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/03_act1_jungle_combat.jpg" alt="Акт 1 — джунгли"/>
      <p align="center">Акт 1 — разрушаемые джунгли</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/04_act1_viper_chopper_boss.jpg" alt="Босс Акта 1"/>
      <p align="center">Босс Акта 1 — Viper Huey War-Chopper</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/05_act2_iron_peak_boss.jpg" alt="Босс Акта 2"/>
      <p align="center">Босс Акта 2 — Glacier Drill-Mech Avalanche</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/06_act3_refinery_boss.jpg" alt="Босс Акта 3"/>
      <p align="center">Босс Акта 3 — Apocalypse Gunship MK-II</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/07_act4_omega_mech_final_boss.jpg" alt="Финальный босс Акта 4"/>
      <p align="center">Финальный босс Акта 4 — Omega-Mech Dreadnought</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/08_story_comic_cutscene.jpg" alt="Комикс-катсцена"/>
      <p align="center">Анимированная комикс-катсцена с озвучкой</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/09_aaa_graphics_options.jpg" alt="Настройки графики"/>
      <p align="center">Меню настроек с живым превью движка</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/10_bro_codex.jpg" alt="Кодекс"/>
      <p align="center">4-вкладочный Кодекс и достижения</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/11_crt_and_telemetry.jpg" alt="CRT и телеметрия"/>
      <p align="center">CRT-сканлайны и оверлей телеметрии [F9]</p>
    </td>
  </tr>
</table>

---

## Персонажи

Освобождение пленника из клетки даёт `+1` жизнь и меняет персонажа на случайного (а в кооперативе воскрешает павшего союзника):

| Персонаж | Основное оружие | Спецспособность | Ближний бой |
|---|---|---|---|
| **Rambro** | Пулемёт M60 | Осколочная граната | Нож |
| **Commando Bro** | Базука | Залп самонаводящихся мини-ракет | Штык-нож |
| **The Brode** | Катана (отражает вражеские пули) | Рывок сквозь врагов и тонкие стены | Метательный нож |
| **MacBrover** | Липучий динамит | Индейка-бомба (приманка) | Бросок бочки / удар |
| **Ash Brolliams** | Тяжёлый дробовик | Коктейль Молотова | Бензопила (пилит стены и врагов) |
| **Snibro** | Бронебойная снайперка | Ковровый авиаудар | Тактический нож |

---

## Кооператив (2–3 игрока)

3 кооперативных рейда с включённым friendly fire и статистикой в конце миссии.

- **Прямой UDP / LAN (без Steam):**
  1. Запустите с флагом `--lan` или в меню **Online Co-op Missions** нажмите `[TAB]`, чтобы выбрать `UDP LAN`.
  2. Хост нажимает `[H]` (открывается UDP-порт `27015`).
  3. Друзья нажимают `[J]` и вводят IP хоста (локальный в одной сети или виртуальный IP через ZeroTier / Tailscale / Radmin VPN).
- **Steamworks P2P (опционально):** поместите библиотеку Steamworks SDK рядом с исполняемым файлом для игры через Steam-лобби (по умолчанию AppID `480`).

Подробная инструкция по настройке сети и фаервола: [docs/COOP_MULTIPLAYER.md](docs/COOP_MULTIPLAYER.md).

---

## Управление

| Действие | Клавиатура | Геймпад |
|---|---|---|
| Движение / Прицел | `A` `D` или `←` `→` | Левый стик / Крестовина |
| Карабкаться / Присесть | `W` `S` или `↑` `↓` | Левый стик / Крестовина |
| Прыжок / Двойной прыжок / Отскок от стены | `Space` / `Z` / `K` | `A` (Нижняя кнопка) |
| Основное оружие | `J` / `X` / `F` | `X` (Левая) / `RT` |
| Спецспособность | `L` / `C` / `E` | `Y` (Верхняя) / `RB` |
| Ближний бой / Бензопила / Бросок бочки | `H` / `V` / `Shift` | `B` (Правая) / `LB` |
| Боевой клич | `Q` / `T` | `LT` |
| Следующая реплика / Пропуск катсцены | `Space` / `Клик` / `Esc` | `A` / `Start` |
| Пауза / Настройки | `Esc` | `Start` |
| Полный экран | `F11` / `Alt+Enter` / `Cmd+F` | — |
| Оверлей телеметрии | `F9` | — |

<details>
<summary>Отладочные клавиши и CLI-флаги</summary>

- **Клавиши отладки в игре:** `F1` Хитбоксы и FPS · `F2` Сменить персонажа · `F3` Режим бога · `F4` Переход к боссу/эвакуации · `F5` Новый сид · `F6` Переключить CRT · `F9` Оверлей телеметрии
- **CLI-флаги:**
  - `--lan` — запуск сразу в режиме UDP LAN
  - `--benchmark` — консольный бенчмарк (600 тиков боя, кэш неба, frustum culling)
  - `--autotest-shots` — автоматический рендер 38 проверочных скриншотов в `build/autotest_shots/`

</details>

---

## Сборка из исходников

Требуется компилятор **Odin (`dev-2026-12` или новее)** со встроенным `vendor:raylib`.

> **Лёгкий репозиторий + архив ассетов в Releases:** тяжёлые бинарные ассеты (~172 МБ в архиве `brocalypse-assets-v1.0.0.tar.gz`) вынесены в GitHub Releases вместо хранения в Git, благодаря чему ветка `main` весит ~2.5 МБ (код + маленькие превью). Скачайте ассеты один раз после клонирования:
> ```bash
> git clone --single-branch --branch main https://github.com/M1XXRON/brocalypse-now.git
> cd brocalypse-now
> ./scripts/fetch_assets.sh      # macOS / Linux (с проверкой SHA-256)
> # .\scripts\fetch_assets.ps1   # Windows PowerShell
> ```

### macOS
```bash
odin test src                  # 19 юнит-тестов (0 утечек)
./build.sh release             # Релизный бинарник -> ./brocalypse_now
./brocalypse_now
./package_macos.sh universal   # Подписанные arm64 + x86_64 .app / .dmg / .zip
```

### Windows (PowerShell)
```powershell
odin test src -define:RAYLIB_SHARED=true
.\build.bat release
.\brocalypse_now.exe
.\package_windows.ps1          # Создаёт dist\BrocalypseNow-Windows-x64.zip
```

### Linux / SteamOS
```bash
# Зависимости для Ubuntu / Debian
sudo apt-get install -y libasound2-dev libx11-dev libxrandr-dev libxi-dev \
    libgl1-mesa-dev libglu1-mesa-dev libxcursor-dev libxinerama-dev

odin test src
./build.sh release && ./brocalypse_now
./package_linux.sh             # Создаёт dist/BrocalypseNow-Linux-x64.tar.gz
```

Подробности по сборке, кросс-проверке и упаковке: [docs/BUILDING.md](docs/BUILDING.md).

---

## Документация

- [README.md](README.md) — обзор на английском
- [docs/INSTALLATION.md](docs/INSTALLATION.md) — установка на macOS, Windows, Linux, Steam Deck и пути сохранений
- [docs/COOP_MULTIPLAYER.md](docs/COOP_MULTIPLAYER.md) — настройка LAN, ZeroTier/Tailscale/Radmin VPN, портов и Steamworks
- [docs/BUILDING.md](docs/BUILDING.md) — сборка, тесты, бенчмарк и упаковка
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — карта модулей (`src/`), рендер-пайплайн и детали движка
- [CHANGELOG.md](CHANGELOG.md) — список изменений
- [CONTRIBUTING.md](CONTRIBUTING.md) — правила контрибьюции

---

## Лицензия

Двойная лицензия — подробности в [LICENSE](LICENSE):
- **Исходный код (`src/`, `tools/`, скрипты сборки):** MIT License.
- **Игровые ассеты (`assets/`, графика, спрайты, музыка, озвучка, комиксы):** All Rights Reserved © 2026 Micheilo (`M1XXRON`).
