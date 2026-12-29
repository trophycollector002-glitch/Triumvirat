# I08 — Territorial Confrontation: Backlog

### I08-P01: Specifications and Formal Setup
- **Scope**: Formally initialize Iteration I08 targeting release `v0.8.0`. Consolidate approved Product Owner decisions D162 through D202 in `docs/decisions.md`. Author authoritative iteration scope, functional specification, technical specification, measurable acceptance criteria, and incremental implementation backlog. Reconcile historical decision notes (D038, D164, D165).
- **Deliverables**: Updated `docs/decisions.md` (D162–D202), `docs/iterations/I08/scope.md`, `docs/iterations/I08/functional-specification.md`, `docs/iterations/I08/technical-specification.md`, `docs/iterations/I08/acceptance.md`, `docs/iterations/I08/backlog.md`, `docs/iterations/I08/prompts/I08-P01.md`, and updated `STATUS.md`.
- **Status**: **Completed and documented** (Documentation-only task; ready for `I08-P02`).

### I08-P02: Playable Military Confrontation
- **Scope**: Implement initial confrontation data model and `ConfrontationService`. Configure intrinsic military resistance for all existing tile definitions. Implement persistent physical integrity on `TileInstance`. Implement `barracks` military attack active ability (Power 2, Range 2, Cost 5 Military, Cooldown 2 owner turns, initial turn availability lock). Implement frontier targeting rules (target is opponent-owned, in range/geometry, and orthogonally adjacent to >= 1 allied tile). Implement military damage and permanent destruction (cell cleared to neutral empty, province deactivation, immediate frontier update). Implement minimum safe zero-tile territorial elimination/victory handling. Deliver minimum playable inspection, targeting reticles, deterministic preview, and localized impact feedback.
- **Deliverables**: Extended `TileDefinition`, `TileInstance`, `BoardState`, `ConfrontationService`, and `MatchController`; updated `TileInspectionPanel`, `BoardView`, and `MatchScreen`; refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Completed and approved by Product Owner**.

### I08-P02-F01: Military Confrontation Corrective Validation
- **Scope**: Correct functional, architectural, and validation deficiencies identified during I08-P02 review. Enforce initial offensive delay on construction turn and strict owner-turn cooldown counting. Explicitly represent territorial victory in authoritative match state and `VictoryModal` (remove temporary mapping to GOLD). Stabilize `_match_generation` and introduce `_board_revision` for stale-command protection. Ensure atomic state commitment before notifying presentation subscribers with detached event data under reentrancy lock. Unify preview and execution calculation into `ConfrontationService.calculate_offensive_resolution`. Complete hover preview card and minimum confrontation feedback. Enforce strict scope control removing premature religious ability from `church.tres`. Implement comprehensive regression suite in `tests/test_confrontation_engine.gd` (14 tests) and verify mandatory 13-step public-command integration scenario in `simulate_i08_military.gd`.
- **Deliverables**: Hardened `MatchController`, `ConfrontationService`, `BoardView`, and `VictoryModal`; automated regression suite (`tests/test_confrontation_engine.gd`); corrected simulation script (`simulate_i08_military.gd`); refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Completed and approved by Product Owner**.

### I08-P02-F02: Contextual Tile Card Redesign and Fixed HUD Layout
- **Scope**: Share a compact graphical tile card across standard draft, merchant acquisition, reserve/construction, and placed inspection. Use two views, Information and Details, with a persistent contextual action. Show geometry through the board's green/red outline colors and orientation through icons. Distinguish acquisition and construction prices, effective production, integrity, and offensive readiness.
- **Deliverables**: Shared `TileInformation`, compact reserve grid and fixed footer, updated acquisition surfaces, French/English regression and layout coverage, and the standalone Windows candidate.
- **Status**: **Completed and approved by Product Owner**.

### I08-P02-F03: Defense and Fervor Terminology
- **Scope**: Apply final Product Owner terminology and presentation adjustments following visual acceptance of I08-P02-F02. Adopt approved player-facing terminology: Defense (*Défense*) for military resistance, Fervor (*Ferveur*) for religious resistance. Display both intrinsic characteristics using identical compact graphical structure (Defense: red shield icon + numeric value; Fervor: violet shield icon + numeric value) across all tile card contexts (standard draft, merchant acquisition, reserve/construction, placed inspection, and Details tab). Read authoritative D183 data from `TileDefinition`. Preserve card dimensions and fixed HUD layout.
- **Deliverables**: Updated `TileInformation` and translations; dedicated terminology and dual-characteristic regression tests (`tests/test_compact_layout_and_inspection.gd`); refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Completed and approved by Product Owner**.

### I08-P02-F04: Unified Defense and Fervor Gauges and Non-Redundant Details
- **Scope**: Display dual horizontal gauges (red Defense and violet Fervor) for placed tiles on separate rows. Display compact numeric intrinsic values for unplaced tiles. Eliminate redundant statistics from Details tab and automatically hide Details tab when no complementary information exists.
- **Deliverables**: Updated `TileInformation`, bilingual translations, expanded test coverage, Full HD captures, refreshed Windows playtest executable.
- **Status**: **Completed and approved by Product Owner**.

### I08-P02-F05: Segmented Defensive Gauges and Localized Compatibility Outline
- **Scope**: Represent Defense and Fervor using individual rectangular segments across all tile information contexts (1 rectangle = 1 point; total = max capacity, filled = remaining, empty outlined = lost points). Ensure consistent segment dimensions and spacing. Restrict green/red placement compatibility outlines exclusively to the tile illustration, preserving neutral borders on information cards and displaying no outline on placed inspection. Remove permanent numeric values from Information view and provide exact values via localized tooltips.
- **Deliverables**: Updated `TileInformation`, bilingual translations, expanded test coverage (`test_compact_layout_and_inspection.gd`, `test_acquisition_modals.gd`, `test_economy_interface_and_inspection.gd`), Full HD captures, refreshed Windows playtest executable.
- **Status**: **Completed and approved by Product Owner**.

