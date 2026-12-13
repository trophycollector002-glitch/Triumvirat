# Current Operational Status

This document provides a concise operational status of the **Triumvirat** project for human contributors and AI development agents.

---

## 1. Project Snapshot

- **Current Iteration**: `I02 — Four-Edge Tile Connectivity (Completed & Closed)` / `I03 — Standard Acquisition and Personal Reserve (Planned)`
- **Project State**: Active prototype development (milestone release prepared)
- **Current Version**: `0.2.0` (Four-Edge Tile Connectivity milestone)
- **Playable Build**: **Available** (`build/windows/Triumvirat.exe`, standalone `0.2.0` release build with embedded project data).
- **Last Implemented Task**: `[I02-REL01] Iteration validation, closure and v0.2.0 release versioning`
- **Current Review Status**: `Iteration I02 completed and closed. Tasks I02-P01 through I02-P04 reviewed and approved. Remote CI verified (#49110866541, #49112539053, #49114558256, #49115703033). Product Owner playtest approved ("J'ai également vérifié en lançant l'exécutable que le fonctionnement est validé."). Release candidate 0.2.0 prepared with clean provenance and annotated tag v0.2.0.`
- **Next Planned Task**: `[I03-P01] Functional and technical specifications for standard tile acquisition and personal reserve`
- **Known Blockers**: None

---

## 2. Implementation Progress

