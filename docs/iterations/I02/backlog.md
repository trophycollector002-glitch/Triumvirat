# Iteration I02 — Backlog: Four-Edge Tile Connectivity

This backlog tracks the foundational gameplay tasks required to deliver the second playable milestone of **Triumvirat** (`v0.2.0`).

---

## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I02-P01`** | Tile connectivity specifications and target design consolidation | **Reviewed & Approved** | [prompts/I02-P01.md](prompts/I02-P01.md) |
| **`I02-P02`** | Core edge compatibility model and 4-tile catalog | **Reviewed & Approved** | [prompts/I02-P02.md](prompts/I02-P02.md) |
| **`I02-P03`** | Three production road pixel-art assets | **Reviewed & Approved** | [prompts/I02-P03.md](prompts/I02-P03.md) |
| **`I02-P04`** | Playable interface integration & incompatible edge feedback | **Reviewed & Approved** | [prompts/I02-P04.md](prompts/I02-P04.md) |
| **`I02-VAL01`** | End-to-end regression validation and playtest delivery | **Reviewed & Approved** | [prompts/I02-REL01.md](prompts/I02-REL01.md) |
| **`I02-REL01`** | Milestone closure and repository versioning (`v0.2.0`) | **Implemented (Release Prepared)** | [prompts/I02-REL01.md](prompts/I02-REL01.md) |

---

## Task Details

### I02-P01: Specifications and Target Design Consolidation
- **Scope**:
  - Consolidate approved decisions `D033` through `D053` in `docs/decisions.md`.
  - Author iteration scope (`docs/iterations/I02/scope.md`), functional specification (`docs/iterations/I02/functional-specification.md`), and technical specification (`docs/iterations/I02/technical-specification.md`).
  - Establish measurable acceptance criteria (`docs/iterations/I02/acceptance.md`) and task backlog (`docs/iterations/I02/backlog.md`).
  - Formulate shared road-edge artwork contract for cross-tile visual alignment.
  - Update `ROADMAP.md`, `STATUS.md`, and `CHANGELOG.md`.
  - Correct stale `I01` release status.
- **Deliverables**: Complete documentation suite for iteration `I02`. (Documentation-only task; no executable rebuild).
- **Status**: Reviewed and approved; remote CI verified ([Run #49110866541](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49110866541)).

### I02-P02: Core Edge Compatibility Model and 4-Tile Catalog
- **Scope**:
  - Extend `TileDefinition` with 4 cardinal edge attributes (`edge_north`, `edge_east`, `edge_south`, `edge_west`), directions enum, offsets, opposite mapping, and accessor methods.
  - Expand `TileCatalog` to load, validate, and expose the 4 tile definitions: House, Straight Road, Road Curve, Road End.
  - Implement structured `PlacementDiagnostics` and update `PlacementValidator` with strict 4-edge matching against all occupied orthogonal neighbors (friendly and opponent).
  - Update `MatchController` with `get_placement_diagnostics`, detached catalog enumeration snapshots (`get_all_tile_definitions`), and single authoritative validation path.
  - Add comprehensive headless GDScript unit tests covering positive and negative edge compatibility scenarios, catalog isolation, and the representative legal road sequence.
- **Deliverables**: Core domain implementation and 49 passing automated tests.
- **Status**: Technically reviewed and [remote CI verified (#49112539053)](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49112539053).

### I02-P03: Three Production Road Pixel-Art Assets
- **Scope**:
  - Integrate the three Product Owner supplied production road tile assets: `straight_road.png`, `road_curve.png`, and `road_end.png` at 128 × 128 PNG RGBA.
  - Strictly adhere to the shared road-edge artwork contract (32px width centered at coordinate 64, contact pixels 48 through 79).
  - Normalize and align assets with `tools/assets/prepare_i02_roads.py` and validate each PNG with `tools/assets/validate_assets.py --profile tile`.
  - Archive raw source artwork in `assets/raw/`.
  - Create visual board preview compositions demonstrating road network continuity across multiple cells via `tools/assets/create_board_preview.py`.
  - Create/update asset review scene (`src/scenes/review/asset_review.tscn`).
- **Deliverables**: Three validated production road assets, previews in `build/previews/i02-p03/`, and asset tests.
- **Status**: Technically reviewed and [remote CI verified (#49114558256)](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49114558256). All three tiles accepted for integration.

### I02-P04: Playable Interface Integration & Incompatible Edge Feedback
- **Scope**:
  - Removed the unused `PlacementValidator.can_place()` adjacency-only fallback. The structured validator rejects missing or invalid definitions and a missing catalog.
  - Update `ConstructionPanel` to display and allow selecting among all four catalog definitions.
  - Update `BoardView` placement hover preview to render red boundary line highlights along contacting mismatched edges based on `PlacementDiagnostics.mismatched_directions`.
  - Ensure empty neighbors and non-contacting edges are not highlighted.
  - Preserve click isolation, double-click protection, and cancellation via Escape or Right-Click.
  - Verify complete match flow in production scene (`src/scenes/main/main.tscn`).
  - Deliver updated canonical standalone Windows executable at `build/windows/Triumvirat.exe` (per D022 operational convention for player-visible increments).
- **Deliverables**: Updated GUI, visual feedback, integration tests, and Windows `0.2.0` playtest candidate.
- **Status**: Technically reviewed and [remote CI verified (#49115703033)](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49115703033). Hands-on playtest validated and approved by Product Owner.

### I02-VAL01: End-to-End Regression Validation and Playtest Delivery
- **Scope**:
  - Execute full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Verify all 16 acceptance criteria categories in `docs/iterations/I02/acceptance.md`.
  - Perform hands-on playtest on standalone Windows executable.
  - Verify road visual alignment, edge mismatch feedback, territorial expansion, and match lifecycle.
  - Deliver candidate `v0.2.0` executable for Product Owner playtest and sign-off.
- **Deliverables**: Full validation report, updated executable, and owner playtest approval.
- **Status**: Reviewed and approved. Product Owner approval confirmed: *"J'ai également vérifié en lançant l'exécutable que le fonctionnement est validé."*

### I02-REL01: Milestone Closure and Repository Versioning (`v0.2.0`)
- **Scope**:
  - Record Product Owner formal playtest approval and feedback.
  - Formally close Iteration `I02`.
  - Synchronize `develop` and `master` branches (fast-forward merge).
  - Create annotated Git tag `v0.2.0`.
  - Rebuild clean standalone Windows executable (`working_tree_dirty = false`).
  - Prepare GitHub Release notes for `v0.2.0`.
- **Deliverables**: Tagged release milestone, clean binary, and release documentation.
- **Status**: Implemented (Release Prepared).
