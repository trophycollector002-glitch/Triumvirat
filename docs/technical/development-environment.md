# Development Environment and Tooling Setup

This document describes the environment dependencies, diagnostic tooling, external AI skills inventory, and MCP configurations required to develop **Triumvirat** on a Windows workstation.

---

## 1. Tooling Requirements Matrix

### Foundation Tier (Required for Current Initialization Phase)
| Tool | Minimum Version | Detected / Tested Version | Purpose | Installation / Source |
| :--- | :--- | :--- | :--- | :--- |
| **Git** | `>= 2.20` | `2.24.1` | Version control | [git-scm.com](https://git-scm.com/) |
| **PowerShell** | `>= 5.1` (or PS 7+) | `5.1.26100` | Automation & diagnostics | Built-in Windows or [PowerShell GitHub](https://github.com/PowerShell/PowerShell) |
| **Python** | `>= 3.10` | `3.13.5` | Asset processing & scripting | [python.org](https://www.python.org/) |
| **Pillow (PIL)** | `>= 10.0` | `12.1.1` | Image manipulation & validation | `pip install Pillow` |
| **Node.js** | `>= 18.0` | `22.17.1` | Package management & tooling | [nodejs.org](https://nodejs.org/) |
| **npm / npx** | `>= 9.0` | `11.6.2` | CLI script execution | Bundled with Node.js |
| **AI Agent CLI** | Current | Gemini CLI `0.73.0` | Agent implementation | `npm install -g @google/gemini-cli` |

### Engine & Gameplay Tier (Required for I00-P03+)
| Tool | Target Version | Status | Purpose | Installation / Source |
| :--- | :--- | :--- | :--- | :--- |
| **Godot Engine 4** | `4.3+` / `4.7.x` | `4.7.2-stable` verified | 2D Game engine & headless runner | [godotengine.org](https://godotengine.org/download) |

### Optional Tooling & Optimizations
| Tool | Purpose | Recommended Command / Source |
| :--- | :--- | :--- |
| **Ripgrep (`rg`)** | Fast pattern matching in files | `winget install BurntSushi.ripgrep.MSVC` or `scoop install ripgrep` |
| **Codebase Memory MCP** | Structural graph indexing | [DeusData/codebase-memory-mcp](https://github.com/DeusData/codebase-memory-mcp) |
| **Context7** | External documentation lookup | [upstash/context7](https://github.com/upstash/context7) |

---

## 2. Environment Diagnostics (`doctor.ps1`)

The repository includes a portable, read-only diagnostic script at `tools/environment/doctor.ps1`.

### Usage Commands
```powershell
# Standard diagnostic check (verifies current foundation requirements)
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1

# Detailed output showing executable paths and notes
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -Detailed

# Structured JSON output for automated toolchains
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -Json

# Verify Godot with an explicit path or strict engine enforcement
powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1 -GodotPath "C:\Path\To\godot.exe" -FailOnMissingEngine
```

### Exit Codes
- `0`: All required dependencies for the current phase are installed and operational.
- `1`: One or more required dependencies are missing or returned an error.

---

## 3. Shared AI Skills Inventory

AI agent skills reside in `.agents/skills/`.
- **Git Policy**: External skills are excluded from version control (`.agents/skills/*` in `.gitignore`). Project-specific skills (`.agents/skills/triumvirat-*/`) are versioned.
- **Upstream Repository**: [`gamedev-skills/awesome-gamedev-agent-skills`](https://github.com/gamedev-skills/awesome-gamedev-agent-skills)
- **Manifest Lock**: Tracked in `skills-lock.json` at repository root.

### Selected and Installed External Skills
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

---

## 4. MCP Configuration References

### 4.1 Codebase Memory MCP
- **Binary**: `codebase-memory-mcp.exe`
- **Installation**: Configured in client agent `settings.json` under `mcpServers`.
- **Verification**: Run `mcp_codebase-memory-mcp_list_projects` or `index_status`.
- **Usage Policy**: See [docs/technical/ai-tooling.md](ai-tooling.md#2-codebase-memory-mcp-integration).

### 4.2 Context7
- **Source**: `https://github.com/upstash/context7`
- **Setup**: Can be configured as a remote MCP endpoint or local package.
- **Privacy Policy**: Never send proprietary repository code or credentials. See [docs/technical/ai-tooling.md](ai-tooling.md#3-context7-technical-documentation-lookup).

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
   pip install Pillow
   ```
3. **Install Node.js & Gemini CLI**:
   ```powershell
   winget install OpenJS.NodeJS.LTS
   npm install -g @google/gemini-cli
   ```
4. **Obtain Godot 4.x**:
   - Download Godot 4.x (standard 64-bit console executable).
   - Add Godot to system `PATH` or set environment variable:
     ```powershell
     [Environment]::SetEnvironmentVariable("GODOT_BIN", "C:\Tools\Godot\godot.exe", "User")
     ```
5. **Run Diagnostic Doctor**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\environment\doctor.ps1
   ```
