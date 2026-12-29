# Current Operational Status

This document provides a concise operational status of the **Triumvirat** project for human contributors and AI development agents.

---

## 1. Project Snapshot

- **Current Iteration**: `I08 — Territorial Confrontation`
- **Project State**: Active development of I08 (`I08-P01`, `I08-P02`, `I08-P02-F01`, `I08-P02-F02`, `I08-P02-F03`, `I08-P02-F04`, `I08-P02-F05`, and `I08-P03` completed and validated). Target release: `v0.8.0`.
- **Current Version**: `0.7.0` (Development baseline for `v0.8.0`; archived stable references in `build/windows/v0.3.0-stable/`, `build/windows/v0.4.0-stable/`, `build/windows/v0.5.0-stable/`, `build/windows/v0.6.0-stable/`, and `build/windows/v0.7.0-stable/`)
- **Playable Build**: **Available** at `build/windows/Triumvirat.exe` (I08-P03 build with verified `build-info.json` and passing standalone smoke test).
- **Last Implemented Task**: `[I08-P03] Playable Religious Confrontation`
- **Current Review Status**: Implemented playable religious confrontation as the second offensive strategy in Triumvirat. Configured Church offensive ability (Power 2, Range 2, Cost 8 Faith, Cooldown 3 owner turns, initial turn availability lock). Connected persistent religious defensive state (`religious_loyalty`) to segmented Fervor gauges across all tile cards. Extended `ConfrontationService` and `MatchController` with religious weakening (subtracting power from Fervor) and religious conversion (ownership transfer at 0 Fervor, Fervor restored to maximum, physical damage and periodic production progress preserved, converted offensive abilities and merchants locked until next owner turn, territory and provinces recalculated immediately, territorial victory evaluated). Integrated violet religious targeting mode, deterministic conversion preview, and board feedback. All 262 tests passing (16,075 assertions).
- **Next Planned Task**: `I08-ART01 — Watchtower Pixel-Art Tile Asset` or `I08-P04 — Territorial Defenses` (requires Product Owner approval).
- **Trading Post Connectivity**: Verified in the eleven-definition production catalog. The regression earns the construction cost, draws and places the Trading Post, then draws and places a 90° Straight Road to its south. Owner resolution adds a +3 ordinary record after an earlier disconnected resolution with zero from the post.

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