### Completed Foundation (Iteration I00 — Approved & Closed)
- **Governance & Configuration (I00-P01, Reviewed)**: Repository documentation, workflow, agent guidelines, branching model.
- **Environment & Tooling (I00-P02, Reviewed)**: Diagnostic doctor (`tools/environment/doctor.ps1`), progressive context loading (L0–L6), skills inventory.
- **Engine Initialization (I00-P03, Reviewed)**: Root `project.godot` (Godot 4.7.2, GL Compatibility, Nearest filter), folder layout, startup scene.
- **Validation Framework & Full HD (I00-P04, Reviewed)**: Full HD logical resolution (D021), headless GDScript test runner (`tests/test_runner.gd`), Python asset validator (`tools/assets/validate_assets.py`), unified validation script (`tools/validation/validate.ps1`), permanent executable policy (D022).
- **Playtest Executable & CI (I00-P05, Reviewed)**: Standalone Windows executable export, export preset (`export_presets.cfg`), provenance manifest (`build-info.json`), CI workflow (`.github/workflows/validate.yml`).
- **Build Reproducibility & CI Fix (I00-P05-F01, Reviewed)**: Root-anchored `/build/` in `.gitignore`, `requirements.txt` for pip caching, timeout and error handling enhancements.
- **Final Foundation Validation & Hardening (I00-VAL01, Reviewed & Approved)**: Mandatory validation gate (`-RequireAll`), staged manifest validation, safe rollback, non-destructive lock check, dynamic metadata discovery, Git tracking checks in hygiene. Remote CI run [#49020661232](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49020661232) verified. Product Owner visual playtest approved. Historical foundation milestone tagged as `v0.0.1-pre` (`a1cf711827fafe4048a141f5766d773659ac25a4`).

### Completed First Playable Prototype (Iteration I01 — Approved & Closed)
- **Specifications & Formal Setup (I01-P01, Reviewed & Accepted)**:
  - Formally closed Iteration `I00` with authoritative Product Owner sign-off.
  - Registered approved game design decisions `D023` through `D032` in `docs/decisions.md`.
  - Authored iteration scope, functional specification, technical specification, backlog, and acceptance criteria.
  - Recorded deferred technical review observations from `I00` for resolution in `I01-VAL01`.

- **Minimal Gameplay Engine (I01-P02, Reviewed & CI Verified)**:
  - Two-player headless match logic supporting configured initialization, territorial placement, start-of-turn gold, victory, and restart.
  - Symmetrical starting positions at `(0, 5)` and `(11, 5)`.
  - Code review passed. Remote CI run [#49025821117](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49025821117) completed successfully.

- **Initial Graphical Assets (I01-P03, Reviewed & CI Verified — Art Accepted by PO)**:
  - Integrated AI-generated medieval pixel-art tiles: `assets/tiles/ground.png` and `assets/tiles/house.png`.
  - Both assets normalized to exact 128 × 128 PNG RGBA mode and verified with `validate_assets.py --profile tile`.
  - Preserved raw source images in `assets/raw/` (`ground.png`, `house.png`).
  - Generated representative board preview compositions (`build/previews/board_preview_12x12_100.png`, `board_preview_12x12_50.png`, `board_preview_detail_4x4.png`) via `tools/assets/create_board_preview.py`.
  - Created standalone Godot asset review scene (`src/scenes/review/asset_review.tscn`).
  - Added unit test in `tests/test_production.gd` confirming texture loading and 128 × 128 dimensions in Godot engine.
  - Technical repository review and remote CI [#49029219140](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49029219140) passed. Product Owner accepted initial art direction and illustrations during I01 playtesting.

- **Interactive Board and Camera (I01-P04, Reviewed & CI Verified — Visuals Accepted by PO)**:
  - Reusable clipped board viewport with bounded camera, numbered ownership outlines, authoritative placement highlights and preview, and deferred match refresh.
  - The standalone review scene exercises turns, restart and placement. Remote CI [#49030734437](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49030734437) passed. Product Owner accepted board readability, interaction, and camera navigation during I01 playtesting.

- **Complete Gameplay Interface and Windows Build (I01-P05, Reviewed & CI Verified — Playtested by PO)**:
  - The production entry point opens a playable hot-seat match with a French HUD, construction panel and restartable victory modal.
  - Remote CI [#49083118784](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49083118784) completed successfully.
  - Product Owner successfully playtested the standalone candidate and accepted initial art direction, illustrations, board readability, construction interactions, turn management, resource production, victory/restart, and the full gameplay loop. Two functional issues were identified: windowed mode causing taskbar interference with bottom-edge scrolling, and lack of an explicit quit button.

- **Final Playtest Corrections and Iteration Validation (I01-VAL01, Reviewed & CI Verified — Approved by PO)**:
  - Configured default fullscreen startup (`display/window/size/mode=3`), eliminating Windows taskbar obstruction and restoring bottom-edge camera scrolling access.
  - Added French `Quitter le jeu` button in ConstructionPanel secondary action area and VictoryModal overlay, cleanly terminating the application via `get_tree().quit()` with testable `quit_handler` injection.
  - Enriched Gameplay First development principles in `WORKFLOW.md` and `docs/decisions.md` (D015).
  - Added focused unit tests in `tests/test_project_settings.gd` and `tests/test_match_screen.gd` (40 GDScript tests, 1,088 assertions).
  - Rebuilt canonical Windows standalone executable `build/windows/Triumvirat.exe`.
  - Remote CI run [#49086279378](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49086279378) verified.
  - Product Owner playtest formally accepted: vertical scrolling works cleanly, horizontal scrolling correctly clamped to viewport, and quit actions confirmed.

- **Iteration Closure & Repository Versioning (I01-REL01, Reviewed & Approved)**:
  - Formally closed Iteration `I01` as the first playable prototype baseline (`v0.1.0`).
  - Established lightweight Git versioning conventions: Semantic Versioning (`vMAJOR.MINOR.PATCH`), annotated tags for approved milestones, and `develop`/`master` branch management.
  - Synchronized `develop` and `master` at commit `f4ac71d2857919fe5542fe33f1457bbf14df8564`.
  - Created annotated tags: historical foundation tag `v0.0.1-pre` (`a1cf711827fafe4048a141f5766d773659ac25a4`) and playable prototype tag `v0.1.0` (`f4ac71d2857919fe5542fe33f1457bbf14df8564`).
  - Remote release CI run [#49089579268](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49089579268) verified.
  - Enhanced `README.md` with dynamic badges, gameplay guide, vision decoupling, and build/run instructions.
  - Consolidated D022 operational rebuild convention in canonical documentation.
  - Rebuilt clean standalone Windows executable (`build/windows/Triumvirat.exe`, `working_tree_dirty = false`).
  - Prepared draft GitHub Release notes for `v0.1.0 — First Playable Prototype` (Pre-release).

### Completed Four-Edge Tile Connectivity (Iteration I02 — Approved & Closed)
- **Tile Connectivity Specifications & Target Design Consolidation (I02-P01, Reviewed & Approved)**:
  - Registered approved target game design decisions `D033` through `D053` in `docs/decisions.md`.
  - Defined I02 scope: two physical edge types (`Grass`, `Road`), four immutable cardinal edges per tile, strict edge matching against all occupied neighbors (friendly and opponent), four selectable tile definitions, three production road assets, multiple building selection in construction panel, incompatible contacting edge red feedback, automated regression tests, and updated Windows executable.
  - Authored iteration scope (`docs/iterations/I02/scope.md`), functional specification (`docs/iterations/I02/functional-specification.md`), technical specification (`docs/iterations/I02/technical-specification.md`), task backlog (`docs/iterations/I02/backlog.md`), and acceptance criteria (`docs/iterations/I02/acceptance.md`).
  - Formulated shared road-edge artwork contract for cross-tile visual continuity (32px road width centered at pixel 64, spanning pixels 48..79 at contacting edges).
  - Updated `ROADMAP.md` indicative sequence; remote CI run [#49110866541](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49110866541) verified.

- **Core Tile Connectivity & 4-Tile Catalog (I02-P02, Reviewed & Approved)**:
  - Implemented typed cardinal edge model (`grass`, `road`, `NORTH=0, EAST=1, SOUTH=2, WEST=3`, direction offsets, and opposite mapping) in `TileDefinition`.
  - Authored declarative `.tres` resources for all 4 catalog tiles under `src/data/tiles/` (`house.tres`, `straight_road.tres`, `road_curve.tres`, `road_end.tres`).
  - Expanded `TileCatalog` to load, validate, and expose the 4 definitions with deterministic ordering, duplicate/invalid rejection, and instance isolation.
  - Implemented structured `PlacementDiagnostics` capturing overall validity, bounds, occupancy, allowance, friendly neighbor, match preconditions, and all mismatched directions.
  - Updated `PlacementValidator` with multi-neighbor edge matching across all occupied orthogonal neighbors (friendly and opponent).
  - Updated `MatchController` with `get_placement_diagnostics`, single authoritative validation path, and presentation snapshot protection (`get_all_tile_definitions`).
  - Added comprehensive automated domain tests (49 GDScript tests, 1,269 assertions); preserved `v0.1.0` standalone executable per D022.
  - Remote CI run [#49112539053](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49112539053) verified.

- **Production Road Assets (I02-P03, Reviewed & Approved)**:
  - Integrated the three Product Owner road images as opaque 128 × 128 RGBA tiles adhering to the shared 32-pixel footprint.
  - Inspected native and half-scale compositions, enlarged joins, and the Godot review scene.
  - Unified validation passed all seven steps (50 GDScript tests, 1,299 assertions, 12 Python tests).
  - Remote CI run [#49114558256](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49114558256) verified.

- **Playable Tile Connectivity & Edge Incompatibility Feedback (I02-P04, Reviewed & Approved)**:
  - The production catalog exposes all four definitions with thumbnail portraits and real-time active construction switching.
  - The hovered cell draws distinct 4-pixel red indicator segments on all incompatible contacting edges from authoritative diagnostics, while global valid-cell green highlights are preserved.
  - Removed legacy adjacency-only placement fallback.
  - Unified validation passed all seven steps (55 GDScript tests, 1,499 assertions, 12 Python tests).
  - Remote CI run [#49115703033](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49115703033) verified.
  - Product Owner playtest approval confirmed on December 13, 2026: *"J'ai également vérifié en lançant l'exécutable que le fonctionnement est validé."*

- **Iteration Closure & Repository Versioning (I02-REL01, Implemented — Release Prepared)**:
  - Formally closed Iteration `I02` as the second playable milestone (`v0.2.0`).
  - Recorded Product Owner hands-on playtest approval of the standalone Windows executable.
  - Prepared annotated tag `v0.2.0` and clean release build.
  - Prepared draft GitHub Release notes for `v0.2.0 — Four-Edge Tile Connectivity` (Pre-release).

### Upcoming Iteration (Iteration I03 — Standard Tile Acquisition & Personal Reserve)
- **Target**: `v0.3.0`
- **Focus**: Turn-by-turn acquisition from 3 random tile offers, personal tile reserve (capacity 6), voluntary discard replacement, and conditional anti-blocking guarantee ([D037](docs/decisions.md#d037-tile-acquisition-and-merchants), [D039](docs/decisions.md#d039-conditional-anti-blocking-guarantee), [D044](docs/decisions.md#d044-extensible-reserve-capacity), [D045](docs/decisions.md#d045-full-reserve-replacement)).
- **Status**: *Planned* (Pending functional design decisions and prompt authoring; do not implement yet).

### Iteration I02 Final Backlog Summary
| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I02-P01` | Tile connectivity specifications and target design consolidation | **Reviewed & Approved** |
| `I02-P02` | Core edge compatibility model and 4-tile catalog | **Reviewed & Approved** |
| `I02-P03` | Three production road pixel-art assets | **Reviewed & Approved** |
| `I02-P04` | Playable interface integration & incompatible edge feedback | **Reviewed & Approved** |
| `I02-VAL01` | End-to-end regression validation and playtest delivery | **Reviewed & Approved** |
| `I02-REL01` | Milestone closure and repository versioning (`v0.2.0`) | **Implemented (Release Prepared)** |

---

## 3. Essential References

- [WORKFLOW.md](WORKFLOW.md) — Collaboration rules, lifecycle, and definition of done.
- [AGENTS.md](AGENTS.md) — Mandatory development and validation constraints for AI agents.
- [docs/decisions.md](docs/decisions.md) — Canonical architectural and design decisions (D001–D053).
- [docs/art/art-direction.md](docs/art/art-direction.md) — Artistic identity, pixel art standards, and rendering baseline.
- [docs/art/asset-pipeline.md](docs/art/asset-pipeline.md) — Asset production workflow, technical validation, and budgets.
- [docs/iterations/I02/scope.md](docs/iterations/I02/scope.md) — Scope and goals for iteration I02.
- [docs/iterations/I02/functional-specification.md](docs/iterations/I02/functional-specification.md) — Authoritative gameplay rules and match lifecycle for I02.
- [docs/iterations/I02/technical-specification.md](docs/iterations/I02/technical-specification.md) — Component architecture, edge model, and artwork contract.
- [docs/iterations/I02/acceptance.md](docs/iterations/I02/acceptance.md) — Acceptance criteria and verification scenarios for I02.
- [docs/technical/validation.md](docs/technical/validation.md) — Unified validation command and test framework guide.
- [docs/technical/build-and-export.md](docs/technical/build-and-export.md) — Windows build pipeline & export guide.
