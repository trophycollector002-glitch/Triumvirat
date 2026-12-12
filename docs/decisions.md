# Architectural and Game Design Decisions

This document is the canonical register of approved decisions for **Triumvirat**. All contributors and AI agents must adhere to these decisions unless formally superseded by a subsequent approved decision.

---

## Decision Index

| ID | Topic | Decision Summary | Status |
| :--- | :--- | :--- | :--- |
| `D001` | Project Identity | Game is named *Triumvirat*, an original turn-based medieval tile-placement strategy game | Approved |
| `D002` | Turn-Based Strategy | Gameplay follows a strictly turn-based structure | Approved |
| `D003` | Shared Board | Players compete on a shared common grid rather than separate boards | Approved |
| `D004` | Square Grid Geometry | The game board uses a square grid cell system | Approved |
| `D005` | Territorial Expansion | Placed tiles must be adjacent and connected to player-owned territory | Approved |
| `D006` | Tile-Edge Compatibility | Tile placement validity is governed by 4 independent edge compatibility rules | Approved |
| `D007` | Three Victory Paths | Players pursue three strategic paths to victory: Economic, Military, Religious | Approved |
| `D008` | Engine and Language | Project is built using Godot 4.x with Typed GDScript | Approved |
| `D009` | Pure 2D Rendering | Rendering is executed exclusively through Godot's 2D engine pipeline | Approved |
| `D010` | Top-Down Perspective | Board presentation is a fixed top-down orthographic perspective | Approved |
| `D011` | Medieval Pixel Art | Visual identity is stylized medieval pixel art | Approved |
| `D012` | Fully Illustrated Tiles | Tiles are fully illustrated thematic scenes rather than abstract icons | Approved |
| `D013` | AI-Generated Assets | Predefined AI illustration generation is the primary production method for art assets | Approved |
| `D014` | Technical Asset Tooling | Python and Pillow provide deterministic asset validation and technical corrections | Approved |
| `D015` | Gameplay First Principle | Playable functionality and observable gameplay progress take priority over speculative architecture | Approved |
| `D016` | Artistic Consistency | Visual coherence and readability are enforced from early prototypes via representative board testing | Approved |
| `D017` | Iterative Playable Releases | Every gameplay iteration must deliver a complete playable release (I00 being the sole technical exception) | Approved |
| `D018` | Shared AI Workflow | Codex and Gemini CLI act as interchangeable development agents operating on explicit prompts | Approved |
| `D019` | GitHub as Source of Truth | GitHub repository is the sole persistent and authoritative reference for code, assets, and specs | Approved |
| `D020` | Context and Token Efficiency | AI workflows must optimize context consumption without compromising engineering rigor | Approved |
| `D021` | Full HD Reference Resolution | Single logical design resolution of 1920 × 1080 (16:9) for all screens, UI, and compositions | Approved |
| `D022` | Permanent Playtest Executable | Standalone Windows executable at `build/windows/Triumvirat.exe` delivered with every iteration | Approved |

---

## Detailed Decisions

### D001: Project Identity
- **Topic**: Game Concept & Title
- **Decision**: The project is named *Triumvirat*, an original turn-based medieval strategy game centered on tile placement and territorial control.
- **Status**: Approved
- **Rationale**: Establishes a distinct thematic identity focusing on three competing powers/pillars in a medieval realm.

### D002: Turn-Based Strategy
- **Topic**: Core Game Loop
- **Decision**: The game operates strictly as turn-based; players take alternating turns to execute actions.
- **Status**: Approved
- **Rationale**: Emphasizes tactical planning, deliberation, and board-game elegance over reaction time.

### D003: Shared Territorial Board
- **Topic**: Map Architecture
- **Decision**: All players place tiles on a single, shared game board.
- **Status**: Approved
- **Rationale**: Maximizes player interaction, territorial friction, border contention, and strategic blocking.

### D004: Square-Grid Geometry
- **Topic**: Grid Mathematics
- **Decision**: The game utilizes square grid cells rather than hexagonal or irregular meshes.
- **Status**: Approved
- **Rationale**: Provides clear orthogonal adjacency, predictable 4-edge alignment, and straightforward mathematical representation.

### D005: Territorial Expansion
- **Topic**: Tile Placement Rules
- **Decision**: Newly placed tiles must be adjacent and connected to at least one existing tile owned by the player.
- **Status**: Approved
- **Rationale**: Prevents arbitrary board scattering and enforces cohesive territorial growth and frontier defense.

### D006: Tile-Edge Compatibility
- **Topic**: Adjacency Mechanics
- **Decision**: Each tile defines four independent edges (N, E, S, W); placements must match or be compatible with adjoining edges.
- **Status**: Approved
- **Rationale**: Introduces spatial puzzles and strategic constraints reminiscent of classic tile-placement tabletop games.

### D007: Three Victory Paths
- **Topic**: Win Conditions
- **Decision**: Victory is achieved by reaching a predefined target along one of three paths: Economic, Military, or Religious.
- **Status**: Approved
- **Rationale**: Supports diverse playstyles and counter-strategies, preventing one-dimensional dominant tactics.