- **Iteration Closure & Repository Versioning (I02-REL01, Reviewed & Approved)**:
  - Formally completed `I02-VAL01` and closed Iteration `I02` as the second playable milestone (`v0.2.0`).
  - Recorded Product Owner hands-on playtest approval of the standalone Windows executable: *"J'ai également vérifié en lançant l'exécutable que le fonctionnement est validé."*
  - Synchronized `develop` and `master` at commit `b4bdac267032d04f4e6c2c0acd0b5252b38e2d58`.
  - Created and pushed annotated tag `v0.2.0`.
  - Rebuilt and verified clean canonical standalone Windows executable (`build/windows/Triumvirat.exe`, `working_tree_dirty = false`).
  - Remote release CI run [#49117056163](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49117056163) verified.
  - Published release notes for `v0.2.0 — Four-Edge Tile Connectivity` in `docs/releases/v0.2.0.md`.

### Active Iteration (Iteration I03 — Standard Tile Acquisition & Personal Reserve)
- **Standard Tile Acquisition & Personal Reserve Specifications (I03-P01, Reviewed & Approved)**:
  - Registered approved target game design decisions `D054` through `D067` in `docs/decisions.md`.
  - Defined I03 scope: turn-by-turn acquisition from 3 distinct tile proposals, uniform sampling, conditional anti-blocking guarantee, personal reserve (capacity 6, 2 × 3 slots), dedicated replacement modal, direct placement activation from reserve, real-time compatibility indicator, complete card information, modal input isolation, and native Godot internationalization foundation (`fr`/`en`).
  - Authored iteration scope (`docs/iterations/I03/scope.md`), functional specification (`docs/iterations/I03/functional-specification.md`), technical specification (`docs/iterations/I03/technical-specification.md`), task backlog (`docs/iterations/I03/backlog.md`), and acceptance criteria (`docs/iterations/I03/acceptance.md`).
  - Remote CI run [#49122435223](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49122435223) verified. Product Owner approval confirmed.

- **Acquisition & Reserve Domain Engine (I03-P02, Implemented)**:
  - Extended `MatchController` with turn phase tracking (`TurnPhase.ACQUISITION`, `TurnPhase.ACTIONS`).
  - Extended `PlayerState` with slot-based personal reserve (capacity 6, detached snapshots, compaction semantics, and the original definition-based stale selection check, strengthened in I03-P03).
  - Implemented uniform random sampling without replacement for 3 distinct proposals with injectable `RandomNumberGenerator`.
  - Implemented conditional anti-blocking guarantee (D039): guarantees at least one affordable, legally placeable definition when the active player has no placeable tiles in reserve, with randomized final proposal ordering.
  - Implemented acquisition commands: `resolve_acquisition_pick`, `resolve_acquisition_replace`, and `resolve_acquisition_skip`.
  - Implemented reserve placement commands: `can_place_from_reserve`, `get_placement_diagnostics_from_reserve`, and `try_place_from_reserve` with atomic board placement, reserve removal, and allowance decrement.
  - Created `tests/test_acquisition_and_reserve.gd` covering initial lifecycle, proposal generation, anti-blocking, reserve capacity, replacement, placement, compaction safety, and catalog boundary conditions.
  - Adapted existing presentation test suites to the new domain contract. All 65 tests (1,713 assertions) pass.
  - Preserved canonical Windows executable at v0.2.0 pending I03-P04 UI integration.

- **Acquisition, Replacement and Localization (I03-P03, Reviewed & Approved)**:
  The production match opens acquisition automatically. The reusable tile presentation shows the existing artwork and four localized tile descriptions. Full reserves use an explicit discard-and-confirm flow with cancellation back to the same proposals. Placement commands require the turn token and captured reserve revision, including through the transitional catalog adapter. Authorized diagnostics and the hypothetical topology query serve placement and drafting respectively. The French and English modals were inspected from Full HD GPU captures. Unified validation passed all seven steps, with 73 GDScript tests (2,140 assertions) and 12 Python asset tests. Remote CI run [#49129350052](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49129350052) verified. Product Owner approval confirmed.

- **Reserve Interface & Playable Integration (I03-P04, Reviewed & Approved)**:
  Completed personal reserve integration into `MatchScreen`. Replaced the legacy open catalog and redundant Build toggle button in `ConstructionPanel` with a 2 × 3 personal reserve grid and localized occupancy counter (`Réserve (X/6)`). Clicking an occupied slot immediately activates placement mode (if allowance > 0) with board highlights and preview diagnostics, while selecting another slot immediately switches the candidate (D067). When allowance is exhausted, slots remain selectable for tile inspection in `TileInformation` without board highlights (D066). Right-click and `Escape` cancel placement mode and clear selection. BoardView was migrated to authoritative exact-slot placement (`select_reserve_slot`, `try_place_from_reserve`) with stale selection rejection and compaction safety. Full translations for reserve states, phase labels, actions, and placement feedback provided in French and English. Full HD (1920 × 1080) visual review captures generated across 6 representative states in French and English. All 75 GDScript tests (2,080 assertions) and 12 Python asset tests pass. 53 of 55 acceptance criteria verified. Standalone Windows candidate executable built at `build/windows/Triumvirat.exe`. Remote CI run [#49133177440](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49133177440) verified. Product Owner hands-on playtest completed and approved.

- **Final Tile Information Refinement & v0.3.0 Release (I03-REL01, Reviewed & Approved)**:
  Implemented optional functional tile descriptions ([D068](docs/decisions.md#d068-optional-functional-tile-descriptions)) in `TileDefinition` (`has_description()`) and `TileInformation`, eliminating visually obvious and redundant topology descriptions from all 4 production tile definitions. Re-rendered compact cards in acquisition modals and sidebar. Registered future 5-tier tile rarity requirement ([D069](docs/decisions.md#d069-tile-rarity)) in decisions and `ROADMAP.md` (I09+). Restored comprehensive behavioral regression coverage in `tests/test_match_screen.gd` (genuine user-driven end-to-end match loop without direct reserve injection, road network construction through UI, double-click protection on end-turn, and optional description fixtures). All 78 GDScript tests (2,125 assertions) and 12 Python asset tests pass. All 55 of 55 acceptance criteria verified (55/55 complete). Standalone Windows release build verified (`build/windows/Triumvirat.exe`, `working_tree_dirty = false`). Remote CI release run [#49136650100](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49136650100) completed successfully. Annotated tag `v0.3.0` published. Iteration I03 formally approved and closed.

  *Deferred regression observation*: `test_genuine_end_to_end_user_driven_match()` in `tests/test_match_screen.gd` verifies accumulation and replacement through UI interactions, but terminates after replacement rather than continuing through victory, restart and quit. Completion of the full user-driven end-to-end match loop is scheduled for I04 implementation, adapted to the new target turn lifecycle.

### Completed Economic Engine & Turn Lifecycle (Iteration I04 — Approved & Closed)
- **Economy, Turn Lifecycle & Roadmap Specifications (I04-P01, Reviewed & Approved)**:
  Consolidated Product Owner decisions D070 through D101 in `docs/decisions.md`. Reconciled historical decisions (D028, D029, D037, D039, D046, D047, D052, D057, D069). Authored complete iteration documentation suite (`scope.md`, `functional-specification.md`, `technical-specification.md`, `acceptance.md` with 45 criteria, and `backlog.md`). Extended `ROADMAP.md` through Final v1.0.0 and post-release. Remote CI run [#49154016442](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49154016442) completed successfully. Product Owner approved.

- **Economy and Turn Lifecycle Domain (I04-P02, Reviewed & Approved, CI 49379230441)**:
  Implemented foundational domain architecture for Iteration I04. Replaced binary acquisition/actions with canonical 3-phase turn lifecycle (`TurnPhase.DRAW`, `TurnPhase.ACTIONS`, `TurnPhase.RESOLUTION`). Shifted production to end-of-turn resolution with immediate eligibility for tiles constructed in the current turn ([D046](docs/decisions.md#d046-target-turn-lifecycle), [D047](docs/decisions.md#d047-immediate-production-eligibility), [D093](docs/decisions.md#d093-chronological-resolution-by-category)). Replaced anti-blocking override with pure uniform random sampling without replacement ([D099](docs/decisions.md#d099-remove-anti-blocking-guarantee)). Made drawing completely free ([D070](docs/decisions.md#d070-free-drawing-and-paid-placement), [D076](docs/decisions.md#d076-drawing-independent-of-affordability)). Implemented atomic paid construction in `try_place_from_reserve` ([D077](docs/decisions.md#d077-configurable-base-construction-cost)) and extended `PlacementDiagnostics` with `has_sufficient_gold`. Separated hypothetical geometric compatibility from solvency ([D065](docs/decisions.md#d065-draw-card-compatibility-indicator), [D087](docs/decisions.md#d087-unaffordable-reserve-tile-consultation)). Configured default starting gold to 0 and victory threshold to 100 ([D075](docs/decisions.md#d075-starting-gold), [D084](docs/decisions.md#d084-configurable-victory-threshold)). Added authoritative two-step resolution contract (`begin_turn_resolution`, `complete_turn_resolution`) with bounded integer overflow protection. Adapted all test suites (80 GDScript tests, 2,064 assertions, 12 Python asset tests, all passing). Canonical v0.3.0 executable strictly preserved. Remote CI run [#49379230441](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49379230441) completed successfully.

- **Conditional and Periodic Production Domain (I04-P03, Reviewed & Approved, CI 49385599719)**:
  Implemented data-driven economic production domain for I04. Extended `TileDefinition` with conditional road connection metadata (`requires_road_connection`, `road_connection_edge`, `road_connection_ownership` with `OwnershipMode.ANY/OWN/OPPONENT`) and periodic interest metadata (`is_periodic`, `periodic_cycle_turns`, `periodic_interest_rate_percent`). Validated non-negative costs and stats at the definition level. Created and registered `trading_post.tres` (cost 4, +3 gold conditional on South road to ANY owner) and `bank.tres` (cost 8, 5% compounding interest every 3 owner turns), using temporary references to `house.png` placeholder texture for P04 asset replacement. Added localized names and functional descriptions in `translations.csv` (`fr` and `en`). Extended `TileInstance` with monotonic `placement_sequence` and individual `periodic_cycle_progress`. Extended `ProductionService` with unified pure calculation engine returning detailed `ProductionResult` (ordered `gain_records`, `updated_cycle_progress`, `credited_gold`, `resulting_gold`, `is_victory`). Implemented integer half-up compounding interest (`(running_treasury * rate + 50) / 100`) resolved chronologically oldest-to-newest after ordinary production ([D079](docs/decisions.md#d079-individual-periodic-production-cycles), [D080](docs/decisions.md#d080-interest-calculation-base), [D081](docs/decisions.md#d081-multiplicative-interest-and-placement-order), [D082](docs/decisions.md#d082-integer-resources-and-rounding), [D093](docs/decisions.md#d093-chronological-resolution-by-category)). Hardened resolution and forecasting APIs (`forecast_turn_production`, `begin_turn_resolution`, `get_resolution_result`) with deep detached copies protecting domain state from caller mutation. Implemented read-only condition query `is_tile_condition_met`. All 82 GDScript tests (2,220 assertions) and 12 Python asset tests pass. 26/45 acceptance criteria verified. Canonical v0.3.0 executable strictly preserved.

- **Economic Tile Assets (I04-P04, Reviewed & Approved)**:
  Prepared the Product Owner's Bank and Trading Post illustrations as opaque 128 × 128 RGBA textures and assigned them to the production definitions. Tests verify the canonical grass and road contacts, and SHA-256 checks protect the five previously approved production PNGs. Reviewed the board in Godot at native tile size and inspected the separately labeled technical road join. All seven mandatory validation steps passed. The stable v0.3.0 executable and manifest were preserved byte-for-byte. Product Owner approved all ten visual and gameplay playtest points.

- **Selective Pre-Placement Rotation (I04-P04B, Reviewed & Approved, CI 49399019146)**:
  Implemented [D102–D107](docs/decisions.md#d102-selective-pre-placement-rotation), seven dedicated orientation textures and FR/EN controls. Placement, visual feedback and production use effective edges. Draw compatibility checks every allowed orientation. Public tile queries return detached copies and the camera uses match generation to detect restart (P03-F01). All seven validation steps passed (88 GDScript tests, 2,516 assertions, 15 Python tests). Remote CI run [#49399019146](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49399019146) verified. Product Owner signed off on road variants, rotation controls, and AC-ROT-10.

- **Economy Interface and Board Inspection (I04-P05, Reviewed & Approved)**:
  Implemented data-driven economy interface, income forecast, and board inspection. Registered [D108](docs/decisions.md#d108-explicit-placement-restriction-feedback) for explicit, prioritized placement restriction feedback (insufficient gold with exact missing amount, quota exhausted, or orientation incompatible). Fixed Product Owner regression where unaffordable Trading Post (2 gold vs 4 cost) incorrectly stated acquisition was free and showed placement instructions. Extended `TileInformation` with construction costs (red if unaffordable), data-driven production, and inspection fields. Updated draw modal terminology (FR: Pioche / Choisir / Passer la pioche; EN: Draw / Choose / Skip Draw). Added HUD income forecast (`X / 100 or (+Y)`) with green extension on victory progress bar. Implemented board tile inspection for friendly and opposing tiles below reserve. Implemented true visual desaturation for disconnected Trading Posts and dynamic saturation recovery upon road connection. Rendered Bank periodic cycle pips (0/3 to 2/3). Hardened interest arithmetic (P03-F02) and typed ProductionService API (P03-T01). Generated Full HD review previews under `build/previews/i04-p05/`. All 96 GDScript tests (2,674 assertions) and 15 Python tests pass. Delivered Windows development candidate v0.4.0 at `build/windows/Triumvirat.exe`.

- **Resource Feedback and Complete Playable Integration (I04-P06, Reviewed & Approved, CI 49647776038)**:
  Fixed P05-F01 in French and English using the selected definition's orientation metadata. Paid construction and ordered production records drive board-anchored gold feedback and a presentation-only treasury counter. Camera navigation and board inspection stay available during resolution. The outgoing player stays active until the presentation finishes, then victory or the next draw opens. Local strict validation passed (100 GDScript tests, 3,081 assertions, 15 Python tests). A two-player match played through the standalone Windows UI ended at 101 gold in round 16, followed by restart at 0 gold and clean exit. Full HD evidence is under `build/previews/i04-p06/`. See the [I04 acceptance checklist](docs/iterations/I04/acceptance.md) for the 55/55 verified criteria. Remote P06 CI run [#49647776038](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49647776038) passed. Product Owner approved all ten playtest points.

- **Iteration Closure & v0.4.0 Release Versioning (I04-REL01, Completed & Approved, CI 49650086018)**:
  Completed milestone closure for Iteration I04. Remote CI run [#49650086018](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49650086018) passed on release commit `b2648e95c965988e328e91ccade0d2a012a843bd`. Master and develop synchronized via fast-forward merge. Annotated tag `v0.4.0` created and pushed. Standalone Windows release executable at `build/windows/Triumvirat.exe` verified with SHA-256 `38C1C3B4CCADD5774AD9293EDE0543EE704191623622890D49EAD04B7AA79ED6` and clean provenance manifest (`working_tree_dirty = false`). Stable `v0.3.0` archive preserved.

### Active Implementation (Iteration I05 — In Progress)

- **Tile Abilities & Merchant Gameplay Specifications (I05-P01, Reviewed & Approved, CI 49900477673)**:
  Consolidated approved Product Owner decisions `D109` through `D128` (addressing Q01–Q20) in `docs/decisions.md`. Reconciled historical decisions (`D037`, `D040`, `D041`, `D048`, `D049`, `D070`, `D099`, `D100`, `D102`). Authored complete I05 documentation suite (`scope.md`, `functional-specification.md`, `technical-specification.md`, `acceptance.md` with 36 criteria, and `backlog.md`). Preserved `v0.4.0` as the released baseline. Verified remote CI run [#49900477673](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49900477673).

- **Ability and Merchant Domain & Re-entrancy Protection (I05-P02 / I05-P02-F01, Reviewed & Approved, CI 50148077391)**:
  Implemented concrete merchant ability domain: `TileDefinition` merchant metadata (`purchase_price`, `is_merchant`, `merchant_catalog_ids`, `road_connection_edges`), `TileInstance` ability state (`purchase_allowance`, `merchant_offers`), generalized multi-edge road activation in `ProductionService`, deterministic offer generation and atomic purchase transactions (`try_purchase_from_merchant`) adding purchased tiles to the reserve or replacing an existing reserve slot in `MatchController`, and passive Merchants Guild production (+2 ordinary gold when road-connected). Protected synchronous notification sequence (`merchant_purchase_completed` and `state_changed`) under the authoritative `_notifying` mutation guard against re-entrant calls (I05-P02-F01). Verified remote CI run [#50148077391](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/50148077391) at commit `7b843cfc82dc193984623c8d3f75c44371ce82a6`.

- **Merchant Tile Assets Integration (I05-P03, Reviewed & Approved, CI 50479457198)**:
  Normalized, aligned, and feathered the three Product Owner-selected AI-generated merchant illustrations (`general_market.png`, `materials_merchant.png`, `merchants_guild.png`) into production tile assets under `assets/tiles/` using `tools/assets/prepare_i05_merchant_tiles.py`. Preserved canonical grass borders and centered 32px road contacts with exact seam continuity. Replaced placeholder textures in `src/data/tiles/*.tres` resources and integrated assets into `src/scenes/review/asset_review.gd`. Extended Python asset validator (`tests/test_validate_assets.py`) and GDScript production test suite (`tests/test_production.gd`) with format, opacity, cardinal edge, and road connection assertions. Verified AC-CAT-03 (19/36 acceptance criteria verified). Generated review previews and technical road seam evidence under `build/previews/i05-p03/`. Preserved `v0.4.0` release executable and provenance manifest byte-for-byte. Verified remote CI run [#50479457198](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/50479457198) at commit `a2e94421d7ee53b22ad471c45ad85e4001b4369c` (note: commit was inadvertently titled `[I05-P04]` in git log, but contained exclusively I05-P03 assets and tests).

- **Merchant UI, Commercial Modal & Inspection (I05-P04 / I05-P04-F01, Reviewed & Approved)**:
  Implemented complete commercial interface: extended `TileInformation` and `ConstructionPanel` with merchant ability inspection, dynamic connection/allowance status, and « Consulter les offres » / « View offers » action button (gated by ownership and ACTIONS phase); implemented permanent 3-state compact ability indicator (Green = ready, Gray = used, Amber = disconnected) in `BoardView`; integrated desaturation shader for disconnected merchants and restored saturation upon connection; created `MerchantModal` (`merchant_modal.tscn` / `.gd`) displaying merchant identity, treasury, proposal cards with distinct purchase price and construction cost, affordability gating with missing gold feedback, and atomic full-reserve replacement view; wired transaction flow to `MatchController.try_purchase_from_merchant` with strict modal input isolation, double-click protection, and stale command rejection; integrated Merchants Guild +2 ordinary gold forecast into HUD; added comprehensive bilingual French/English translations in `translations.csv`. Corrected transaction token propagation by transmitting captured tokens directly from `MerchantModal` into `try_purchase_from_merchant` (I05-P04-F01).
  **Product Owner Hands-On Playtest Sign-Off**: The Product Owner explicitly approved I05-P04 and I05-P04-F01 after validating all 10 hands-on playtest points: (1) visual coherence of merchant assets, (2) disconnected desaturation and amber indicator, (3) road connection color restoration and green indicator, (4) modal readability and offer stability, (5) distinct purchase and construction costs with missing-gold feedback, (6) successful purchase with treasury deduction and gray indicator, (7) full-reserve replacement and cancellation, (8) purchase after placement allowance exhaustion, (9) opponent inspection and owner-turn allowance renewal, and (10) Guild production and dynamic HUD forecast.

- **Iteration Closure & v0.5.0 Release Versioning (I05-REL01, Completed)**:
  Unified automated validation passed cleanly (137 GDScript tests, 3,711 assertions, 19 Python tests). Standalone candidate v0.5.0 validated in hands-on playtest by Product Owner. Fast-forward merged `develop` into `master`, created annotated tag `v0.5.0`, generated official release notes (`docs/releases/v0.5.0.md`), and archived stable v0.5.0 binary and manifest under `build/windows/v0.5.0-stable/`.

### Completed Tri-Pillar Victory Paths (Iteration I06 — Approved & Closed)
- **Tri-Pillar Specifications & Architecture (I06-P01, Reviewed & Approved)**:
  Consolidated approved decisions D129–D142 into `docs/decisions.md`. Established iteration scope, functional and technical specifications, backlog, and measurable acceptance criteria. Reconciled I05 documentation and archived v0.5.0 executable baseline.
- **Multi-Resource Domain Engine (I06-P02, Implemented)**:
  Implemented core multi-resource domain architecture: introduced `ResourceType` typed enum (`GOLD`, `MILITARY`, `FAITH`); extended `PlayerState` and `MatchConfig` with independent non-negative balances and configurable thresholds; extended `TileDefinition` with multi-resource construction costs and ordinary production fields along with transitional forwarding accessors; expanded production catalog to 11 definitions with `barracks` and `church`; integrated both into standard draft and General Market catalogs; implemented atomic multi-resource construction and affordability diagnostics; extended `ProductionService` for multi-resource yields with deterministic within-tile ordering (Gold -> Military -> Faith) and gold-only bank interest; evaluated all seven victory path combinations at end of turn; verified 16/25 acceptance criteria with comprehensive test suite (`tests/test_multi_resource_engine.gd`, 148 GDScript tests, 4,011 assertions, 19 Python tests passing 100%).

- **Production Artwork Integration (I06-P03, Implemented)**:
  The Barracks and Church now load dedicated 128 × 128 opaque RGBA textures through the existing catalog. Both textures match the canonical Grass pixels on all four borders. The three 32 × 32 transparent resource icons import with the existing nearest filtering and are available for P04. The Product Owner's source PNGs and all existing production textures were preserved byte-for-byte. See the [artwork pipeline](docs/art/asset-pipeline.md#i06-building-and-resource-artwork) and local previews in `build/previews/i06-p03/`. The permanent and archived v0.5.0 binaries retain the recorded SHA-256 under the temporary D022 exception while non-gold production feedback still displays as gold.

- **Resource Presentation and Feedback (I06-P04, Reviewed & Approved)**:
  Exposed Gold, Military, and Faith throughout the interface: integrated six-tracker HUD (`ResourceTracker`) displaying icons, balances, independent victory thresholds, and real-time forecasts; adapted `TileInformation` and `MerchantModal` to render multi-resource costs and yields (omitting zero entries, preserving gold-only merchant purchase pricing); implemented multi-resource affordability diagnostics in `ConstructionPanel` with exact missing resource feedback; resolved the I06-P02 transitional defect by routing production gain records strictly to their matching resource pop icon/color and displayed counter; implemented multi-resource construction spending animations; added comprehensive domain and presentation regression suites (`tests/test_multi_resource_engine.gd`, `tests/test_resource_presentation_and_feedback.gd`); generated 8 Full HD review captures under `build/previews/i06-p04/`; verified 22/25 acceptance criteria. Product Owner accepted I06-P04 with feedback to accelerate production animations.

- **Victory Presentation and Playable Integration (I06-P05, Reviewed & Approved)**:
  Delivered composable victory presentation (`VictoryModal`) supporting all seven non-empty combinations (Gold, Military, Faith, Gold+Military, Gold+Faith, Military+Faith, Gold+Military+Faith) with localized bilingual titles, resource icons, pillar identity colors, authoritative balances, and effective thresholds; preserved player ownership color independently; implemented entrance animation; replaced sequential production presentation with an adaptive overlapping cascade for ordinary pops and a Bank interest second wave (D143), maintaining bounded duration (0.6–1.0s for 1–5 records, 1.0–1.4s for 6–15 records, 1.4–1.8s for 16–30 records, max 1.8s for >30 records, max 2.5s total) and monotonic single-writer counter updates; introduced reusable `ResourceAmountsBar` in `TileInformation` and `MerchantModal` with icon identity and selective insufficient-resource red highlighting; corrected rotation multi-resource affordability validation in `MatchScreen`; fixed interrupted spending animation synchronization preventing stale balances; delivered complete end-to-end playable integration scenarios for Economic, Military, and Religious victories; created test suite `tests/test_victory_presentation_and_integration.gd`; generated 7 Full HD review captures under `build/previews/i06-p05/`. Product Owner approved all ten manual playtest criteria.

- **Final Validation and Initial Balancing (I06-VAL01, Reviewed & Approved)**:
  Product Owner approved all ten I06-P05 manual playtest criteria. Strengthened automated regression coverage: direct execution of MatchScreen's presentation scheduler across 5, 20, 50, and 100 records (confirming actual implemented durations and overlapping cascade behavior); verified automatic restart lifecycle without manual cleanup helper calls; executed genuine mixed-resource construction transaction through `BoardView` (synthetic mixed-cost definition with deductions, pops, allowance consumption, and reserve removal), rejected placement immutability, and interrupted spending animation synchronization; extended playable integration scenarios for Economic, Military, and Religious victories into complete multi-turn matches with opponent turn progression and multiple owner turns; added controller-level lifecycle coverage for all seven victory combinations with independent thresholds, equality, overshoot, terminal locks, and restart; conducted lightweight initial balancing review (economic primacy, military/religious symmetry, 27.3% draw availability, no degenerate dominant strategies, recommendation to preserve approved parameters for v0.6.0). All 25 acceptance criteria are verified. Unified automated gate passed cleanly (170 GDScript tests, 4,538 assertions, 24 Python tests).

- **Iteration Closure & v0.6.0 Release Versioning (I06-REL01, Completed)**:
  Finalized release documentation (`docs/releases/v0.6.0.md`), updated `STATUS.md`, `ROADMAP.md`, `CHANGELOG.md`, and `docs/iterations/I06/acceptance.md`. Reconciled initial balancing analysis (standard draw 3/11 = 27.3% uniform probability, reserve capacity 6, military/religious symmetry, gold structural primacy) and documented acknowledged test coverage boundaries. Verified all 25 acceptance criteria. Unified automated validation gate passed cleanly (170 GDScript tests, 4,538 assertions, 24 Python tests). Rebuilt and verified the standalone Windows candidate at `build/windows/Triumvirat.exe`, archived stable release binary under `build/windows/v0.6.0-stable/`, fast-forwarded `master` to the release commit, and created annotated release tag `v0.6.0`.

### Completed Provinces & Regional Rewards (Iteration I07 — Approved & Closed)
- **Specifications & Formal Setup (I07-P01, Reviewed & Approved)**:
  - Formally initiated Iteration `I07` targeting version `0.7.0`.
  - Consolidated Product Owner decisions `D144` through `D161` in `docs/decisions.md`, reconciling historical decisions `D038` and `D042`.
  - Designed, verified, and documented the 12 × 12 reference province map (144 cells, exactly 12 connected irregular provinces: 4 small of 5 cells, 5 medium of 11 cells, 3 large of 23 cells).
  - Product Owner explicitly approved specifications, reference map, reward configurations, and `V` shortcut.

- **Provincial Gameplay Engine (I07-P02, Reviewed & Approved)**:
  - Implemented declarative data models `ProvinceDefinition` and `ProvinceMap` with generic partition validation and reference map factory.
  - Implemented deterministic `representative_anchor` computation guaranteed to belong to its province.
  - Implemented `ProvinceState` and `ProvinceService` for pure derived evaluation of absolute-majority control (`floor(size / 2) + 1`) and full-occupancy activation (100% occupied cells).
  - Integrated provincial yields into `ProductionService` (Step 2, between ordinary buildings and bank interest), with provincial gold compounding into bank interest (D152).
  - Generated compatible gain records with `category: "province"` and anchor coordinates, fully compatible with the existing adaptive production presentation scheduler (D143).
  - Implemented pure `forecast_turn_production` integrating active provincial yields and resulting bank interest without side effects.
  - Integrated `province_activated` signal contract on `MatchController` detecting activation transitions on authoritative placements.
  - Registered bilingual French and English province names in `translations.csv`.
  - Created comprehensive test suite `tests/test_province_engine.gd` (20 tests, 216 assertions) covering partition validation, control, activation, production, bank compounding, forecasts, lifecycle, and multi-turn playable integration.
  - Unified automated validation gate passed 100% (190 GDScript tests, 4,754 assertions, 24 Python asset tests).
  - Rebuilt and smoke-tested canonical Windows playtest executable at `build/windows/Triumvirat.exe` under D022.

- **Provincial Engine Integrity & Regression Hardening (I07-P02-F01, Reviewed & Approved)**:
  - Committed authoritative province states before emitting `province_activated`, ensuring subscribers observe `CONTROLLED_PRODUCTIVE` state inside callbacks.
  - Protected activation notifications against reentrant match mutations (`try_place_from_reserve`, `begin_turn_resolution`, `complete_turn_resolution`, `restart_match`, `resolve_draw_skip`) using `_notifying = true`.
  - Emitted detached payload dictionaries (`act_record.duplicate(true)`), preventing subscriber mutation of internal activation history.
  - Hardened `ProvinceMap` index lifecycle: invalid partitions clear cached lookups and set concise, actionable diagnostic messages (`get_last_validation_error()`).
  - Added reference map pre-validation in `MatchController.initialize_match` and enforced strict priority for `enable_provinces = false`.
  - Added exhaustive 144-cell reference map fixture verification and verified anchor stability under cell order permutations.
  - Added discriminating bank compounding threshold test (23g + 5g houses = 28g -> +2g prov = 30g -> 2g interest vs 1g -> 32g total) and forecast equivalence.
  - Added genuine public-command multi-turn integration scenario (turns 1–9) without private reserve or direct board mutation.
  - Verified `MatchScreen` presentation scheduler compatibility with genuine provincial gain records (correct counters, <= 2.5s duration, clean restart).
  - Unified automated validation gate passed 100% (198 GDScript tests, 5,218 assertions, 24 Python asset tests).
  - Rebuilt and smoke-tested canonical Windows playtest executable at `build/windows/Triumvirat.exe` under D022.

- **Territorial Presentation (I07-P03, Reviewed & Approved)**:
  - Implemented continuous external territorial ownership boundaries wrapping orthogonally connected same-owner tiles in `BoardView`, removing all internal same-owner borders.
  - Removed permanent player-number squares (`1`, `2`) from occupied tiles, preserving authoritative owner inspection in the sidebar and all gameplay pips/indicators.
  - Implemented dual-sided inward-offset opposing borders (`BOUNDARY_INSET = 3.0` px from grid seam) ensuring both Blue (#2E68B2) and Red (#B22E2E) boundaries remain simultaneously visible and independent of rendering order.
  - Implemented discreet dashed provincial boundaries along shared edges between distinct provinces (8px dash, 8px gap, 2.0px width), with controller-aware boundary tinting.
  - Implemented subtle province controller background tinting across empty ground (alpha 0.14/0.20) and placed buildings (alpha 0.08/0.12), preserving pixel-art clarity and desaturation feedback.
  - Ensured coincidence between province and ownership boundaries remains distinct and readable.
  - Captured 7 Full HD review screenshots under `build/previews/i07-p03/` via `tools/validation/capture_i07_p03.gd`.
  - Created dedicated regression suite `tests/test_territorial_presentation.gd` (12 tests, 167 assertions; provincial test suite reconciled to 28 tests in `test_province_engine.gd`).
  - Unified automated validation gate passed 100% (210 GDScript tests, 5,385 assertions, 24 Python asset tests).
  - Rebuilt and smoke-tested canonical Windows playtest executable at `build/windows/Triumvirat.exe` under D022.

- **Strategic Province View (I07-P04, Reviewed)**:
  - Added bilingual Campaign and Province modes on the existing board, with synchronized selector and `V` shortcut, preserved framing, and automatic Campaign reset on new turns and restart.
  - Added territorial fills, exact province contours, mixed-resource rewards and production status, and proportional occupation bars at representative anchor cells. Wheel zoom can fit the board in Province View.
  - Added province inspection in the reserve sidebar with neutral or controller status, occupation breakdown, majority requirement, and production conditions. The inspection persists when returning to Campaign until replaced or cleared.
  - Added 10 strategic presentation regression tests. Unified validation passed all seven checks. Follow-up visual corrections assigned in `I07-P04-F01`.

- **Province View Readability and Visual Continuity (I07-P04-F01, Reviewed & Approved)**:
  - Addressed Product Owner playtest findings: replaced 2px Campaign province dashed lines with high-contrast dual-stroke boundaries (4.5px dark continuous backing + 2.5px light warm-neutral dashed line), ensuring sharp readability on grass, buildings, and tints.
  - Replaced 12 permanent floating cards with a single reusable contextual hover card and warm-neutral highlight over the hovered province cells and contour, keeping the strategic board completely uncluttered when unhovered.
  - Preserved geographic continuity across views by rendering underlying terrain (~25%) and building illustrations (~22%) as landmarks beneath visually dominant province controller fills.
  - Implemented smooth 220ms view blend transition tween preserving exact camera position, zoom, and framing, with clean handling of rapid repeated view toggles and modal cleanups.
  - Updated `tests/test_strategic_province_view.gd` (12 tests, 218 assertions; total suite 222 tests, 5,584 assertions).
  - Captured 3 Full HD review screenshots under `build/previews/i07-p04-f01/` via `tools/validation/capture_i07_p04_f01.gd`.
  - Rebuilt and smoke-tested canonical Windows playtest executable at `build/windows/Triumvirat.exe` under D022.

- **Province Information Card Polish (I07-P04-F02, Reviewed & Approved)**:
  - Addressed Product Owner feedback: replaced board-relative card placement with fixed screen-space information overlay attached to `BoardViewport`.
  - Positioned card horizontally centered within visible board viewport (excluding right sidebar) and 20px below HUD, independent of camera zoom/scroll. Transparent to mouse input (`mouse_filter = MOUSE_FILTER_IGNORE`), never blocking clicks or camera navigation.
  - Implemented refined medieval strategy information card design: 460px width, dark warm-brown panel (`#1e1a16`), muted bronze border (`#8a755d`, 1px), decorative bronze-gold top accent line (`#b89c74`, 3px), 18px padding, 14px subtle shadow.
  - Structured clear three-section information hierarchy:
    1. Province Identity: uppercase controller/neutral label, prominent 26px localized province name, subtle 1px divider.
    2. Resource Production: uppercase production heading, prominent signed amounts (28px) and resource icons (31px) displayed horizontally for single- and mixed-resource provinces, with active (`#b7ed83`) or potential (`#dfcca9`) status text maintaining high readability.
    3. Occupation Progress: uppercase occupation heading, occupied/total cell count, 11px segmented occupation bar with 50% majority marker, concise remaining activation condition.
  - Added smooth 120ms fade transition without replaying when moving between cells of the same province.
  - Updated `tests/test_strategic_province_view.gd` (12 tests, 225 assertions; total suite 222 tests, 5,597 assertions).
  - Captured 2 Full HD review screenshots under `build/previews/i07-p04-f02/` via `tools/validation/capture_i07_p04_f02.gd`.
  - Rebuilt and smoke-tested canonical Windows playtest executable at `build/windows/Triumvirat.exe` under D022.

- **Provincial Feedback and Gameplay Integration (I07-P05, Reviewed — Activation refined in I07-P05-F01)**:
  - Implemented exceptional province activation animation (`src/scenes/match/province_activation_effect.gd`) driven by authoritative `MatchController.province_activated` signal.
  - Delivered non-blocking 3-stage presentation (~1.5s):
    1. Stage A (0.0–0.40s): Luminous wave propagating across cells starting from triggering placement cell via BFS orthogonal distance.
    2. Stage B (0.40–0.90s): Full territorial illumination, luminous warm-gold boundary accent (`#f3c363`, 4.5px), and corner star sparkles.
    3. Stage C (0.90–1.50s): Rising floating reward revelation badge near representative anchor showing title (identifying actual controller if triggered by opponent), resource icons (22px), signed amounts, and "/ tour" text.
  - Preserved non-blocking camera navigation and click interactions; activation does not credit resources immediately. Safe cancellation on end turn or restart.
  - Implemented 380ms recurring provincial production pulse (`_board.trigger_province_pulse`) with controller cell illumination and gold contour glow.
  - Integrated 3-category adaptive end-turn cascade (`ordinary` -> `province` -> `interest`) with stacked resource pops at representative anchors, monotonic counter sequencing, and strict <= 2.50s duration budget.
  - Added targeted regression suite `tests/test_province_feedback.gd` (8 tests, 66 assertions; total suite 230 tests, 5,663 assertions).
  - Captured 3 Full HD review screenshots under `build/previews/i07-p05/` via `tools/validation/capture_i07_p05.gd`.
  - Rebuilt and smoke-tested canonical Windows playtest executable at `build/windows/Triumvirat.exe` under D022.

- **Province Activation Tile Lift (I07-P05-F01, Reviewed & Approved by Product Owner)**:
  - Lifted actual tile illustrations by 18 logical pixels in orthogonal distance order with a 220ms propagation window, soft shadows and a 5px lower edge. Restored stationary drawing on landing or cancellation.
  - The existing localized per-turn reward banner follows the coordinated descent and contour accent. The lifecycle regression measured 1.606s from placement to cleanup.
  - Strict unified validation passed all seven checks (231 GDScript tests, 5,703 assertions, 24 Python asset tests). Normal-zoom Campaign and 11-cell Province overview captures are in `build/previews/i07-p05-f01/`.
  - Product Owner visual review completed with 5/5 visual checks formally approved.

- **Iteration Validation and Province Balancing (I07-VAL01, Completed & Validated)**:
  - Audited all 39 canonical acceptance criteria against empirical evidence: 100% PASS (AC-MAP 5/5, AC-CTRL 7/7, AC-PROD 6/6, AC-PRES 8/8, AC-UI 4/4, AC-JUICE 4/4, AC-LIFE 1/1, AC-I18N 1/1, AC-REG 1/1, AC-PIPE 2/2).
  - Verified 12 × 12 reference map integrity (144 cells, 12 provinces, complete and unique partition, strict 4-way orthogonal connectivity, exact shapes and resource rewards, deterministic anchors, starting fiefs).
  - Completed quantitative province catalog assessment across all 12 provinces (cell counts, majority thresholds, reward density, accessibility, earliest activation, and operational constraints).
  - Evaluated starting position fairness between Player 1 at `(0, 5)` and Player 2 at `(11, 5)`, confirming strategic parity, symmetric flanking expansion paths, and balanced distant enclave access.
  - Simulated representative gameplay playlines using public `MatchController` commands (`tools/validation/simulate_i07_balancing.gd`): Economic (West Haven gold engine + Bank interest), Military (West Haven funding Barracks + Northwest Ridge), Religious (West Haven funding Churches + Southwest Valley), and province-focused vs building-focused development.
  - Verified presentation bounded within <= 2.50s budget, non-blocking activation lifecycle, clean cancellation/restart, zero tween/node leaks, and camera preservation across view toggles.
  - Authored authoritative validation report at `docs/iterations/I07/validation-report.md`.
  - Full unified validation gate passing 100% (`validate.ps1 -RequireAll`, 231 tests, 5,703 assertions, 24 Python asset tests, 30 frames binary smoke test).
  - Milestone candidate ready for release closure (`I07-REL01`).

- **Release Closure and v0.7.0 Release Versioning (I07-REL01, Completed & Released)**:
  - Reconciled validation evidence: explicitly documented simulation assumptions (11 proposals, passive opponent, favorable expansion script), removed unexecuted extrapolations, reconciled AC-PROD-05 with ProductionService multi-resource component gain record contract, and distinguished configured vs measured vs visual performance.
  - Updated canonical project version to `0.7.0` in `project.godot`.
  - Authored release notes for `v0.7.0` in `docs/releases/v0.7.0.md`.
  - Updated `ROADMAP.md`, `CHANGELOG.md`, `acceptance.md`, `backlog.md`, and `STATUS.md`.
  - Exported official standalone Windows executable at `build/windows/Triumvirat.exe` under D022 from clean master release revision.
  - Created persistent stable release archive at `build/windows/v0.7.0-stable/` with verified executable and provenance manifest.
  - Tagged official milestone commit as `v0.7.0`.

| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I07-P01` | Specifications and formal setup | **Reviewed and approved** |
| `I07-P02` | Provincial gameplay engine | **Reviewed and approved** |
| `I07-P02-F01` | Provincial engine integrity and regression hardening | **Reviewed and approved** |
| `I07-P03` | Territorial presentation | **Reviewed and approved** |
| `I07-P04` | Strategic province view | **Reviewed and approved** |
| `I07-P04-F01` | Province view readability and visual continuity | **Reviewed and approved** |
| `I07-P04-F02` | Province information card polish | **Reviewed and approved** |
| `I07-P05` | Provincial feedback and gameplay integration | **Reviewed and approved** |
| `I07-P05-F01` | Province activation tile lift | **Reviewed and approved by Product Owner** |
| `I07-VAL01` | Iteration validation and balancing | **Completed and validated** |
| `I07-REL01` | Release closure and v0.7.0 release versioning | **Completed and released** (v0.7.0) |

### Active Territorial Confrontation (Iteration I08 — In Progress)
- **Specifications & Formal Setup (I08-P01, Completed & Documented)**:
  - Formally initiated Iteration `I08` targeting version `0.8.0`.
  - Consolidated Product Owner decisions `D162` through `D202` in `docs/decisions.md`.
  - Reconciled historical decisions (`D038`, `D164`, `D165`).
  - Authored authoritative iteration documentation under `docs/iterations/I08/`: `scope.md`, `functional-specification.md`, `technical-specification.md`, `backlog.md`, and `acceptance.md` (52 measurable acceptance criteria).
- **Playable Military Confrontation (I08-P02, Completed)**:
  - Intrinsic resistances on 11 definitions, persistent physical integrity and religious loyalty on `TileInstance`.
  - Barracks offensive ability, frontier targeting, tile destruction, and territorial elimination.
  - Inspection panel extension with integrity and attack trigger, board view offensive targeting mode.
- **Military Confrontation Corrective Validation (I08-P02-F01, Completed & Validated)**:
  - Enforced initial offensive delay (cooldown 1 on placement turn, ready on T2, owner-turn decrement).
  - Explicit territorial victory representation in match state and `VictoryModal`.
  - Stale-command protection via `_board_revision` (stable `_match_generation`).
  - Atomic state resolution before notifying subscribers with detached event data under reentrancy lock.
  - Unified deterministic calculation for preview and execution (`ConfrontationService.calculate_offensive_resolution`).
  - Hover preview card and basic visual feedback (spending pop, damage pop, localized impact flash, empty cell reveal).
  - Strict scope control removing premature religious ability from `church.tres`.
  - Dedicated automated test suite in `tests/test_confrontation_engine.gd` (14 tests) and verified 13-step public-command integration scenario in `simulate_i08_military.gd`.
- **Contextual Tile Card Redesign and Fixed HUD Layout (I08-P02-F02, Completed & Visually Accepted)**:
  - Standard draft, merchant acquisition, reserve/construction, and placed inspection share one card. Information and Details have stable geometry and persistent contextual actions. Geometric compatibility uses the board palette, and orientation uses icons with localized tooltips.
  - The revised 1920 × 1080 layout keeps the two player HUD areas, 3 × 2 reserve, and footer visible with zero overflow and zero scrolling.
  - Visually accepted by Product Owner.
- **Defense and Fervor Terminology (I08-P02-F03, Completed & Validated)**:
  - Adopted approved player-facing terminology: Defense (*Défense*) for military resistance, Fervor (*Ferveur*) for religious resistance across all presentation contexts.
  - Displayed both intrinsic characteristics side-by-side using red and violet shields with authoritative D183 values across all card contexts (draft, merchant acquisition, reserve/construction, placed inspection, and Details tab).
  - Preserved card dimensions, fixed non-scrolling HUD layout, and full test suite (251 tests, 14,156 assertions passing).
- **Unified Defense and Fervor Gauges and Non-Redundant Details (I08-P02-F04, Completed & Validated)**:
  - Unified defensive terminology across cards, tooltips, previews, and feedback: Defense (*Défense*) and Fervor (*Ferveur*). Removed obsolete player-facing terms (*Intégrité*, *Loyauté*, *Résistance*).
  - Placed tiles display Defense and Fervor on separate horizontal rows with unified graphical structure: shield icon, label, horizontal gauge, and current/maximum numeric value (red for Defense, violet for Fervor).
  - Unplaced tiles display both intrinsic defensive characteristics as compact numeric values without dynamic gauges.
  - Full Fervor gauge based on authoritative intrinsic religious resistance before I08-P03.
  - Eliminated redundant defensive and offensive statistics from the Details tab; retained only meaningful complementary information (Barracks Manhattan targeting diagram and frontier rules, Trading Post and Merchant road connection requirements, Merchant market access rules).
  - Hidden Details tab when no complementary information exists (House, Roads, Bank, Church) with automatic fallback to Information tab when switching tiles.
  - Preserved card dimensions, fixed non-scrolling HUD layout, and full test suite (251 tests, 15,724 assertions passing).
- **Segmented Defensive Gauges and Localized Compatibility Outline (I08-P02-F05, Completed & Validated)**:
  - Displayed Defense (*Défense*) and Fervor (*Ferveur*) as segmented horizontal gauges composed of individual rectangular segments across all tile information contexts: standard draft, merchant acquisition, reserve/construction, and placed tile inspection.
  - Enforced segment semantics: exactly one rectangle per defensive point (total = maximum capacity, filled = remaining points, empty outlined = lost points with characteristic color outline and dark interior).
  - Maintained consistent segment dimensions and spacing across Defense and Fervor without stretching single segments, ensuring relative maximum capacities are visually comparable.
  - Dynamically adjusted segment width for large values within available card width while preserving individual point representation without falling back to continuous bars.
  - Removed permanently displayed numeric Defense and Fervor values from the Information view; exact current/maximum values provided through localized tooltips directly on the gauges (`Défense : X/Y` in French, `Defense: X/Y` in English; `Ferveur : X/Y` in French, `Fervor: X/Y` in English).
  - Restricted placement compatibility outlines (green for compatible, red for incompatible) exclusively around the tile illustration, preserving the neutral medieval border around complete information cards across all unplaced surfaces. Placed tile inspection displays no compatibility outline.
  - Updated and extended test suite (`tests/test_compact_layout_and_inspection.gd`, `tests/test_acquisition_modals.gd`, `tests/test_economy_interface_and_inspection.gd`; 252 tests, 15,733 assertions passing).
  - Captured 4 Full HD review screenshots under `build/previews/i08-p02-f05/` via `tools/validation/capture_i08_p02_f05.gd`.
- **Playable Religious Confrontation (I08-P03, Completed & Validated)**:
  - Implemented persistent religious defensive state (`religious_loyalty` on `TileInstance`, matching technical specification) initialized to intrinsic religious resistance (D183).
  - Configured Church offensive ability in `church.tres`: Power 2, Range 2 (Manhattan diamond), Cost 8 Faith, Cooldown 3 owner turns, initial turn availability lock (`has_initial_attack_delay = true`), Faith pillar.
  - Extended `ConfrontationService` to support the Faith offensive pillar with deterministic resolution, target eligibility validation, religious weakening, and religious conversion upon reaching 0 Fervor.
  - Extended `MatchController.try_activate_offensive_ability`:
    - Atomic deduction of 8 Faith and source cooldown setting (3 owner turns).
    - Nonterminal religious attack: reduces target Fervor, preserves ownership and physical integrity.
    - Terminal religious attack: transfers ownership immediately to attacker, restores Fervor to maximum, clamps physical integrity, preserves orientation and production/bank cycle progress.
    - Converted offensive buildings and merchants locked on conversion turn (`is_active_ability_locked`, `has_initial_attack_delay`, `cooldown = 1`, `purchase_allowance = 0`, offers cleared), becoming operational on the new owner's subsequent turn.
    - Immediate territory expansion, province recalculation, territorial elimination, and immediate territorial victory evaluation.
  - Connected segmented Fervor gauge to authoritative persistent religious defensive state across all tile cards (Information view and tooltips).
  - Integrated violet religious targeting mode, deterministic conversion preview card, and board visual feedback (violet influence pulses and discrete board fervor gauges) in `BoardView`.
  - Added dedicated regression suite in `tests/test_religious_confrontation.gd` (10 tests) covering all 7 requirement categories and multi-turn public-command integration scenarios (262 tests, 16,075 assertions passing).
  - Captured 6 Full HD review screenshots under `build/previews/i08-p03/` via `tools/validation/capture_i08_p03.gd`.

| Task ID | Description | Status |
| :--- | :--- | :--- |
| `I08-P01` | Specifications and formal setup | **Completed and documented** |
| `I08-P02` | Playable military confrontation | **Completed and approved by Product Owner** |
| `I08-P02-F01` | Military confrontation corrective validation | **Completed and approved by Product Owner** |
| `I08-P02-F02` | Contextual tile card redesign and fixed HUD layout | **Completed and approved by Product Owner** |
| `I08-P02-F03` | Defense and fervor terminology | **Completed and approved by Product Owner** |
| `I08-P02-F04` | Unified defense and fervor gauges and non-redundant details | **Completed and approved by Product Owner** |
| `I08-P02-F05` | Segmented defensive gauges and localized compatibility outline | **Completed and approved by Product Owner** |
| `I08-P03` | Playable religious confrontation | **Completed and validated** |
| `I08-ART01` | Watchtower pixel-art tile asset | Planned (requires Product Owner approval) |
| `I08-ART02` | Monastery pixel-art tile asset | Planned |
| `I08-P04` | Territorial defenses | Planned |
| `I08-P05` | Repair and natural recovery | Planned |
| `I08-P06` | Confrontation presentation finalization | Planned |
| `I08-VAL01` | Iteration validation and balancing | Planned |
| `I08-REL01` | Release closure and v0.8.0 release versioning | Planned |

---

## 3. Essential References

- [WORKFLOW.md](WORKFLOW.md) — Collaboration rules, lifecycle, and definition of done.
- [AGENTS.md](AGENTS.md) — Mandatory development and validation constraints for AI agents.
- [docs/decisions.md](docs/decisions.md) — Canonical architectural and design decisions (D001–D202).
- [docs/art/art-direction.md](docs/art/art-direction.md) — Artistic identity, pixel art standards, and rendering baseline.
- [docs/art/asset-pipeline.md](docs/art/asset-pipeline.md) — Asset production workflow, technical validation, and budgets.
- [docs/iterations/I08/scope.md](docs/iterations/I08/scope.md) — Scope and goals for iteration I08.
- [docs/iterations/I08/functional-specification.md](docs/iterations/I08/functional-specification.md) — Authoritative gameplay rules and confrontation mechanics for I08.
- [docs/iterations/I08/technical-specification.md](docs/iterations/I08/technical-specification.md) — Component architecture, domain models, and resolution contracts for I08.
- [docs/iterations/I08/acceptance.md](docs/iterations/I08/acceptance.md) — Acceptance criteria and verification scenarios for I08.
- [docs/iterations/I08/backlog.md](docs/iterations/I08/backlog.md) — Task breakdown and status for I08.
- [docs/technical/validation.md](docs/technical/validation.md) — Unified validation command and test framework guide.
- [docs/technical/build-and-export.md](docs/technical/build-and-export.md) — Windows build pipeline & export guide.
