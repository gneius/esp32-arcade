# Blocky Arcade

A pocket arcade for the **original ESP32 T-Display** (ESP32-D0WD / CH9102 board, 1.14-inch ST7789 screen, two physical buttons). This repository contains both halves of the project:

- **Firmware** — the default `lua-arcade` build ships eleven games across thirteen worlds (the eight original worlds plus Brick Blaster, Beat Rush, Dragon Rider, Penguin Post and Power & Flow) with a local Wi-Fi game library. The `lilygo-t-display` environment is the native C++ reference build with the original six games. No audio or Bluetooth in either build.
- **A matching 3D-printable case** (`case/`) with a slim USB-only base and a 602040 LiPo battery base sharing one top cover and three buttons.

![Game menu previews](docs/eight-options-preview.png)

## Setup

1. Install **VS Code** and the **PlatformIO IDE** extension, then open this folder (the one containing `platformio.ini`).
2. Connect the T-Display with a data-capable USB-C cable. The project pins Arduino-ESP32, TFT_eSPI and the ST7789 pins; PlatformIO fetches dependencies on first build.
3. Build and flash the Lua firmware, then watch the serial console:

```sh
pio run -e lua-arcade
pio run -e lua-arcade -t upload
pio device monitor -b 115200
```

The native C++ reference/recovery build works the same way with `-e lilygo-t-display`. The included partition table assumes a **16 MB** flash module — verify your chip (e.g. `esptool.py flash_id`) and adjust `partitions.csv` for smaller modules. Optional serial diagnostics: `pio run -e diagnostic -t upload`.

Board-specific behavior (deep sleep, battery sensing, orientation) is configured in `include/Config.h`.

## How to use

- **Cold boot or reset** opens the game menu: press **top** to cycle options (five per page), **bottom** to start the highlighted game. Deep-sleep wake skips the menu and restores the last game's READY screen. Each game shows its control hint there.
- **Landscape games** (Blocky Bird, Dino Dash, Tower Stack): bottom button is the action — flap, jump, drop.
- **Portrait games**: Tetris — top/bottom move, short both-button tap rotates, hold both to soft-drop; Space Shooter — top/bottom steer, firing is automatic; Traffic Racer — top/bottom change lanes, driving is automatic; Brick Blaster — steer, serve is automatic.
- **Inactivity**: 30 seconds without a button press shows the Oscar screensaver (pausing the game); at 60 seconds the display shuts down and the board enters deep sleep. Press **top (GPIO0)** to wake.
- **Battery gauge** is an approximation from battery voltage (GPIO34, divider on GPIO14, refreshed ~every 10 s); it shows `--` when no valid reading is available.

High scores per world persist in NVS across resets and deep sleep.

## Develop and upload new games

Games are self-contained Lua packages; the firmware streams them from flash.

### Game engine architecture

```mermaid
flowchart TB
    subgraph Development["Game development"]
        Source["Lua game<br/>main.lua + manifest.json"]
        Packer["SDK packer<br/>tools/pack_game.py"]
        Package[".arcade package"]
        Source --> Packer --> Package
    end

    subgraph Device["ESP32 · Lua arcade firmware"]
        Portal["Wi-Fi install portal"]
        Store["Package store<br/>installed games"]
        Builtin["Built-in games<br/>firmware flash"]
        Catalog["Game catalog & menu"]
        Launcher["Game launcher"]
        Runtime["Sandboxed Lua runtime"]
        SDK["Game SDK<br/>callbacks + arcade drawing API"]
        Graphics["Graphics adapter"]
        Display["T-Display screen"]
        Buttons["Physical buttons"]
        Scores["High scores<br/>NVS storage"]

        Portal -->|validate & install| Store
        Store --> Catalog
        Builtin --> Catalog
        Catalog -->|select game| Launcher
        Buttons -->|input events| Launcher
        Launcher -->|load, input, tick, render| Runtime
        Runtime <-->|invoke callbacks| SDK
        SDK -->|draw commands| Graphics --> Display
        Launcher -->|save records| Scores
    end

    Package -->|upload over Wi-Fi| Portal
```

1. Read the [Lua game SDK contract](docs/lua-game-sdk.md) — a UTF-8 Lua module returning a table with `init`, `input`, `tick`, `render`, `snapshot`, `take_record` and `export_session` callbacks, drawn through the sandboxed `arcade` API. For the big picture, see the [engine/SDK architecture diagram and quick API reference](docs/game-api.md).
2. Start from `examples/tap_target` (or use the agent-assisted [create-arcade-game skill](.agents/skills/create-arcade-game/SKILL.md) for design, validation and `.arcade` delivery), then package it:

```sh
python3 tools/pack_game.py examples/tap_target/manifest.json tap_target.arcade
```

3. Install the package on the device over local Wi-Fi — the full hardware walkthrough is in [docs/wifi-game-portal.md](docs/wifi-game-portal.md).

Run the native regression suite and the Lua runtime tests before flashing:

```sh
bash test/native/run.sh
bash test/native/run_lua_spike.sh
```

Host-side tests and renderer previews use mock hardware; they do not replace an actual ESP32 build and flash.

## 3D-printable case

The `case/` folder contains everything needed to house the board: printable STLs (five-part plates or individual parts), the parametric OpenSCAD source, renders, and the build guide — see [case/README.md](case/README.md).

![Both case variants](case/renders/blocky-arcade-cover-variants.png)

Print either the USB-only plate or the 602040 battery plate in PLA at 0.12–0.16 mm layers, then assemble with three M2 self-tapping screws. For the battery variant, dry-fit unpowered first and never compress the cell — see the battery safety notes in the case guide.

## Hardware

| Connection | GPIO |
|---|---:|
| ST7789 MOSI / CLK / CS | 19 / 18 / 5 |
| ST7789 DC / Reset / Backlight | 16 / 23 / 4 |
| Top A / wake | 0 |
| Bottom B | 35 |
| Battery ADC / enable | 34 / 14 |

GPIO35 is input-only with no internal pull-up and relies on the board's physical pull-up. All visuals are original pixel graphics; the games need no network access.
