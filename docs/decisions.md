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
| `D023` | Board Dimensions and Navigation | 12 × 12 square board (144 cells), bounded edge-scrolling camera, independent UI | Approved |
| `D024` | Empty Initial Board | Board starts empty except for initial player-owned tiles; no obstacles or terrain modifiers | Approved |
| `D025` | Single Initial Tile Type | Exactly one building type in I01: House (`Maison`), produces gold, reused across match | Approved |
| `D026` | Initial Player Positions | 2 players, symmetrical starting positions at (0, 5) and (11, 5), distinct ownership colors | Approved |
| `D027` | Placement Allowance and Adjacency | Max 1 free House placement per turn; strictly requires orthogonal adjacency to owned tile | Approved |
| `D028` | Start-of-Turn Resource Production | Active player's owned Houses produce gold at turn start; newly placed Houses produce next turn | Approved |
| `D029` | Initial Resource Economy and Victory | Single resource (gold), 1 gold/House/turn, immediate victory upon reaching or exceeding 20 gold | Approved |
| `D030` | Tile Placement Interaction | House selection, valid cell highlighting, preview following cursor, left-click confirm, cancel | Approved |
| `D031` | Manual Turn Completion | Explicit turn ending via "Terminer le tour"; resets placement allowance and triggers production | Approved |
| `D032` | Initial Gameplay Interface | 1920 × 1080 layout with top HUD, main viewport, and right-hand construction/action panel | Approved |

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
- **Decision**: Playable mechanics, observable gameplay increments, and strategic depth take absolute precedence over premature graphical or ergonomic polish. Usability defects impeding gameplay testing are fixed immediately; nonessential polish is deferred to a dedicated high-end polish phase once core systems stabilize, preserving long-term AAA ambition without compromising engineering quality. See [WORKFLOW.md#41-gameplay-first](../WORKFLOW.md#41-gameplay-first).
- **Status**: Approved
- **Rationale**: Avoids premature, lengthy aesthetic iteration loops on volatile early mechanics while ensuring empirical playability and rock-solid architectural foundations.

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
  - **Operational Rebuild Convention**: As a consolidated operational convention, the canonical executable is rebuilt: (1) upon completing any coherent player-visible gameplay or graphical increment; (2) after gameplay corrections requiring Product Owner verification; and (3) systematically at iteration closure. Documentation-only and non-visible internal changes do not trigger a rebuild.
- **Status**: Approved
- **Rationale**: Empowers the Product Owner to perform immediate hands-on playtesting and continuously validates export readiness on every milestone without incurring unnecessary build overhead on non-visual tasks.

### D023: Board Dimensions and Navigation
- **Topic**: Board Geometry & Camera Navigation
- **Decision**: The initial board dimensions are 12 × 12 square cells (total initial capacity of 144 cells). Board dimensions must remain configurable in data/code without rewriting core gameplay logic. The board supports scrolling when its rendered dimensions exceed the available viewport area. Moving the mouse near the edges of the gameplay viewport triggers automatic camera scrolling. Camera movement is strictly constrained to board boundaries, and scrolling is automatically disabled on any axis where the entire board fits within the viewport. Fixed UI elements (HUD, side panels) remain independent from board scrolling. Scrolling speed and activation edge margins must be configurable parameters. Infinite boards and procedural world generation are excluded.
- **Status**: Approved
- **Rationale**: Provides an optimal tactical playground for a short, readable 2-player match while supporting camera navigation without speculative map generation.

### D024: Empty Initial Board
- **Topic**: Initial Board State
- **Decision**: The board starts completely empty except for the initial player-owned tiles. All other 142 cells are available for territorial expansion, subject to standard placement rules. No natural obstacles, neutral structures, terrain modifiers, or pre-existing resource deposits are present in I01.
- **Status**: Approved
- **Rationale**: Simplifies board representation, focuses validation on core territorial placement, and removes extraneous complexity from the first prototype.

### D025: Single Initial Tile Type
- **Topic**: Building Catalog & Tile Types
- **Decision**: Iteration I01 contains exactly one playable tile definition: `house` (player-facing name: `Maison`). The House is an illustrated medieval pixel-art building that produces gold. The same House definition and graphical asset are reused for both initial starting tiles and all subsequently placed player tiles. No other building types (Castle, Church, Farm, Barracks, Market) exist in I01. Empty terrain is a visual board representation, not an additional playable tile type.
- **Status**: Approved
- **Rationale**: Reduces asset scope to the absolute minimum required to prove the core loop (Place -> Produce -> Win).

### D026: Initial Player Positions
- **Topic**: Player Spawning & Setup
- **Decision**: Matches feature two players competing on the same board. Each player begins with exactly one owned House. Initial positions use zero-based grid coordinates (X increasing rightward, Y increasing downward): Player 1 at `(0, 5)` and Player 2 at `(11, 5)`. These positions provide horizontal symmetry along the central band on the 12 × 12 board. For configurable board dimensions, equivalent opposite-edge positions must be derived using a consistent central-row convention. Distinct ownership indicators are rendered on the tiles (provisional colors: Blue for Player 1, Red for Player 2).
- **Status**: Approved
- **Rationale**: Guarantees fair, symmetrical starting conditions with sufficient distance between players to allow territorial development before confrontation.

### D027: Placement Allowance and Adjacency Rules
- **Topic**: Placement Mechanics & Territorial Adjacency
- **Decision**: Each player may place at most one House during their turn. Placement cost is 0 (free in I01). A placement is valid if and only if: the match is active, the acting player is the active player, the player has not yet placed a tile during the current turn, the target cell is within board boundaries, the target cell is empty, and at least one orthogonally adjacent cell contains a tile owned by the active player. Diagonal adjacency alone is insufficient; adjacency to opponent tiles does not grant eligibility. Invalid placement attempts alter neither game state nor the placement allowance. Players may voluntarily finish their turn without placing. Four-edge compatibility mechanics (D006) remain approved but are deferred to I02.
- **Status**: Approved
- **Rationale**: Implements fundamental contiguous territorial expansion (D005) with clear, deterministic adjacency validation.

### D028: Start-of-Turn Resource Production
- **Topic**: Economy & Turn Lifecycle
- **Decision**: All Houses owned by the active player automatically produce gold at the beginning of that player's turn. Production occurs exactly once per turn. Produced gold is immediately added to the player's resource balance. A newly placed House begins producing during its owner's subsequent turn. Inactive players do not collect resources during another player's turn. Passing a turn does not forfeit previously accumulated resources.
- **Status**: Approved
- **Rationale**: Establishes an intuitive, predictable economic cycle where territorial growth yields compounding economic returns.

### D029: Initial Resource Economy and Victory
- **Topic**: Resources & Victory Conditions
- **Decision**: Iteration I01 uses exactly one active resource: `gold`. The initial balance is 0 gold per player, initial Houses is 1 per player, production is 1 gold per owned House per turn, placement cost is 0, placement allowance is 1 per turn, and the gold victory threshold is 20 gold. These parameters must be configurable via lightweight data definitions. Victory occurs immediately when a player's gold balance reaches or exceeds 20. Victory is evaluated directly following start-of-turn production. Upon victory, the match transitions to a terminal state and the winning player cannot perform further gameplay actions. No purchasing, spending, military, or religious production exists in I01; the tri-pillar victory model (D007) remains the long-term objective.
- **Status**: Approved
- **Rationale**: Provides a clear, finite game length (~6 turns of active placement for the winner) and measurable termination criteria for prototype playtesting.

### D030: Tile Placement Interaction
- **Topic**: Input & Placement Feedback
- **Decision**: The player initiates construction by selecting the House from the construction panel. When construction mode is active: valid placement cells are visually highlighted on the board, a semi-transparent House preview follows the hovered cell, valid and invalid placement states are visually distinguishable (e.g. green/red feedback with complementary visual cues), left-click confirms a valid placement, and right-click or Escape cancels selection. Invalid click attempts do not change game state. After a valid placement, construction mode exits, the placement allowance is consumed, and the construction action becomes disabled until the player's next turn. Gameplay state validation remains authoritative regardless of visual preview state.
- **Status**: Approved
- **Rationale**: Provides direct visual feedback, prevents accidental misclicks, and ensures clean interaction ergonomics.

### D031: Manual Turn Completion
- **Topic**: Turn Management & State Transitions
- **Decision**: The player explicitly clicks `Terminer le tour` to finish their turn. Placing a House does not automatically end the turn; a player may also end their turn without placing. The turn transition sequence: cancels any active construction selection, switches the active player, resets the newly active player's placement allowance, executes start-of-turn resource production for that player, and evaluates the victory threshold. The turn lifecycle must strictly prevent duplicate resource collection and unintended repeated transitions.
- **Status**: Approved
- **Rationale**: Leaves tactical pacing in the player's hands, allowing review of the board before passing the turn to the opponent.

### D032: Initial Gameplay Interface
- **Topic**: UI Layout & Presentation
- **Decision**: The gameplay interface is authored for the 1920 × 1080 logical reference resolution (D021) and structured into three primary zones: (1) Top HUD displaying player gold balances, ownership colors, victory progress (gold / 20), and active player indicator; (2) Main gameplay viewport displaying the shared scrollable board; (3) Right-hand construction and action panel displaying House illustration, name (`Maison`), production info (`+1 Or / tour`), placement availability status, and the `Terminer le tour` action button. The layout is provisional and must remain adaptable to future tile offers, costs, inventories, and building descriptions.
- **Status**: Approved
- **Rationale**: Separates game world navigation from fixed interface controls while establishing an extensible layout foundation for future iterations.
