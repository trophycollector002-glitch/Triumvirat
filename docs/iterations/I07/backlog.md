# I07 — Provinces & Regional Rewards: Backlog

### I07-P01: Specifications and Formal Setup
- **Scope**: Consolidate Product Owner decisions D144 through D161, define the 12-province reference map partition (144 cells), author authoritative functional and technical specifications, establish initial reward balancing guidelines, define measurable acceptance criteria, and outline the implementation backlog. Reconcile historical decisions D038 and D042.
- **Deliverables**: `docs/decisions.md` (D144–D161), `docs/iterations/I07/scope.md`, `docs/iterations/I07/functional-specification.md`, `docs/iterations/I07/technical-specification.md`, `docs/iterations/I07/acceptance.md`, `docs/iterations/I07/backlog.md`, `docs/iterations/I07/prompts/I07-P01.md`, updated `STATUS.md`.
- **Status**: **Reviewed and approved**.

### I07-P02: Provincial Gameplay Engine
- **Scope**: Implement `ProvinceDefinition`, `ProvinceMap`, `ProvinceState`, and `ProvinceService`. Validate reference map partition completeness, uniqueness, and orthogonal connectivity. Implement absolute-majority control (`floor(size / 2) + 1`) and full-occupancy activation rules. Integrate recurring provincial yields into `ProductionService` (Step 2 of end-turn sequence), compounding into bank interest, and implement read-only forecast calculations in `MatchController`. Expose `province_activated` transition contract.
- **Deliverables**: Hardened domain engine (`src/data/province_definition.gd`, `src/data/province_map.gd`, `src/core/province_state.gd`, `src/core/province_service.gd`), updated `ProductionService`, `MatchConfig`, and `MatchController`, bilingual translations in `translations.csv`, updated Windows playtest executable at `build/windows/Triumvirat.exe`, and exhaustive unit test suite (`tests/test_province_engine.gd`, 20 tests, 216 assertions).
- **Status**: **Reviewed and approved**.

### I07-P02-F01: Provincial Engine Integrity and Regression Hardening
- **Scope**: Commit authoritative province states before emitting `province_activated`; emit detached payloads under reentrancy protection (`_notifying = true`); harden `ProvinceMap` index lifecycle (clear index on validation failure, concise diagnostics); ensure reference map validation before match initialization; clarify `enable_provinces = false` priority; add 144-cell reference fixture test and anchor permutation stability; add discriminating bank compounding threshold test (23g + 5g houses = 28g -> +2g prov = 30g -> 2g interest vs 1g -> 32g total); add genuine public-command multi-turn integration test without private reserve/board mutation; add presentation scheduler compatibility test.
- **Deliverables**: Hardened `MatchController` and `ProvinceMap`, expanded `tests/test_province_engine.gd` (28 tests, 281 assertions, total suite 198 tests, 5,218 assertions), refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Reviewed and approved**.

### I07-P03: Territorial Presentation
- **Scope**: Implement continuous external territorial boundaries wrapping orthogonally connected same-owner tiles in `BoardView`. Remove permanent player-number squares from placed tiles while preserving sidebar inspection. Add discreet province boundary rendering and subtle controller-based background tinting in Campaign View. Ensure coincident boundaries remain distinguishable, including shared edges between opposing players (inward offset ensures both colors remain visible).
- **Deliverables**: Updated `BoardView` rendering pipeline (`src/scenes/match/board_view.gd`), dedicated regression test suite (`tests/test_territorial_presentation.gd`, 12 tests, 167 assertions, total suite 210 tests, 5,385 assertions), 7 Full HD review screenshots under `build/previews/i07-p03/`, capture automation script (`tools/validation/capture_i07_p03.gd`), refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Reviewed and approved**. The Product Owner explicitly approved the I07-P03 visuals before I07-P04.

### I07-P04: Strategic Province View
- **Scope**: Implement dual visualization modes (`Campaign` vs `Province`) with HUD toggle and approved `V` shortcut (preserving camera position and zoom). In Province View: hide building illustrations, highlight province shapes and controller colors, display reward badges and segmented occupation bars with majority markers. Implement province inspection sidebar on click without triggering tile placement or ordinary tile inspection. Visually distinguish potential rewards from active recurring production. Ensure automatic reset to Campaign View at turn start.
- **Deliverables**: Shared-board strategic rendering, bilingual HUD selector and inspection in the reserve sidebar, segmented bars, focused presentation regressions, and standalone Windows review candidate.
- **Status**: **Reviewed** (Follow-up visual corrections assigned in I07-P04-F01).

