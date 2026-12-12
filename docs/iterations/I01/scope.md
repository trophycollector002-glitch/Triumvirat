# Iteration I01 — Scope: First Playable Prototype

## 1. Objective

Deliver the first complete, playable match of **Triumvirat** (`v0.1.0`), establishing and validating the fundamental core gameplay loop:

$$\text{Select Tile} \longrightarrow \text{Place Tile} \longrightarrow \text{Collect Resources (Turn-by-Turn)} \longrightarrow \text{Reach Victory}$$

In accordance with the [Gameplay First](../../../WORKFLOW.md#41-gameplay-first) principle ([D015](../../decisions.md#d015-gameplay-first-principle), [D017](../../decisions.md#d017-iterative-playable-releases)), Iteration `I01` transitions Triumvirat from technical foundation to observable, interactive gameplay.

---

## 2. Strategic Context

Iteration `I00` successfully established the technical foundation, automated headless validation harness, CI pipeline, and Windows export capabilities. With `I00` formally approved and closed, `I01` focuses strictly on the simplest viable ruleset required to validate player interaction, board topology, turn cycling, economic feedback, and victory evaluation.

Strategic depth, tile edge compatibility, and multiple building types are intentionally deferred to subsequent iterations to prioritize mechanical correctness, visual feedback, and testability.

---

## 3. Approved Scope & Features

### Board & Navigation
- **12 × 12 Square Grid**: 144 cells total capacity, starting empty except for initial player tiles ([D023](../../decisions.md#d023-board-dimensions-and-navigation), [D024](../../decisions.md#d024-empty-initial-board)). Configurable in data without rewriting gameplay logic.
- **Bounded Camera Edge-Scrolling**: Automatic viewport panning when moving the cursor near viewport edges; strictly clamped to board boundaries ([D023](../../decisions.md#d023-board-dimensions-and-navigation)).
- **Fixed Full HD UI**: 1920 × 1080 logical reference resolution ([D021](../../decisions.md#d021-single-full-hd-reference-resolution), [D032](../../decisions.md#d032-initial-gameplay-interface)).

### Content & Setup
- **Single Playable Tile Type**: The House (`Maison`), an illustrated medieval pixel-art building producing gold ([D025](../../decisions.md#d025-single-initial-tile-type)). Reused for starting and subsequent tiles.
- **Two-Player Hot-Seat Symmetrical Setup**: Player 1 starts at `(0, 5)`; Player 2 starts at `(11, 5)`. Both begin with 0 gold and 1 owned House ([D026](../../decisions.md#d026-initial-player-positions)).
- **Clear Ownership Indicators**: Visual color markers distinguish player territories (provisional Blue vs. Red, [D026](../../decisions.md#d026-initial-player-positions)).

### Rules & Mechanics
- **Placement Allowance**: At most 1 free House placement per player per turn ([D027](../../decisions.md#d027-placement-allowance-and-adjacency-rules)).
- **Orthogonal Adjacency Requirement**: A placement is valid only on an empty board cell orthogonally adjacent to at least one tile already owned by the active player ([D027](../../decisions.md#d027-placement-allowance-and-adjacency-rules)). Diagonal adjacency alone or adjacency to opponent tiles is invalid.
- **Start-of-Turn Production**: Each owned House yields 1 gold at the start of its owner's turn ([D028](../../decisions.md#d028-start-of-turn-resource-production)). Newly placed Houses produce starting on the player's next turn.
- **Economic Victory Condition**: Single resource (`gold`). Victory triggers immediately when a player reaches or exceeds 20 gold, evaluated directly after start-of-turn production ([D029](../../decisions.md#d029-initial-resource-economy-and-victory)).

### Player Interaction & Interface
- **Tile Placement Mode**: Selection from construction panel, valid cell highlighting, semi-transparent preview following hovered cell, visual feedback for valid/invalid placement, left-click confirmation, cancel via right-click or Escape ([D030](../../decisions.md#d030-tile-placement-interaction)).
- **Manual Turn Ending**: Explicit `Terminer le tour` button; players may pass without placing ([D031](../../decisions.md#d031-manual-turn-completion)).
- **Three-Zone HUD**: Top status bar (gold, victory progress, active player), central scrollable viewport, right-hand construction and turn control panel ([D032](../../decisions.md#d032-initial-gameplay-interface)).
- **Victory Screen & Restart**: Terminal victory state disabling further actions, displaying the winner, and providing a complete match restart back to the initial state.

---

## 4. Key Deliverables

1. **`I01-P01` — Specifications & Iteration Setup**:
   - Register decisions `D023`–`D032`.
   - Formal closure of iteration `I00`.
   - Authoritative functional and technical specifications for `I01`.
   - Task backlog and measurable acceptance criteria.

2. **`I01-P02` — Minimal Gameplay Engine**:
   - Decoupled, deterministic GDScript match configuration, board state, player state, tile catalog, placement rules, production calculation, turn controller, and victory logic.
   - Comprehensive headless unit tests verifying all rules and invariants.

3. **`I01-P03` — Initial Graphical Assets**:
   - Coherent medieval pixel-art assets: Empty ground tile and House tile (128 × 128 PNG RGBA).
   - Technical asset validation via Python/Pillow tooling and visual composition test.

4. **`I01-P04` — Interactive Board & Camera**:
   - 2D grid rendering, independent ownership visual overlays, coordinate picking, bounded camera edge-scrolling, construction preview, and placement feedback.

5. **`I01-P05` — Gameplay Interface & Match Integration**:
   - Full HD UI integration: Top HUD, right-hand construction panel, turn progression, victory display, and match restart.
   - Complete end-to-end playable local match.

6. **`I01-VAL01` — End-to-End Validation & Playtest Delivery**:
   - Full automated test suite execution (engine, assets, gameplay).
   - Delivery of updated standalone Windows executable at `build/windows/Triumvirat.exe` (`v0.1.0`) with provenance manifest.
   - Hand-off for Product Owner visual playtest and milestone review.

---

## 5. Explicit Exclusions for Iteration I01

The following mechanics and systems are strictly excluded from `I01`:

- **Multiple Building Types**: No Castle, Church, Farm, Barracks, Market, or neutral buildings ([D025](../../decisions.md#d025-single-initial-tile-type)).
- **Tile Purchase & Inventory**: Placement is free (0 cost); no gold spending, marketplace, or tile draw decks ([D027](../../decisions.md#d027-placement-allowance-and-adjacency-rules), [D029](../../decisions.md#d029-initial-resource-economy-and-victory)).
- **Multiple Resources**: Only `gold` is active; no military manpower, faith, or raw materials ([D029](../../decisions.md#d029-initial-resource-economy-and-victory)).
- **Tile-Edge Compatibility**: 4-edge compatibility mechanics ([D006](../../decisions.md#d006-tile-edge-compatibility)) are deferred to `I02`.
- **Tile Rotation**: Tiles cannot be rotated.
- **Board Modifiers**: No natural obstacles, impassable terrain, or pre-existing resource nodes ([D024](../../decisions.md#d024-empty-initial-board)).
- **Synergies & Complex Effects**: No adjacency bonuses or modifier stacking engines ([D028](../../decisions.md#d028-start-of-turn-resource-production)).
- **AI Opponents**: Hot-seat local multiplayer between two human players only.
- **Networking & Online**: No remote multiplayer.
- **Save / Load & Settings**: No persistence across runs; no audio or control remapping.
