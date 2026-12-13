# Iteration I02 — Acceptance Criteria: Four-Edge Tile Connectivity

This document establishes the authoritative, measurable acceptance criteria for Iteration `I02` (`v0.2.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

---

## 1. Domain & Topological Compatibility Criteria

### 1.1 Declarative Cardinal Edge Definitions
- [x] **AC-EDGE-01 (Cardinal Edge Definitions)**: Every `TileDefinition` explicitly specifies four cardinal edges (`edge_north`, `edge_east`, `edge_south`, `edge_west`) with valid edge types (`grass` or `road`). Verified in `test_four_tile_catalog_definitions_and_edges`.
  - `House`: North = `grass`, East = `grass`, South = `grass`, West = `grass`.
  - `Straight Road`: North = `grass`, East = `road`, South = `grass`, West = `road`.
  - `Road Curve`: North = `grass`, East = `road`, South = `road`, West = `grass`.
  - `Road End`: North = `grass`, East = `grass`, South = `grass`, West = `road`.

### 1.2 Directional Opposite Mapping
- [x] **AC-EDGE-02 (Opposite-Edge Mapping)**: Edge matching strictly pairs opposing boundary edges: North candidate contacts South neighbor, East candidate contacts West neighbor, South candidate contacts North neighbor, West candidate contacts East neighbor. Verified in `test_edge_topology_constants_and_helpers`.

### 1.3 Homogeneous & Heterogeneous Edge Matching
- [x] **AC-EDGE-03 (Matching Edge Acceptance)**: Contacting edges with identical edge types (`Grass`-to-`Grass`, `Road`-to-`Road`) evaluate as topologically compatible. Verified in `test_edge_compatibility_homogeneous_and_heterogeneous`.
- [x] **AC-EDGE-04 (Mismatched Edge Rejection)**: Contacting edges with differing edge types (`Grass`-to-`Road`, `Road`-to-`Grass`) evaluate as topologically incompatible. Verified in `test_edge_compatibility_homogeneous_and_heterogeneous`.

### 1.4 Comprehensive Multi-Neighbor Verification
- [x] **AC-EDGE-05 (All Occupied Neighbors Checked)**: Edge compatibility is verified against **every** occupied orthogonally adjacent cell, regardless of whether the neighbor tile belongs to the active player or the opponent. Verified in `test_placement_diagnostics_multi_neighbor_and_mismatches`.
- [x] **AC-EDGE-06 (Single-Mismatch Rejection)**: If a candidate location contacts multiple occupied neighbors, the placement is rejected if **even one** contacting edge is incompatible, even if all other contacting edges match. Verified in `test_placement_diagnostics_multi_neighbor_and_mismatches`.

### 1.5 Territorial Adjacency Integration
- [x] **AC-EDGE-07 (Friendly Ownership Requirement)**: At least one orthogonally adjacent occupied cell must belong to the active player ([D005](../../decisions.md#d005-territorial-expansion-and-connectivity)). Adjacency solely to opponent-owned tiles is rejected even if all contacting edges are compatible. Verified in `test_diagnostics_preconditions_and_boundary_checks`.

### 1.6 Neutral Boundaries & Invariance
- [x] **AC-EDGE-08 (Neutral Boundaries & Empty Cells)**: Orthogonal neighbors that are empty cells or outside board boundaries impose no edge matching constraints. A candidate road edge contacting an empty cell or the board edge is permitted. Diagonal neighbors impose no constraint. Verified in `test_placement_diagnostics_multi_neighbor_and_mismatches`.
- [x] **AC-EDGE-09 (Fixed Orientation Invariance)**: Tiles cannot be rotated. Placing a tile at different locations maintains identical cardinal edge assignments. Verified in `test_tile_definition_validation_and_accessors`.

---

## 2. Economics & Match Lifecycle Criteria

### 2.1 Tile Economics
- [x] **AC-ECON-01 (Zero Road Production)**: `Straight Road`, `Road Curve`, and `Road End` produce exactly 0 gold per turn. Verified in `test_mixed_house_and_road_territory_production`.
- [x] **AC-ECON-02 (House Production Preserved)**: `House` produces exactly +1 gold per owned instance per owner turn. Verified in `test_mixed_house_and_road_territory_production`.
- [x] **AC-ECON-03 (Free Placement in I02)**: Placement cost is 0 gold for all four tile definitions in I02. Verified in `test_four_tile_catalog_definitions_and_edges`.

### 2.2 Rejection State Preservation
- [x] **AC-ECON-04 (No State Change on Rejection)**: An invalid placement attempt (whether due to boundary mismatch, occupancy, lack of allowance, or edge incompatibility) leaves board state, player gold balance, and placement allowance completely unaltered. Verified in `test_rejected_commands_conserve_match_state` and `test_representative_legal_road_sequence_and_rejected_straight_road`.

### 2.3 Match Lifecycle Preservation
- [x] **AC-LIFE-01 (Hot-Seat Match Flow)**: Alternating turns, manual end turn via « `Terminer le tour` », start-of-turn gold collection, and economic victory at 20 gold function identically to `I01`. Verified in `test_complete_matches_and_restart_through_production_controls`.
- [x] **AC-LIFE-02 (Match Restart)**: Resetting the match restores starting Houses at `(0, 5)` and `(11, 5)` and resets balances to 0 before initial production. Verified in `test_match_controller.gd`.

---

## 3. User Interface & Visual Feedback Criteria

I02-P04 checks combine production-scene input tests and Windows desktop inspection at 1920 × 1080. The west mismatch was measured at four logical pixels. The standalone executable also rendered two simultaneous red segments on a single candidate and confirmed restart and quit. The board test verifies multiple segments, matching and empty edges, and refresh after moving the camera with a stationary pointer. The integrated scenario rejects Straight Road at (1, 5), builds Curve → Straight Road → Road End → House at (1–4, 5), then reaches 20 gold in Round 12 and restarts.

### 3.1 Catalog Selection
- [x] **AC-UI-05 (Multiple Selectable Tiles)**: The construction panel displays all four tile definitions. Players can select any of the four definitions to enter placement mode.
- [x] **AC-UI-06 (Cancellation Ergonomics)**: Pressing `Escape` or right-clicking cancels the active tile selection without placing or consuming allowance.

### 3.2 Incompatible Edge Visual Feedback
- [x] **AC-FEED-01 (Valid Placement Highlighting)**: When a selected tile is hovered over a cell where all placement conditions (including all edge matches) pass, the cell displays positive green feedback.
- [x] **AC-FEED-02 (Incompatible Edge Highlighting)**: When a selected tile is hovered over a cell that contacts one or more incompatible occupied neighbors:
  - The cell display indicates rejection.
  - Every contacting boundary with an edge mismatch is highlighted with a prominent red indicator line along that specific edge.
- [x] **AC-FEED-03 (No False Mismatch Highlights)**: Empty adjacent edges and matching contacting edges are **not** highlighted in red.
- [x] **AC-FEED-04 (Authoritative Diagnostics)**: The visual highlight consumes `PlacementDiagnostics.mismatched_directions` produced by `PlacementValidator`.

### 3.3 Visual Continuity & Artwork
- [x] **AC-ART-04 (Road Visual Continuity)**: When two compatible road edges connect across adjacent cells, the road graphics visually connect without misalignment, gaps, or offset steps, adhering to the 32px centered artwork contract (pixels 48 through 79 inclusive, representing the geometric interval [48, 80)). Verified in I02-P03 on the native and 50% compositions, on 300% seam crops and in the Godot asset review. The tiles were technically reviewed and accepted for integration before I02-P04. Formal owner playtest approval is pending.
- [x] **AC-ART-05 (Technical Asset Compliance)**: All three road assets (`straight_road.png`, `road_curve.png`, `road_end.png`) are fully opaque 128 × 128 PNG RGBA and pass `validate_assets.py --profile tile`. The Godot regression verifies the definition paths, loading, opacity, exact contact pixels, and matching Straight Road seam material across all five active edges.

---

## 4. Pipeline & Executable Delivery Criteria

I02 passed all seven validation stages with 55 GDScript tests (1,499 assertions) and 12 Python tests. Remote CI succeeded on all tasks (I02-P01 run #49110866541, I02-P02 run #49112539053, I02-P03 run #49114558256, I02-P04 run #49115703033). The embedded pack contains all four production textures. Product Owner hands-on playtest approval received on December 13, 2026: *"J'ai également vérifié en lançant l'exécutable que le fonctionnement est validé."* Every acceptance criterion is supported by recorded evidence.

- [x] **AC-PIPE-07 (Unified Automated Validation)**: `tools/validation/validate.ps1 -RequireAll` passes cleanly with exit code 0.
- [x] **AC-PIPE-08 (Windows Playtest Executable v0.2.0)**: `tools/build/build_windows.ps1` produces a functional standalone executable at `build/windows/Triumvirat.exe` with verified provenance manifest recording version `0.2.0`.
- [x] **AC-PIPE-09 (Product Owner Playtest Approval)**: The Product Owner tests four-edge connectivity, road placement, edge mismatch feedback, and victory in the standalone executable. *Approved by Product Owner on December 13, 2026.*

---

## 5. Representative Test Scenarios

### Positive Scenarios (Must Pass)
1. **House to Grass Neighbor**: Player 1 places `House` (Grass on all sides) adjacent to starting House `(0, 5)`. Contacting edge is Grass-to-Grass $\to$ **Valid**.
2. **Road Curve East of House**: Player 1 attempts to place `Road Curve` at `(1, 5)` East of starting House `(0, 5)`.
   - West edge of Road Curve is `Grass`.
   - East edge of House is `Grass`.
   - Contacting edge is Grass-to-Grass $\to$ **Valid**!
3. **Connecting Straight Road to Road Curve**: With `Road Curve` placed at `(1, 5)` (East edge is `Road`, South edge is `Road`):
   - Player 1 places `Straight Road` at `(2, 5)` (East of `(1, 5)`):
     - West edge of Straight Road is `Road`.
     - East edge of Road Curve is `Road`.
     - Contacting edge is Road-to-Road $\to$ **Valid**!
4. **Connecting Road End to Straight Road**:
   - Straight Road is at `(2, 5)` (East edge is `Road`).
   - Player 1 places `Road End` at `(3, 5)` (East of `(2, 5)`):
     - West edge of Road End is `Road`.
     - East edge of Straight Road is `Road`.
     - Contacting edge is Road-to-Road. North, East, South edges are Grass facing empty cells $\to$ **Valid**!
5. **Closing Road End with House**:
   - Road End at `(3, 5)` has North, East, South as `Grass`.
   - Player 1 places `House` at `(4, 5)` (East of `(3, 5)`):
     - West edge of House is `Grass`.
     - East edge of Road End is `Grass`.
     - Contacting edge is Grass-to-Grass $\to$ **Valid**!

### Negative Scenarios (Must Reject)
1. **Straight Road East of House**: Player 1 attempts to place `Straight Road` at `(1, 5)` East of starting House `(0, 5)`.
   - West edge of Straight Road is `Road`.
   - East edge of House is `Grass`.
   - Contacting edge is Road-to-Grass $\to$ **Rejected** with red highlight on West edge.
2. **Opponent Contact Mismatch**:
   - Player 1 has `Straight Road` at `(5, 5)` with East edge = `Road`.
   - Player 2 has `House` at `(7, 5)` and places `House` at `(6, 5)`:
     - West edge of P2's House is `Grass`.
     - East edge of P1's Straight Road is `Road`.
     - Mismatch on West edge against opponent tile $\to$ **Rejected** with red highlight on West edge.
3. **Corner Multi-Neighbor Conflict**:
   - Cell $(x, y)$ has North neighbor with South edge = `Grass`, and West neighbor with East edge = `Road`.
   - Candidate tile has North edge = `Grass`, West edge = `Grass`.
   - North matches (Grass == Grass), but West fails (Grass != Road) $\to$ **Rejected** with red highlight on West edge only.
4. **Island Placement (No Friendly Neighbor)**:
   - Cell $(x, y)$ matches all edges with adjacent opponent tiles, but has 0 adjacent friendly tiles $\to$ **Rejected** (Territorial connection failure).