### I07-P04-F01: Province View Readability and Visual Continuity
- **Scope**: Address three Product Owner playtest findings: (1) Replace 2px Campaign province dashed lines with high-contrast dual-stroke boundaries (4.5px dark continuous backing + 2.5px light warm-neutral dashed line); (2) Replace permanent province cards with a single reusable contextual hover card and cell/contour highlight, leaving the board uncluttered when unhovered; (3) Preserve geographic continuity across views by rendering terrain (~25%) and building illustrations (~22%) as landmarks under dominant province fills, blended via a smooth 220ms view transition tween.
- **Deliverables**: Updated `BoardView` and `BoardViewport`, revised `tests/test_strategic_province_view.gd` (12 tests, 218 assertions; total suite 222 tests, 5,584 assertions), 3 Full HD review screenshots under `build/previews/i07-p04-f01/`, capture script `tools/validation/capture_i07_p04_f01.gd`, refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Reviewed and approved**.

### I07-P04-F02: Province Information Card Polish
- **Scope**: Improve visual design and screen-space positioning of the province hover card: (1) Fixed screen-space overlay attached to `BoardViewport` horizontally centered across visible board width (excluding sidebar) and 20px below HUD, independent of camera zoom/scroll, mouse-transparent; (2) Refined medieval strategy styling (460px width, dark warm-brown `#1e1a16`, thin bronze border, bronze-gold top accent, 18px padding, 14px subtle shadow); (3) Three-section information hierarchy: uppercase controller/neutral label + prominent 26px province name, horizontal resource rewards (28px signed amount + 31px icons) with active/potential status text, and territorial occupation header with 11px segmented bar and activation condition; (4) Smooth 120ms fade-in/out transition.
- **Deliverables**: Updated `ProvinceInformation`, `BoardView`, and `translations.csv`, updated `tests/test_strategic_province_view.gd` (12 tests, 225 assertions; total suite 222 tests, 5,597 assertions), 2 Full HD review screenshots under `build/previews/i07-p04-f02/`, capture script `tools/validation/capture_i07_p04_f02.gd`, refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Reviewed and approved**.

### I07-P05: Provincial Feedback and Gameplay Integration
- **Scope**: Implement polished non-blocking province activation animation (~1.5s 3-stage sequence: wave propagation, territorial illumination, and floating reward revelation near representative anchor) upon reaching productive state. Implement restrained recurring provincial production feedback (380ms territorial pulse and stacked resource pops at representative anchor) integrated into the 3-category adaptive end-turn cascade (`ordinary` -> `province` -> `interest`), preserving the <= 2.5s budget. Ensure non-blocking camera navigation, clean lifecycle cleanup on turn transition or restart, and full bilingual French/English support.
- **Deliverables**: Dedicated visual feedback component (`src/scenes/match/province_activation_effect.gd`), updated `BoardView` and `MatchScreen`, targeted regression suite (`tests/test_province_feedback.gd`, 8 tests, 66 assertions; total suite 230 tests, 5,663 assertions), 3 Full HD review screenshots under `build/previews/i07-p05/`, capture script `tools/validation/capture_i07_p05.gd`, refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: Validated by the Product Owner, with the exceptional animation refined in I07-P05-F01.

### I07-P05-F01: Province Activation Tile Lift Animation
- **Scope**: Replace the exceptional activation treatment with an approximately 1.6s distance-based lift of the actual province tiles, coordinated settlement and the localized recurring reward banner. Preserve end-turn availability and recurring feedback.
- **Deliverables**: BoardView integration, targeted lifecycle and rendering regressions, Campaign and Province overview captures, and a refreshed D022 Windows candidate.
- **Status**: **Reviewed and approved by Product Owner** (5/5 visual acceptance checks passed).

### I07-VAL01: Iteration Validation and Balancing
- **Scope**: Execute full unified regression testing, audit all 39 acceptance criteria, verify reference map integrity, validate provincial lifecycle and multi-turn integration, conduct quantitative province catalog balancing analysis, assess starting position fairness, simulate representative Economic, Military, Religious, and province-vs-building playlines, verify presentation and lifecycle performance, and produce authoritative validation report.
- **Deliverables**: Authoritative validation report (`docs/iterations/I07/validation-report.md`), deterministic simulation runner (`tools/validation/simulate_i07_balancing.gd`), task prompt (`docs/iterations/I07/prompts/I07-VAL01.md`), updated `STATUS.md`, `acceptance.md`, and `backlog.md`. Full unified validation passing 100% (231 tests, 5,703 assertions, 24 Python asset tests).
- **Status**: **Completed and validated** (Ready for `I07-REL01`).

### I07-REL01: Release Closure
- **Scope**: Finalize documentation, update `STATUS.md`, `ROADMAP.md`, `CHANGELOG.md`, reconcile validation evidence, create `v0.7.0` release notes, update canonical version to 0.7.0, promote milestone to master, tag `v0.7.0`, and export the official standalone Windows binary.
- **Deliverables**: Release notes (`docs/releases/v0.7.0.md`), task prompt (`docs/iterations/I07/prompts/I07-REL01.md`), updated `project.godot`, `STATUS.md`, `ROADMAP.md`, `CHANGELOG.md`, `acceptance.md`, `backlog.md`, `validation-report.md`, official standalone Windows build (`build/windows/Triumvirat.exe`), and archived release executable with manifest (`build/windows/v0.7.0-stable/`).
- **Status**: **Completed and released** (`v0.7.0`).
