# Triumvirat

[![Version](https://img.shields.io/github/v/tag/trophycollector002-glitch/Triumvirat?label=version&sort=semver)](https://github.com/trophycollector002-glitch/Triumvirat/tags)
[![CI](https://github.com/trophycollector002-glitch/Triumvirat/actions/workflows/validate.yml/badge.svg?branch=develop)](https://github.com/trophycollector002-glitch/Triumvirat/actions/workflows/validate.yml)
![Godot Engine](https://img.shields.io/badge/Godot-4.7.2--stable-478cbf?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-Typed-478cbf)
![Platform](https://img.shields.io/badge/Platform-Windows-0078d4?logo=windows&logoColor=white)
![Status](https://img.shields.io/badge/Status-Prototype-orange)

**Triumvirat** is a competitive turn-based medieval tile-placement strategy game built with Godot 4. Players expand their territory on a shared grid, manage resources, and compete for territorial and economic dominance.

---

## Current Playable Milestone (`v0.3.0`)

Iteration `I03` delivers standard tile acquisition, personal reserve management, and direct slot placement on top of four-edge connectivity:

- **Central Tile Acquisition Modal**: Every turn begins with the acquisition phase, presenting three distinct random tile proposals drawn without replacement ([D060](docs/decisions.md#d060-modal-acquisition-interface), [D055](docs/decisions.md#d055-distinct-acquisition-proposals)).
- **Conditional Anti-Blocking Guarantee**: When the active player has zero legally placeable tiles in reserve, the draft guarantees at least one placeable offer ([D039](docs/decisions.md#d039-conditional-anti-blocking-guarantee)).
- **Real-Time Compatibility Badges**: Acquisition proposals display immediate placement compatibility feedback (`Placement possible` / `Placement actuellement impossible`) ([D065](docs/decisions.md#d065-current-placement-compatibility-indicator)).
- **Personal Tile Reserve (2 × 3 Grid)**: Six visible reserve slots in the right sidebar with localized occupancy counter (e.g. `Réserve (3/6)`) and distinct occupied/empty styles ([D059](docs/decisions.md#d059-fixed-reserve-slots)).
- **Direct Slot Placement Activation**: Clicking an occupied reserve slot immediately activates placement mode if allowance remains, with legal board highlights and ghost preview ([D067](docs/decisions.md#d067-immediate-placement-activation)). Immediate slot switching; redundant `Construire` toggle button removed.
- **Dedicated Full-Reserve Replacement Modal**: When acquiring with a full reserve (6/6), players voluntarily choose a slot to discard and replace, with safe cancellation preserving proposals ([D064](docs/decisions.md#d064-dedicated-reserve-replacement-modal)).
- **Allowance Exhaustion Consultation**: Once placement allowance is consumed, reserve tiles remain selectable to inspect details in the sidebar without board highlights ([D066](docs/decisions.md#d066-reserve-consultation-after-placement)).
- **Optional Functional Tile Descriptions**: Tile descriptions are optional and reserved for non-obvious gameplay effects ([D068](docs/decisions.md#d068-optional-functional-tile-descriptions)); redundant visual edge descriptions are omitted.
- **Native Internationalization**: Full French (`fr`) default and English (`en`) fallback localization managed via Godot's native `TranslationServer` ([D063](docs/decisions.md#d063-game-internationalization)).
- **Four-Edge Cardinal Connectivity**: Preserves strict cardinal edge matching (Grass and Road) across all occupied neighbors ([D034](docs/decisions.md#d034-strict-edge-matching), [D036](docs/decisions.md#d036-compatibility-with-all-neighbors)), four production tiles, and contacting edge mismatch indicators.
- **Resource Economy & Victory**: Start-of-turn gold collection (+1 gold per owned House; Roads produce 0), economic victory at 20 gold, and full match restart.

---

## Target Game Vision

*The following features represent the long-term game design vision ([docs/vision.md](docs/vision.md)) and are intentionally decoupled from the initial prototype:*

- **Standard Tile Acquisition & Personal Reserve**: Turn-by-turn acquisition from 3 random tile offers, personal reserve (6 tiles), and anti-blocking guarantee (Iteration `I03`).
- **Target Turn Lifecycle**: Three-phase turn (Acquisition -> Actions -> End-of-turn production & victory) and dynamic building costs (Iteration `I04`).
- **Tile Abilities & Specialized Merchants**: Activatable tactical abilities and thematic merchant markets (Iteration `I05`).
- **Tri-Pillar Victory Routes**: Three distinct paths to victory — Economic, Military, and Religious supremacy (Iteration `I06`).
- **Provinces & Territorial Contestation**: Regional province control, rewards, and opponent tile replacement (Iterations `I07`–`I08`).
- **Single-Player AI Opponent**: Autonomous computer-controlled opponent for solo matches (Iteration `I09+`).
- **Dedicated High-End Polish**: Fluid animations, rich soundscapes, complete game shell, and distribution packaging (Iteration `I10`).

---

## Quick Start: Launch & Play

### Playable Executable
The canonical standalone Windows executable is delivered at:

```text
build/windows/Triumvirat.exe
```

- **Default Launch**: Starts in borderless fullscreen occupying the display without taskbar interference.
- **Windowed Mode (Development)**: Launch with the `--windowed` argument:
  ```powershell
  & "build/windows/Triumvirat.exe" --windowed
  ```

### Controls
| Input | Action |
| :--- | :--- |
| **Left Click** | Select tile in sidebar, switch active selection, confirm placement on highlighted cell, activate buttons |
| **Right Click / Escape** | Cancel active construction mode without penalty |
| **Mouse Hover** | Preview tile on board; red edge lines indicate incompatible contacting boundaries |
| **Mouse Near Screen Edge** | Pan camera vertically across the 12 × 12 board |
| **Terminer le tour** | Complete active player's turn and trigger production |
| **Quitter le jeu** | Cleanly terminate the game process |

---

## Validation & Building

### Automated Validation Gate
Run the unified 7-step automated validation suite (diagnostics, headless import, 55 GDScript tests, 12 Python asset tests, smoke test, and Git hygiene):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -GodotPath "<path-to-godot-4.7.2>" -RequireAll
```

### Building the Windows Executable
Build and promote the standalone executable with provenance verification:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1 -GodotPath "<path-to-godot-4.7.2>" -Iteration "I03" -Task "I03-REL01" -AppVersion "0.3.0"
```

---

## Documentation & Roadmap

- [STATUS.md](STATUS.md) — Operational project state and active tasks.
- [ROADMAP.md](ROADMAP.md) — Delivery roadmap from prototype to release.
- [WORKFLOW.md](WORKFLOW.md) — Collaboration framework, Git versioning conventions, and release process.
- [CHANGELOG.md](CHANGELOG.md) — Project modification history.
- [docs/decisions.md](docs/decisions.md) — Canonical register of architectural decisions (D001–D069).
- [docs/iterations/I03/](docs/iterations/I03/) — Complete specifications, acceptance criteria, and prompts for iteration I03.
- [docs/releases/v0.3.0.md](docs/releases/v0.3.0.md) — Release notes for version v0.3.0.

---

## Repository Structure

```text
├── export_presets.cfg       # Version-controlled Godot export configuration
├── project.godot            # Root Godot 4.7 project configuration (v0.2.0)
├── src/                     # Source code (core domain, scenes, UI, data)
├── assets/                  # Medieval pixel-art tiles (128x128 RGBA), UI, fonts
├── tests/                   # Headless GDScript and asset unit test suites
├── tools/                   # Automation scripts (build, validation, environment, assets)
├── docs/                    # Architecture, specifications, and technical guides
├── AGENTS.md                # Shared AI agent development instructions
├── STATUS.md                # Current operational status
└── WORKFLOW.md              # Canonical development workflow & Git rules
```
