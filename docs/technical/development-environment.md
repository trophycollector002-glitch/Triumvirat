# Development Environment and Tooling Setup

This document describes the environment dependencies, diagnostic tooling, external AI skills inventory, and MCP configurations required to develop **Triumvirat** on a Windows workstation.

---

## 1. Tooling Requirements Matrix

### Foundation Tier (Required for Repository Initialization & Tooling)
| Tool | Minimum Version | Reference / Tested Version | Purpose | Validation Rule |
| :--- | :--- | :--- | :--- | :--- |
| **Git** | `>= 2.20` | `2.24.1` | Version control & branch management | Enforced by `doctor.ps1` |
| **PowerShell** | `>= 5.1` (or PS 7+) | `5.1.26100` | Automation & diagnostics | Enforced by `doctor.ps1` |
| **Python** | `>= 3.10` | `3.13.5` | Asset processing & validation tooling | Enforced by `doctor.ps1` |
| **Pillow (PIL)** | `>= 10.0` | `12.1.1` | Image manipulation & border validation | Enforced by `doctor.ps1` |
| **Node.js** | `>= 18.0` | `22.17.1` | Package management & AI tooling | Enforced by `doctor.ps1` |
| **npm / npx** | `>= 9.0` | `11.6.2` | CLI script & package execution | Enforced by `doctor.ps1` |

### Engine & Gameplay Tier (Required for I00-P03+)
| Tool | Reference Version | Status | Purpose | Configuration Baseline |
| :--- | :--- | :--- | :--- | :--- |
| **Godot Engine 4** | `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`) | **Operational** | 2D Game engine & headless runner | GL Compatibility, 2D Pixel-art (Nearest), Viewport 1920x1080 (D021) |

### Optional Tooling & Optimizations
| Tool | Purpose | Operational Check |
| :--- | :--- | :--- |
| **Ripgrep (`rg`)** | Fast pattern matching in files | Checked via `rg --version` (ExitCode 0) |
| **Codebase Memory MCP** | Structural graph indexing & code intelligence | Checked via executable version call (ExitCode 0) |
| **Context7** | External documentation lookup | Querying external Godot/Pillow API docs |
| **AI Agent CLIs** | Gemini CLI (`0.73.0`) / Codex CLI | Operational development agents |

---

## 2. Environment Diagnostics (`doctor.ps1`)

The repository includes a portable, read-only diagnostic script at `tools/environment/doctor.ps1`.

