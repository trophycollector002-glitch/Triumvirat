# Triumvirat

[![Version](https://img.shields.io/github/v/tag/trophycollector002-glitch/Triumvirat?label=version&sort=semver)](https://github.com/trophycollector002-glitch/Triumvirat/tags)
[![CI](https://github.com/trophycollector002-glitch/Triumvirat/actions/workflows/validate.yml/badge.svg?branch=develop)](https://github.com/trophycollector002-glitch/Triumvirat/actions/workflows/validate.yml)
![Godot Engine](https://img.shields.io/badge/Godot-4.7.2--stable-478cbf?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-Typed-478cbf)
![Platform](https://img.shields.io/badge/Platform-Windows-0078d4?logo=windows&logoColor=white)
![Status](https://img.shields.io/badge/Status-Prototype-orange)

**Triumvirat** is a competitive turn-based medieval tile-placement strategy game built with Godot 4. Players expand their territory on a shared grid, manage resources, and compete for territorial and economic dominance.

---

## Current Playable Prototype (`v0.1.0`)

Iteration `I01` establishes the first complete, playable prototype baseline:

- **2-Player Local Hot-Seat Match**: Symmetrical starting positions at opposite board edges (`(0, 5)` and `(11, 5)`).
- **Territorial Expansion**: Contiguous orthogonal House (`Maison`) placement with valid cell highlighting, mouse hover preview, and visual feedback.
- **Resource Economy**: Start-of-turn gold collection (+1 gold per owned House per turn).
- **Economic Victory**: Threshold victory triggered at 20 gold, featuring a victory modal and clean match restart.
- **Camera & Presentation**: 12 × 12 scrollable board authored for Full HD (1920 × 1080), native borderless fullscreen startup, vertical edge scrolling, and nearest-neighbor pixel-art rendering.
- **Controls & Ergonomics**: Cancellation via Escape or Right-Click, double-click protection, and dedicated « `Quitter le jeu` » actions on both sidebar and victory screens.

---

## Target Game Vision

*The following features represent the long-term game design vision ([docs/vision.md](docs/vision.md)) and are intentionally decoupled from the initial prototype:*

- **4-Edge Tile Connectivity**: Tactical placement governed by matching terrain and road edges (Iteration `I02`).
- **Tri-Pillar Victory Routes**: Three distinct paths to victory — Economic, Military, and Religious supremacy (Iteration `I04`).
- **Diverse Building Catalog**: Churches, Castles, Markets, Barracks, and Farms with distinct synergies and bonuses.
- **Single-Player AI Opponent**: Autonomous computer-controlled opponent for solo matches (Iteration `I06`).
- **Polished Visual Identity**: High-end medieval pixel art, animated feedback, atmospheric audio, and tactile UI.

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
| **Left Click** | Select building in sidebar, confirm placement on highlighted cell, activate buttons |
| **Right Click / Escape** | Cancel active construction mode without penalty |
| **Mouse Near Screen Edge** | Pan camera vertically across the 12 × 12 board |
| **Terminer le tour** | Complete active player's turn and trigger production |
| **Quitter le jeu** | Cleanly terminate the game process |

---

## Validation & Building

### Automated Validation Gate
Run the unified 7-step automated validation suite (diagnostics, headless import, 40 GDScript tests, 12 Python asset tests, smoke test, and Git hygiene):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -GodotPath "<path-to-godot-4.7.2>" -RequireAll
```

### Building the Windows Executable
Build and promote the standalone executable with provenance verification:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\build\build_windows.ps1 -GodotPath "<path-to-godot-4.7.2>" -Iteration "I01" -Task "I01-REL01" -AppVersion "0.1.0"
```

---

## Documentation & Roadmap

- [STATUS.md](STATUS.md) — Operational project state and active tasks.
- [ROADMAP.md](ROADMAP.md) — Delivery roadmap from prototype to release.
- [WORKFLOW.md](WORKFLOW.md) — Collaboration framework, Git versioning conventions, and release process.
- [CHANGELOG.md](CHANGELOG.md) — Project modification history.
- [docs/decisions.md](docs/decisions.md) — Canonical register of architectural decisions (D001–D032).
- [docs/iterations/I01/](docs/iterations/I01/) — Complete specifications, acceptance criteria, and prompts for iteration I01.

---

## Repository Structure

```text
├── export_presets.cfg       # Version-controlled Godot export configuration
├── project.godot            # Root Godot 4.7 project configuration
├── src/                     # Source code (core domain, scenes, UI, data)
├── assets/                  # Medieval pixel-art tiles (128x128 RGBA), UI, fonts
├── tests/                   # Headless GDScript and asset unit test suites
├── tools/                   # Automation scripts (build, validation, environment, assets)
├── docs/                    # Architecture, specifications, and technical guides
├── AGENTS.md                # Shared AI agent development instructions
├── STATUS.md                # Current operational status
└── WORKFLOW.md              # Canonical development workflow & Git rules
```