### D008: Godot Engine and GDScript
- **Topic**: Technology Stack
- **Decision**: Godot 4.x with Typed GDScript is the game engine and scripting environment.
- **Status**: Approved
- **Rationale**: Fast iteration, robust native 2D features, excellent headless testing capabilities, and clean version control integration.

### D009: Pure 2D Rendering
- **Topic**: Rendering Pipeline
- **Decision**: The project uses Godot's dedicated 2D canvas pipeline, avoiding 3D-in-2D techniques.
- **Status**: Approved
- **Rationale**: Ensures pixel-perfect alignment, minimal rendering overhead, and crisp texture sampling.

### D010: Top-Down Perspective
- **Topic**: Camera & Viewpoint
- **Decision**: The board camera uses a fixed top-down orthographic view.
- **Status**: Approved
- **Rationale**: Guarantees unobstructed visibility across all tiles, borders, and ownership indicators.

### D011: Medieval Pixel Art
- **Topic**: Art Style
- **Decision**: The visual art style is cohesive medieval pixel art.
- **Status**: Approved
- **Rationale**: Balances nostalgic aesthetic appeal, readability, and compatibility with grid-based strategic board games.

### D012: Fully Illustrated Tiles
- **Topic**: Tile Visual Representation
- **Decision**: Each tile features a full thematic illustration depicting landscape, buildings, or roads.
- **Status**: Approved
- **Rationale**: Creates an emergent, beautiful medieval landscape as the board fills during play.

### D013: AI-Generated Graphical Assets
- **Topic**: Asset Production
- **Decision**: Predefined AI-generated illustrations serve as the primary source for visual assets.
- **Status**: Approved
- **Rationale**: Enables rapid asset creation tailored to specific thematic prompts and visual styles.

### D014: Automated Technical Asset Verification
- **Topic**: Asset Validation Pipeline
- **Decision**: Python and Pillow scripts are utilized for automated verification of dimensions, alpha channels, and borders.
- **Status**: Approved
- **Rationale**: Prevents asset defects, inconsistent scales, or bad alpha blending from reaching the game engine.

### D015: Gameplay First Principle
- **Topic**: Development Methodology
- **Decision**: Playable mechanics and observable progress take absolute precedence over speculative architecture and premature polish.
- **Status**: Approved
- **Rationale**: Ensures continuous playable validation and avoids wasted engineering on unproven design assumptions.

### D016: Artistic Consistency Principle
- **Topic**: Visual Production Philosophy
- **Decision**: Art assets must maintain cohesion from early iterations, validated in representative board mockups with limited iteration loops.
- **Status**: Approved
- **Rationale**: Prevents visual disparity across tiles while keeping art production budgets and cycles controlled.

### D017: Iterative Playable Releases
- **Topic**: Delivery Cadence
- **Decision**: Every gameplay iteration produces a playable standalone build for owner playtesting. Iteration I00 is the sole technical exception.
- **Status**: Approved
- **Rationale**: Anchors development around tangible player feedback and empirical verification.

### D018: Shared AI Workflow
- **Topic**: Agent Engineering
- **Decision**: Codex and Gemini CLI are configured as interchangeable agents adhering to common instructions in [AGENTS.md](../AGENTS.md).
- **Status**: Approved
- **Rationale**: Ensures resilience, flexibility, and consistency across development sessions and toolchains.

### D019: GitHub as Authoritative Reference
- **Topic**: Knowledge Architecture
- **Decision**: The GitHub repository is the sole persistent and authoritative source of truth.
- **Status**: Approved
- **Rationale**: Prevents desynchronization across separate conversation sessions, models, and contributors.

### D020: Context and Token Efficiency
- **Topic**: AI Operational Discipline
- **Decision**: AI agents must adhere to strict context management rules (targeted searches, compact summaries, no speculative scans).
- **Status**: Approved
- **Rationale**: Minimizes context window bloat, reduces inference costs, and maintains high reasoning performance.

### D021: Single Full HD Reference Resolution
- **Topic**: Screen & Logical Coordinate Space
- **Decision**: Triumvirat uses a unique, fixed logical reference resolution of 1920 × 1080 pixels (16:9 aspect ratio). All gameplay views, boards, UI elements, HUD, and menus are authored against this coordinate system. Display adaptation and window resizing scale the composition while preserving aspect ratio (`canvas_items` / `keep`). Native asset dimensions (e.g. 128 × 128 tile targets) remain independent of the reference display coordinate space.
- **Status**: Approved
- **Rationale**: Eliminates layout ambiguity, prevents multi-resolution UI fragmentation, and establishes an authoritative authoring baseline.

### D022: Permanent Windows Playtest Executable
- **Topic**: Playtest Delivery & Build Artifacts
- **Decision**: Every completed iteration, including technical initialization iteration I00, must deliver an updated standalone Windows executable at `build/windows/Triumvirat.exe`. The executable must be directly runnable without editor or developer tools. It must be generated after successful automated validation and before Product Owner playtesting. Failed validations or exports must not overwrite the last known functional build. Executables are excluded from Git.
- **Status**: Approved
- **Rationale**: Empowers the Product Owner to perform immediate hands-on playtesting and continuously validates export readiness on every milestone.