### Portable Godot Discovery Order
To avoid machine-specific hardcoded paths, `doctor.ps1` searches for Godot in the following order:
1. Explicit `-GodotPath <path>` parameter passed by the caller.
2. `GODOT_BIN` environment variable (if defined and exists).
3. `GODOT4_BIN` environment variable (if defined and exists).
4. System `PATH` (`godot.exe`, `godot4.exe`, `godot`, `godot4`).
5. Generic standard installation locations (`Program Files\Godot\`, Steam Godot, Scoop shims, Chocolatey).

### Diagnostic Features
- **Strict Version Checking**: Validates detected tools against documented minimum version thresholds.
- **Error Preservation**: When an explicit `-GodotPath` is passed and invalid, preserves the specific failure message rather than falling back to defaults.
- **Optional Tool Health**: Validates execution success and exit codes before marking optional tools as operational.
- **Phase Distinction**: Differentiates foundation dependencies from engine requirements (`-FailOnMissingEngine`).

### Usage Commands
```powershell
# Standard diagnostic check (verifies current foundation requirements)
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1

# Detailed output showing executable paths and notes
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -Detailed

# Structured JSON output for automated toolchains
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -Json

# Strict check enforcing operational Godot 4.x engine
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -FailOnMissingEngine

# Specify an explicit Godot executable
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -GodotPath "C:\Tools\Godot\godot.exe" -FailOnMissingEngine
```

---

## 3. Shared AI Skills Inventory & Reproducibility

AI agent skills reside in `.agents/skills/`.
- **Git Policy**: External skills are excluded from version control (`.agents/skills/*` in `.gitignore`). Project-specific skills (`.agents/skills/triumvirat-*/`) are versioned.
- **Upstream Repository**: [`gamedev-skills/awesome-gamedev-agent-skills`](https://github.com/gamedev-skills/awesome-gamedev-agent-skills)
- **Manifest Lock**: Tracked in `skills-lock.json` at repository root with exact relative skill paths and SHA-256 hashes.

### Selected External Skills
| Skill Name | Domain / Focus | Relevance to Triumvirat |
| :--- | :--- | :--- |
| `godot-gdscript` | Godot 4 GDScript 2.0 static typing, coroutines, patterns | Core language standard |
| `godot-nodes-scenes` | Scene-tree composition, instantiation, resource loading | Game architecture & board setup |
| `godot-signals-groups` | Decoupled event communication via Callables | Turn triggers & event-driven UI |
| `godot-gdscript-headless-testing` | Headless test execution with CLI exit codes | CI & automated regression verification |
| `godot-resources` | Data-driven custom `.tres` resources | Tile, building, and economy definitions |
| `godot-tilemap` | 2D tilemaps, TileMapLayer, coordinate conversion | Board grid geometry and cell rendering |
| `godot-ui-control` | Control nodes, theme styling, layout anchors | HUD, menus, and turn banners |
| `godot-animation` | Tweens, AnimationPlayer, visual juice | Placement feedback & procedural animations |
| `godot-shaders` | CanvasItem 2D shaders | Highlight glows, tile selection feedback |
| `game-ui-ux` | HUD layout guidelines, contrast, accessibility | Tactical board UI readability |
| `game-feel` | Visual punch, tween easing, feedback loops | Satisfying tile placement experience |
| `input-systems` | Action mappings, deadzones, click handling | Mouse and keyboard board interaction |
| `save-systems` | Atomic serialization & versioned state saves | Match persistence (Iteration I09) |
| `performance-optimization` | 2D draw calls, batching, garbage collection | High framerate board rendering |
| `create-game-assets` | Art brief validation, transparency, palettes | Tile illustration technical processing |
| `camera-systems` | 2D camera panning, bounds clamping, zoom | Board navigation & focus |
| `ai-behavior-trees-utility-ai` | Decision trees & utility scoring for AI | Computer opponent (Iteration I06) |
| `game-ai` | Turn evaluation & pathfinding AI logic | AI heuristics (Iteration I06) |

### External Skills Restoration Procedure
If `.agents/skills/` needs to be restored on a fresh checkout:
1. Clone the upstream repository into a temporary directory:
   ```powershell
   git clone https://github.com/gamedev-skills/awesome-gamedev-agent-skills.git temp-skills
   ```
2. Read `skills-lock.json` to identify tracked skills and relative paths. For each skill:
   Copy `temp-skills/<skillPath>/..` into `.agents/skills/<skillName>/`.
3. **Hash Semantics Notice (R01)**: The `computedHash` in `skills-lock.json` is generated by the skills management tooling and does not represent a plain SHA-256 of `SKILL.md` alone. Because `skills-lock.json` tracks upstream repository paths without a pinned Git commit hash, existing working skills should not be reinstalled or overwritten unnecessarily.
4. Remove `temp-skills`.

---

## 4. Minimal Project Architecture & Engine Settings

Initialized in `I00-P03`, the Godot project uses the following architecture:

```text
Triumvirat/
├── project.godot            # Root engine configuration
├── src/
│   ├── core/                # Deterministic gameplay logic (independent of rendering)
│   ├── scenes/
│   │   └── main/            # Startup scene (main.tscn, main.gd)
│   ├── ui/                  # HUD, menus, and UI components
│   └── data/                # Data-driven definitions (tile, building, economy resources)
├── assets/
│   ├── tiles/               # AI-generated illustrated tile sprites (128x128 PNG)
│   ├── ui/                  # UI skins, icons, and textures
│   ├── fonts/               # Pixel-art and bitmap fonts
│   └── audio/               # Music and sound effects
├── tests/                   # Headless GDScript tests (Iteration I00-P04)
├── tools/
│   └── environment/         # Environment diagnostic doctor script (doctor.ps1)
└── docs/                    # Architectural and technical documentation
```

### Engine Configuration Highlights
- **Renderer**: `gl_compatibility` (`rendering/renderer/rendering_method="gl_compatibility"`). Lightweight, highly portable baseline for 2D desktop graphics.
- **Texture Filter**: Nearest-Neighbor (`rendering/textures/canvas_textures/default_texture_filter=0`). Guarantees crisp pixel art without interpolation blur.
- **Viewport & Scaling (D021)**: `1920x1080` logical reference viewport, `display/window/stretch/mode="canvas_items"`, `display/window/stretch/aspect="keep"`. Allows clean integer scaling while adapting to resized windows.
- **Main Scene**: `res://src/scenes/main/main.tscn`. Displays project initialization status and a 16x16 procedural pixel-art test pattern to verify nearest filtering.
- **Automated Validation**: See [docs/technical/validation.md](validation.md) for test runners, asset validator, and unified validation suite (`tools/validation/validate.ps1`).

---

## 5. Clean Environment Reproduction Guide

To set up a fresh Windows development workstation:
1. **Clone repository**:
   ```powershell
   git clone https://github.com/trophycollector002-glitch/Triumvirat.git
   cd Triumvirat
   git checkout develop
   ```
2. **Install Python & Pillow**:
   ```powershell
   winget install Python.Python.3.13
   pip install -r requirements.txt
   ```
3. **Install Node.js & Gemini CLI**:
   ```powershell
   winget install OpenJS.NodeJS.LTS
   npm install -g @google/gemini-cli
   ```
4. **Obtain Godot 4.7.2**:
   - Download Godot 4.7.2-stable console executable.
   - Add Godot to system `PATH` or set environment variable:
     ```powershell
     [Environment]::SetEnvironmentVariable("GODOT_BIN", "C:\Tools\Godot\godot.exe", "User")
     ```
5. **Run Diagnostic Doctor**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -FailOnMissingEngine
   ```