### I08-P03: Playable Religious Confrontation
- **Scope**: Implement persistent religious loyalty on `TileInstance`. Configure intrinsic religious resistance for all existing definitions. Implement `church` religious influence active ability (Power 2, Range 2, Cost 8 Faith, Cooldown 3 owner turns, initial turn availability lock). Implement religious weakening and conversion upon reaching zero loyalty. Implement full conversion state preservation (identity, coordinates, orientation, resistance, production cycle progress, natural recovery progress; physical integrity clamped; religious loyalty fully restored to new max). Implement one-turn active ability delay on converted tiles. Recalculate province control and production eligibility immediately. Complete full territorial elimination and sudden-death territorial victory integration. Deliver minimum playable religious visual feedback.
- **Deliverables**: Extended `ConfrontationService`, `MatchController`, and `BoardState`; updated inspection and targeting UI; dedicated regression suite (`tests/test_religious_confrontation.gd`); refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: **Completed and validated**.

### I08-ART01: Watchtower Pixel-Art Tile Asset
- **Scope**: Produce canonical 128 × 128 pixel-art illustration for `watchtower` (*Tour de garde*) following artistic direction (D008, medieval stone battlement, 4 Grass edges). Validate with `tools/assets/validate_assets.py`.
- **Deliverables**: Raw and production texture assets (`assets/tiles/watchtower.png`, import file).
- **Status**: Planned.

### I08-ART02: Monastery Pixel-Art Tile Asset
- **Scope**: Produce canonical 128 × 128 pixel-art illustration for `monastery` (*Monastère*) following artistic direction (D008, cloistered sanctuary, 4 Grass edges). Validate with `tools/assets/validate_assets.py`.
- **Deliverables**: Raw and production texture assets (`assets/tiles/monastery.png`, import file).
- **Status**: Planned.

### I08-P04: Territorial Defenses
- **Scope**: Integrate `watchtower` and `monastery` into the production catalog (13 total definitions), standard draft, and General Market. Implement passive defensive auras: Watchtower (+2 military protection, Range 1) and Monastery (+2 religious protection, Range 1) covering orthogonally adjacent allied tiles. Implement additive protection stacking and dynamic recalculation of effective maximum integrity and loyalty. Implement clamping rules preventing indirect destruction/conversion when defenses change. Display compact shield protection badges and inspection details.
- **Deliverables**: Extended `TileCatalog`, `ConfrontationService`, and `BoardView`; asset integration; dedicated regression suite (`tests/test_defensive_systems.gd`); refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: Planned.

### I08-P05: Repair and Natural Recovery
- **Scope**: Implement independent natural recovery cycles per tile instance and per gauge progressing every owner turn ($T_0 + N$). Process natural recovery at the beginning of the owner's turn alongside cooldown updates. Implement paid physical repair (3 Gold/pt) and paid religious loyalty restoration (5 Faith/pt) accessible on-demand from the tile inspection panel with quantity selector and cost preview. Atomic deduction without quotas or cooldowns. Ensure cycle preservation across conversion. Deliver positive recovery visual feedback.
- **Deliverables**: Extended `ConfrontationService`, `MatchController`, `TileInspectionPanel`, and `BoardView`; dedicated regression suite (`tests/test_recovery_and_cycles.gd`); refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: Planned.

### I08-P06: Confrontation Presentation Finalization
- **Scope**: Complete and polish the hybrid building-state presentation: intact illustrations preserved, discrete damage/weakening overlays, conditional red integrity and violet loyalty gauges displayed strictly when below effective maximum. Refine deterministic target preview card. Implement expressive reusable confrontation animations (military impact/collapse, religious pulse/conversion flare, recovery effects, D202) within established duration budgets (400–600ms nonterminal, 800–1200ms terminal) without forced camera movement. Verify clean lifecycle teardown on restart and turn transition. Ensure bilingual localization in French and English.
- **Deliverables**: Polished presentation shaders/overlays in `BoardView`, preview card refinements, Full HD review captures, refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: Planned.

### I08-VAL01: Iteration Validation and Balancing
- **Scope**: Execute full unified regression testing (`validate.ps1 -RequireAll`), audit all I08 acceptance criteria against empirical evidence, verify reference map integrity under destruction and conversion, test multi-turn confrontation scenarios, compare military vs religious offensive playlines, evaluate defensive stacking, validate repair economics, verify province deactivation/reactivation cycles, verify sudden-death territorial victory, and conduct Product Owner visual and gameplay manual acceptance playtesting.
- **Deliverables**: Comprehensive validation report (`docs/iterations/I08/validation-report.md`), deterministic simulation suite, QA sign-off checklist, refreshed Windows playtest executable at `build/windows/Triumvirat.exe`.
- **Status**: Planned.

### I08-REL01: Release Closure and v0.8.0
- **Scope**: Finalize documentation, reconcile validation findings, update `STATUS.md`, `ROADMAP.md`, `CHANGELOG.md`, author release notes (`docs/releases/v0.8.0.md`), update project version to `0.8.0` in `project.godot`, promote release commit to `master`, tag `v0.8.0`, export official standalone Windows binary, and archive to `build/windows/v0.8.0-stable/`.
- **Deliverables**: Official `v0.8.0` standalone Windows release executable and manifest archive.
- **Status**: Planned.
