# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.7.0] - 2026-12-25

### Added
- **Provinces and Regional Rewards Milestone Closure (I07-REL01, I07-VAL01)**:
  - Audited and verified all 39 canonical acceptance criteria against empirical evidence with 100% pass rate.
  - Reconciled simulation assumptions, factual execution boundaries, and gain record contracts (AC-PROD-05: one recurring contribution per eligible province, one gain record per nonzero resource component, one visual pulse per producing province).
  - Promoted approved v0.7.0 milestone candidate with full regression validation (231 GDScript tests, 5,703 assertions, 24 Python asset tests).
- **Province Activation Tile Lift Animation (I07-P05-F01)**:
  - Replaced activation glow with a cascading tile-lift animation (~1.60s) where actual tile illustrations rise 18 logical pixels in BFS orthogonal distance order with soft shadows and lower-edge extrusion.
  - Added coordinated landing, warm-gold boundary contour accent (`#f3c363`), and a localized recurring reward banner.
  - Formally approved by Product Owner with 5/5 visual checks passed.
- **Provincial Feedback and Gameplay Integration (I07-P05)**:
  - Implemented 380ms recurring provincial production pulse with controller cell illumination and gold contour glow.
  - Integrated 3-category adaptive end-turn cascade (`ordinary` -> `province` -> `interest`) with stacked resource pops at representative anchors, strictly bounded within the <= 2.50s budget.
  - Integrated non-blocking lifecycle cleanup restoring tile rendering on end-turn, skip, or match restart without node or tween leaks.
- **Province Information Card and Screen-Space Positioning (I07-P04-F02)**:
  - Centered contextual hover information card horizontally within the visible board viewport, fixed 20px below the HUD, independent of zoom or panning.
  - Structured card layout with uppercase controller badge, 26px localized province name, horizontal signed resource rewards with icons, and an 11px segmented occupation bar with 50% majority marker and activation requirements.
- **Strategic Province View and Visual Continuity (I07-P04, I07-P04-F01)**:
  - Introduced dual visualization modes (Campaign and Province) toggled via `V` shortcut or HUD button with smooth 220ms blend.
  - Preserved geographic terrain (~25%) and building landmarks (~22%) beneath dominant controller fills, hiding tactical tile outlines.
  - Disabled tile placement in Province View while keeping reserve consultation available.
  - Maintained persistent sidebar inspection across mode switches and automated return to Campaign View on turn transition or restart.
- **Continuous Territorial Presentation (I07-P03)**:
  - Rendered continuous external ownership boundaries around orthogonally connected same-owner tiles, eliminating internal seams.
  - Completely removed permanent player-number squares (`1`, `2`) from occupied board tiles.
  - Added dual-stroke Campaign province boundaries (4.5px dark backing + 2.5px light warm-neutral dashed line) with an inward boundary inset preventing border collisions.
- **Provincial Gameplay Engine and Hardening (I07-P02, I07-P02-F01)**:
  - Introduced `ProvinceDefinition`, `ProvinceMap`, `ProvinceState`, and `ProvinceService`.
  - Partitioned the 12 × 12 grid into twelve predefined irregular provinces across three size categories (4 small of 5 cells, 5 medium of 11 cells, 3 large of 23 cells).
  - Implemented absolute-majority control ($\lfloor \text{size} / 2 \rfloor + 1$) and full-occupancy production activation.
  - Integrated recurring Gold, Military Power, and Faith provincial yields into `ProductionService`, compounding provincial gold into Bank interest.
  - Exposed `province_activated` signal contract emitting detached snapshot records after state commitment.
  - Implemented pure `forecast_turn_production` for multi-resource provincial yields.
- **Provinces Specifications and Formal Setup (I07-P01)**:
  - Consolidated Product Owner decisions D144 through D161 in `docs/decisions.md`.
  - Authored iteration specifications, acceptance criteria, and implementation backlog.

## [0.6.0] - 2026-12-22

### Added
- **Tri-Pillar Victory Paths and Composable Victory Modal (I06-P05, I06-VAL01, I06-REL01)**:
  - Adapted `VictoryModal` to dynamically support all seven non-empty victory combinations (Gold, Military, Faith, Gold+Military, Gold+Faith, Military+Faith, Gold+Military+Faith) with localized titles, resource icons, pillar identity colors, and authoritative balances and thresholds.
  - Implemented adaptive production animation cascade with Bank interest second wave (D143), bounded to <= 2.5s total presentation with monotonic single-writer counter updates.
  - Created reusable `ResourceAmountsBar` component displaying resource icons and numeric amounts with selective red highlighting for insufficient balances.
  - Corrected rotation multi-resource affordability check in `MatchScreen` and synchronized all resource counters on interrupted spending animations.
  - Added controller-level lifecycle coverage for all seven victory paths with independent thresholds, equality, overshoot, terminal locks, and restart.
  - Conducted initial balancing review documenting economic primacy, military/religious symmetry, 27.3% draw availability, and deferral of comprehensive balance to I07/I08.
- **Resource Presentation and Feedback (I06-P04)**:
  - Exposed Gold, Military, and Faith throughout the interface: integrated six-tracker HUD (`ResourceTracker`) displaying icons, balances, independent victory thresholds, and real-time forecasts.
  - Adapted `TileInformation` and `MerchantModal` to render multi-resource costs and yields (omitting zero entries, preserving gold-only merchant purchase pricing).
  - Implemented multi-resource affordability diagnostics in `ConstructionPanel` with exact missing resource feedback.
  - Resolved transitional defect by routing production gain records strictly to their matching resource pop icon/color and displayed counter.
  - Implemented multi-resource construction spending animations.
- **Production Artwork (I06-P03)**:
  - Integrated opaque 128×128 RGBA production illustrations for `barracks` and `church` with canonical grass borders.
  - Integrated transparent 32×32 pixel icons for Gold, Military, and Faith.
- **Multi-Resource Domain Engine (I06-P02)**:
  - Introduced `ResourceType` typed enum (`GOLD`, `MILITARY`, `FAITH`).
  - Extended `PlayerState` and `MatchConfig` with independent balances and configurable thresholds (default 100).
  - Extended `TileDefinition` with multi-resource construction costs and production fields along with transitional forwarding accessors.
  - Expanded production catalog to 11 definitions with `barracks` (3g cost, +2 military) and `church` (3g cost, +2 faith).
  - Implemented atomic multi-resource construction and affordability diagnostics.
  - Extended `ProductionService` for multi-resource yields with deterministic within-tile ordering (Gold -> Military -> Faith) and gold-only bank interest.
- **Tri-Pillar Victory Paths Specifications (I06-P01)**:
  - Consolidated Product Owner decisions D129 through D142 in `docs/decisions.md`.
  - Authored full iteration documentation suite (`scope.md`, `functional-specification.md`, `technical-specification.md`, `acceptance.md`, `backlog.md`).

## [0.5.0] - 2026-12-20

### Added
- **Resource Spending Feedback and Playable Integration (I05-P05)**:
  - Connected `merchant_purchase_completed` to the presentation layer to spawn floating negative integer pops (e.g. `-2`, `-3`) above merchant cells upon successful purchase.
  - Implemented progressive HUD treasury countdown synchronized with the victory progress bar.
  - Handled overlapping spending animations, successive purchases, and cancellation/rejection paths safely without feedback leaks.
  - Cancelled active spending tweens and settled treasury immediately on end-of-turn or match restart.
  - Verified final milestone with a complete, user-driven integration test covering all 9 definitions, merchant placement, connection, purchase, replacement, and victory with zero domain injection.
  - Local validation passed (137 GDScript tests, 3,717 assertions, 19 Python tests).
  - Standalone v0.5.0 Windows development candidate built, smoke-tested, and captured in Full HD evidence.
- **Merchant UI, Commercial Modal and Inspection (I05-P04 & I05-P04-F01)**:
  - Extended `TileInformation` and `ConstructionPanel` with merchant ability inspection and dynamic « Consulter les offres » / « View offers » button.
  - Rendered permanent 3-state ability indicators (Green=ready, Gray=used, Amber=disconnected) on placed merchants in `BoardView`.
  - Implemented visual desaturation shader for disconnected merchants, dynamically restoring color upon road connection.
  - Created `MerchantModal` displaying merchant identity, treasury, proposal cards (distinct purchase/construction costs), missing gold feedback, and full-reserve replacement view.
  - Wired transaction flow to `MatchController.try_purchase_from_merchant` with modal input isolation, double-click protection, and stale command rejection.
  - Integrated Guild +2 ordinary gold passive forecast directly into HUD.
  - Added bilingual French/English merchant UI translations in `translations.csv`.
  - Preserved exact transaction context tokens directly from modal creation to purchase request execution, preventing stale execution vulnerabilities (I05-P04-F01).
- **Merchant Tile Assets (I05-P03)**:
  - Integrated the three Product Owner-selected AI-generated medieval merchant illustrations (`general_market.png`, `materials_merchant.png`, `merchants_guild.png`) as opaque 128×128 RGBA production assets.
  - Feathred and aligned all assets to the strict 32px road seam continuity rules.
  - Validated assets with format, opacity, and cardinal edge assertions in Python and GDScript.
- **Ability and Merchant Domain (I05-P02 & I05-P02-F01)**:
  - Implemented merchant domain models: `is_merchant`, `merchant_catalog_ids`, `road_connection_edges` in `TileDefinition`; `purchase_allowance` and `merchant_offers` in `TileInstance`.
  - Evaluated multi-edge road activation in `ProductionService` supporting ANY owner.
  - Implemented deterministic offer generation and atomic purchase transactions (`try_purchase_from_merchant`) adding tiles to free reserve slots or confirming full-reserve replacement.
  - Implemented passive Merchants Guild production (+2 ordinary gold).
  - Enforced strict mutation protection against synchronous re-entrant gameplay calls during notification cycles (`_notifying` guard).
- **Tile Abilities & Merchant Gameplay Specifications (I05-P01)**:
  - Consolidated Product Owner decisions D109 through D128 in `docs/decisions.md`.
  - Formalized specialized merchant archetypes, owner-independent road connection prerequisites, strict single-use per-turn allowances, distinct drafting fees, and atomic full-reserve replacement in the actions phase.
  - Authored full iteration documentation suite (`scope.md`, `functional-specification.md`, `technical-specification.md`, `acceptance.md`, `backlog.md`).

## [0.4.0] - 2026-12-15

### Added
- **Resource Feedback and Complete Playable Integration (I04-P06)**:
  - Fixed P05-F01 in French and English using the selected definition's orientation metadata.
  - Paid construction and ordered production records drive board-anchored gold feedback and a presentation-only treasury counter.
  - Camera navigation and board inspection stay available during resolution.
  - The outgoing player stays active until the presentation finishes, then victory or the next draw opens.
  - Local strict validation passed (100 GDScript tests, 3,081 assertions, 15 Python tests).
  - A two-player match played through the standalone Windows UI ended at 101 gold in round 16, followed by restart at 0 gold and clean exit.
- **Economy Interface and Board Inspection (I04-P05)**:
  - Implemented data-driven economy interface, income forecast, and board inspection.
  - Registered D108 for explicit, prioritized placement restriction feedback (insufficient gold with exact missing amount, quota exhausted, or orientation incompatible).
  - Fixed Product Owner regression where unaffordable Trading Post (2 gold vs 4 cost) incorrectly stated acquisition was free and showed placement instructions.
  - Extended `TileInformation` with construction costs (red if unaffordable), data-driven production, and inspection fields.
  - Updated draw modal terminology (FR: Pioche / Choisir / Passer la pioche; EN: Draw / Choose / Skip Draw).
  - Added HUD income forecast (`X / 100 or (+Y)`) with green extension on victory progress bar.
  - Implemented board tile inspection for friendly and opposing tiles below reserve.
  - Implemented true visual desaturation for disconnected Trading Posts and dynamic saturation recovery upon road connection.
  - Rendered Bank periodic cycle pips (0/3 to 2/3).
  - Hardened interest arithmetic (P03-F02) and typed ProductionService API (P03-T01).
- **Selective Pre-Placement Rotation (I04-P04B)**:
  - Implemented D102–D107, seven dedicated orientation textures and FR/EN controls.
  - Placement, visual feedback and production use effective edges.
  - Draw compatibility checks every allowed orientation.
  - Public tile queries return detached copies and the camera uses match generation to detect restart (P03-F01).
- **Economic Tile Assets (I04-P04)**:
  - Prepared the Product Owner's Bank and Trading Post illustrations as opaque 128 × 128 RGBA textures and assigned them to the production definitions.
  - Tests verify the canonical grass and road contacts, and SHA-256 checks protect the five previously approved production PNGs.
- **Conditional and Periodic Production Domain (I04-P03)**:
  - Implemented data-driven economic production domain for I04.
  - Extended `TileDefinition` with conditional road connection metadata (`requires_road_connection`, `road_connection_edge`, `road_connection_ownership` with `OwnershipMode.ANY/OWN/OPPONENT`) and periodic interest metadata (`is_periodic`, `periodic_cycle_turns`, `periodic_interest_rate_percent`).
  - Validated non-negative costs and stats at the definition level.
  - Created and registered `trading_post.tres` (cost 4, +3 gold conditional on South road to ANY owner) and `bank.tres` (cost 8, 5% compounding interest every 3 owner turns).
  - Extended `TileInstance` with monotonic `placement_sequence` and individual `periodic_cycle_progress`.
  - Extended `ProductionService` with unified pure calculation engine returning detailed `ProductionResult` (ordered `gain_records`, `updated_cycle_progress`, `credited_gold`, `resulting_gold`, `is_victory`).
  - Implemented integer half-up compounding interest (`(running_treasury * rate + 50) / 100`) resolved chronologically oldest-to-newest after ordinary production.
  - Hardened resolution and forecasting APIs (`forecast_turn_production`, `begin_turn_resolution`, `get_resolution_result`) with deep detached copies protecting domain state from caller mutation.
  - Implemented read-only condition query `is_tile_condition_met`.
- **Economy and Turn Lifecycle Domain (I04-P02)**:
  - Implemented foundational domain architecture for Iteration I04.
  - Replaced binary acquisition/actions with canonical 3-phase turn lifecycle (`TurnPhase.DRAW`, `TurnPhase.ACTIONS`, `TurnPhase.RESOLUTION`).
  - Shifted production to end-of-turn resolution with immediate eligibility for tiles constructed in the current turn (D046, D047, D093).
  - Replaced anti-blocking override with pure uniform random sampling without replacement (D099).
  - Made drawing completely free (D070, D076).
  - Implemented atomic paid construction in `try_place_from_reserve` (D077) and extended `PlacementDiagnostics` with `has_sufficient_gold`.
  - Separated hypothetical geometric compatibility from solvency (D065, D087).
  - Configured default starting gold to 0 and victory threshold to 100 (D075, D084).
  - Added authoritative two-step resolution contract (`begin_turn_resolution`, `complete_turn_resolution`) with bounded integer overflow protection.
- **Economy, Target Turn Lifecycle & Updated Roadmap Specifications (I04-P01)**:
  - Consolidated Product Owner decisions D070 through D101 in `docs/decisions.md`.
  - Reconciled historical decisions (D028, D029, D037, D039, D046, D047, D052, D057, D069).
  - Authored complete iteration documentation suite (`scope.md`, `functional-specification.md`, `technical-specification.md`, `acceptance.md` with 45 criteria, and `backlog.md`).
  - Extended `ROADMAP.md` through Final v1.0.0 and post-release.

## [0.3.0] - 2026-12-13

### Added
- **Final Tile Information Refinement, Regression Coverage & v0.3.0 Release (I03-REL01)**:
  - Implemented optional functional tile descriptions ([D068](docs/decisions.md#d068-optional-functional-tile-descriptions)) in `TileDefinition` (`has_description()`) and `TileInformation`.
  - Removed visually obvious and redundant descriptions from all four current tile definitions (`house`, `straight_road`, `road_curve`, `road_end`), keeping illustrations and explicit statistics as primary visual communicators.
  - Updated `TileInformation` to completely hide description labels and eliminate reserved layout space when definitions have no description, keeping cards compact and visually aligned across acquisition and replacement modals.
  - Registered future 5-tier tile rarity requirement ([D069](docs/decisions.md#d069-tile-rarity)) in architectural decisions and `ROADMAP.md` (I09+).
  - Restored comprehensive behavioral regression coverage in `tests/test_match_screen.gd`: added genuine user-driven end-to-end match loop without direct reserve injection, road network construction and strict edge connectivity through UI, double-click protection on end-turn, and optional description fixtures.
  - Prepared release documentation for `v0.3.0` milestone (`docs/releases/v0.3.0.md`).
  - Rebuilt standalone Windows playable candidate `v0.3.0` at `build/windows/Triumvirat.exe` with verified provenance manifest, passing smoke test, and Full HD visual review captures.
- **Personal Reserve Interface & Playable Integration (I03-P04)**:
  - Replaced legacy unlimited construction catalog and redundant `Construire` toggle button with a 2 × 3 personal reserve grid and occupancy counter (`Réserve (X/6)`) in `ConstructionPanel`.
  - Implemented direct placement activation upon clicking an occupied reserve slot when placement allowance remains available (D067).
  - Implemented immediate candidate switching when clicking another occupied slot.
  - Implemented consultation mode after placement allowance exhaustion (allowance = 0), allowing inspection of owned tiles without board highlights (D066).
  - Migrated `BoardView` to authoritative reserve-slot placement (`select_reserve_slot`, `try_place_from_reserve`), enforcing exact slot identity, reserve revision verification, and array compaction safety.
  - Integrated `TileInformation` into the sidebar card with localized empty-selection guidance state when no slot is active.
  - Extended CSV localization with French and English strings for reserve occupancy, empty slots, phase labels, turn controls, and placement feedback.
  - Built standalone Windows playable candidate `v0.3.0` at `build/windows/Triumvirat.exe` with verified provenance manifest, passing smoke test, and Full HD visual review captures.
  - Added automated tests for reserve presentation, exact slot identity, duplicate definitions, allowance exhaustion, and end-to-end match loop (75 GDScript tests, 2,080 assertions, 12 Python asset tests, 53 of 55 acceptance criteria verified).
- **Standard Tile Acquisition & Replacement Modals with Localization (I03-P03)**:
  - Implemented standard acquisition modal (`AcquisitionModal`) presenting three distinct proposals with real-time compatibility badges (D060, D061, D065).
  - Implemented dedicated replacement modal (`ReplacementModal`) for full-reserve replacement with discard slot selection and non-rerolling cancellation (D058, D059).
  - Added native Godot CSV translation foundation (`src/i18n/translations.csv`) supporting French default and English fallback (D063).
  - Implemented strict modal input isolation blocking underlying board clicks and camera navigation during modal display.
  - Remote CI run `49129350052` verified; Product Owner approved.
- **Acquisition & Reserve Domain Engine (I03-P02)**:
  - Extended `MatchController` with turn phase tracking (`TurnPhase.ACQUISITION`, `TurnPhase.ACTIONS`).
  - Extended `PlayerState` with slot-based personal reserve (capacity 6, detached snapshots, compaction semantics, and stale selection protection).
  - Implemented uniform random sampling without replacement for 3 distinct proposals with injectable `RandomNumberGenerator`.
  - Implemented conditional anti-blocking guarantee (D039) ensuring at least one placeable tile when the active player has no legal moves.
  - Remote CI run `49127498453` verified.
- **Standard Tile Acquisition & Personal Reserve Specifications (I03-P01)**:
  - Consolidated approved game design decisions `D054` through `D067` in `docs/decisions.md`.
  - Authored iteration scope, functional specification, technical specification, backlog, and acceptance criteria for Iteration `I03`.
  - Remote CI run `49122435223` verified; Product Owner approved.

## [0.2.0] - 2026-12-13

### Added
- **Iteration Closure & Repository Versioning (I02-REL01)**:
  - Formally completed `I02-VAL01` and closed Iteration `I02` as the `v0.2.0` milestone.
  - Recorded Product Owner hands-on playtest approval of the standalone Windows executable.
  - Updated documentation, acceptance criteria, backlog, roadmap, and release notes for `v0.2.0`.
  - Prepared annotated tag `v0.2.0` and clean standalone release build.
- **Playable Four-Tile Connectivity (I02-P04)**:
  - The production construction panel shows all four catalog entries. Switching entries updates the active preview and eligibility without consuming placement allowance.
  - The hovered candidate shows a four-pixel red segment on each incompatible contacting edge reported by the engine.
  - Removed the unused adjacency-only validation fallback and added production input tests for road building, economic victory and restart.
- **Production Road Tiles (I02-P03)**:
  - Integrated the three owner-supplied road assets with centered 32-pixel contacts, shared seam material and the approved grassland substrate.
  - Added reproducible asset preparation, road composition previews, and a Godot test for texture loading, opacity and cardinal contact pixels.
  - Recorded the I02-P02 technical review and CI result. Product Owner visual approval of the roads is pending.
- **Core Tile Connectivity & 4-Tile Catalog (I02-P02)**:
  - Extended `TileDefinition` with 4 cardinal edge properties (`edge_north`, `edge_east`, `edge_south`, `edge_west`), directions enum, offsets, opposite mapping, and accessor methods.
  - Authored declarative `.tres` resources under `src/data/tiles/` for `house.tres`, `straight_road.tres`, `road_curve.tres`, and `road_end.tres`.
  - Expanded `TileCatalog` with deterministic catalog enumeration (`get_all_definitions()`), definition lookup and existence checks, duplicate/invalid rejection, and instance isolation.
  - Implemented structured `PlacementDiagnostics` exposing placement validity, bounds, occupancy, allowance, friendly neighbor, match preconditions, and all mismatched contacting directions.
  - Extended `PlacementValidator` to enforce strict edge matching against all occupied orthogonal neighbors (friendly and opponent).
  - Integrated diagnostics into `MatchController` (`get_placement_diagnostics`, single authoritative validation path, and detached presentation snapshots).
  - Added 9 new unit tests (49 total GDScript tests, 1,269 assertions) covering catalog validation, edge topology, multi-neighbor diagnostics, and a representative legal road sequence.
  - Applied P01 review corrections (R01–R06).
- **Tile Connectivity Specifications & Target Design Consolidation (I02-P01)**:
  - Registered approved target game design decisions `D033` through `D053` in `docs/decisions.md`.
  - Consolidated distinction between target game design (6 edge types, 3-offer drafting, personal reserve of 6, provinces, abilities), implemented baseline (`v0.1.0`), and `I02` scope.
  - Specified four-edge connectivity model: two physical edge types (`Grass`, `Road`), four immutable cardinal edges, strict edge matching against all occupied neighbors (friendly and opponent), and zero-resource road economics.
  - Defined minimal four-tile catalog: House (`house`), Straight Road (`straight_road`), Road Curve (`road_curve`), and Road End (`road_end`).
  - Authored shared road-edge artwork contract for cross-tile visual continuity (32px road width centered at coordinate 64, contacting span 48..80).
  - Authored complete iteration documentation: scope (`docs/iterations/I02/scope.md`), functional specification (`docs/iterations/I02/functional-specification.md`), technical specification (`docs/iterations/I02/technical-specification.md`), task backlog (`docs/iterations/I02/backlog.md`), and acceptance criteria (`docs/iterations/I02/acceptance.md`).
  - Updated `ROADMAP.md` indicative sequence, `STATUS.md`, and recorded `v0.1.0` release CI verification.

## [0.1.0] - 2026-12-13

### Added
- **Iteration Closure & Repository Versioning (I01-REL01)**:
  - Formally closed Iteration `I01` as the first playable prototype milestone (`v0.1.0`).
  - Recorded Product Owner hands-on playtest acceptance of the complete gameplay loop, art direction, vertical edge scrolling, and quit actions.
  - Established lightweight Git versioning conventions: Semantic Versioning (`vMAJOR.MINOR.PATCH`), annotated tags for approved milestones, and `develop`/`master` branch management.
  - Prepared version tags: historical foundation tag `v0.0.1-pre` (commit `a1cf711827fafe4048a141f5766d773659ac25a4`) and first playable prototype tag `v0.1.0`.
  - Added professional dynamic badges, gameplay guide, vision separation, and build/run instructions to `README.md`.
  - Prepared pre-release notes for GitHub Release `v0.1.0 — First Playable Prototype`.
  - Consolidated D022 operational rebuild convention in canonical documentation.
- **Final Playtest Corrections & Validation (I01-VAL01)**:
  - Configured default borderless fullscreen startup (`display/window/size/mode=3` / `Window.MODE_FULLSCREEN`), eliminating Windows taskbar obstruction and restoring bottom-edge camera scrolling access while preserving seamless OS focus switching.
  - Added French `Quitter le jeu` button in ConstructionPanel secondary action area and VictoryModal overlay, cleanly terminating the application via `get_tree().quit()` with testable `quit_handler` injection.
  - Enriched Gameplay First principles in `WORKFLOW.md` and `docs/decisions.md` (D015), prioritizing playable increments and deferring nonessential polish to a dedicated phase while preserving engineering quality and AAA ambition.
  - Added focused unit test coverage in `tests/test_project_settings.gd` and `tests/test_match_screen.gd` (40 GDScript tests, 1,088 assertions).
  - Rebuilt and verified canonical standalone Windows executable (`build/windows/Triumvirat.exe`).
  - Recorded I01-P05 code review and CI verification (run #49083118784), and Product Owner acceptance of the initial art direction and full gameplay loop.
- **Complete Playable Match (I01-P05)**:
  - The production startup opens a two-player match with a French HUD, House construction panel, and restartable victory overlay.
  - Added production-scene integration tests covering GUI dispatch, both winners, and successive matches.
  - Delivered and playtested internal Windows candidate version `0.1.0` with authoritative Windows provenance, verified promotion rollback, and a production resource filter.
- **Interactive Board and Camera (I01-P04)**:
  - Added a reusable clipped board viewport with bounded edge scrolling, numbered ownership markers, and authoritative placement highlighting and preview.
  - Added a standalone Windows review scene with temporary turn and restart controls, plus headless presentation tests.
  - Recorded the I01-P03 technical review and remote CI success. Product Owner artistic approval is pending.
- **Initial Pixel-Art Assets (I01-P03)**:
  - Integrated AI-generated medieval pixel-art production tiles: empty grassland terrain (`assets/tiles/ground.png`) and House building (`assets/tiles/house.png`).
  - Normalized both assets to exact 128 × 128 PNG RGBA specification using Lanczos resampling; validated via `tools/assets/validate_assets.py --profile tile`.
  - Archived raw source images in `assets/raw/` (`ground.png`, `house.png`).
  - Implemented representative board preview generator (`tools/assets/create_board_preview.py`) producing full 12 × 12 compositions at native (100%) and 50% display scales in `build/previews/`.
  - Created standalone Godot asset review scene (`src/scenes/review/asset_review.tscn`) displaying standalone tiles and a 4 × 4 preview grid with Nearest-neighbor filtering.
  - Added unit test coverage in `tests/test_production.gd` verifying engine texture loading and dimensions (26 tests, 589 assertions).
  - Verified remote CI success for I01-P02 (run #49025821117).
- **Minimal Gameplay Engine (I01-P02)**:
  - Added deterministic two-player match initialization, territorial House placement, manual turns, gold production, victory, and restart.
  - Added the declarative Maison tile and headless tests for both winners, stale commands, reentrancy, and restart.
  - Recorded I01-P01 review acceptance and corrected the gameplay and technical specifications.
- **First Playable Prototype Specifications & I00 Closure (I01-P01)**:
  - Formally closed Iteration `I00` with explicit Product Owner approval and successful remote CI verification (run #49020661232).
  - Registered approved game design decisions `D023` through `D032` in `docs/decisions.md` (12×12 board, empty starting grid, single House building, symmetrical starting positions, contiguous orthogonal placement, start-of-turn gold production, 20 gold victory threshold, placement preview/interaction, manual turn completion, and Full HD three-zone UI).
  - Authored comprehensive iteration documentation for `I01`: scope (`docs/iterations/I01/scope.md`), functional specification (`docs/iterations/I01/functional-specification.md`), technical specification (`docs/iterations/I01/technical-specification.md`), task backlog (`docs/iterations/I01/backlog.md`), and acceptance criteria (`docs/iterations/I01/acceptance.md`).
  - Recorded deferred technical review observations from `I00` for resolution during `I01-VAL01`.

## [0.0.1-pre] - 2026-12-12

### Added
- **Final Foundation Validation and Build Hardening (I00-VAL01)**:
  - Enforced mandatory validation gate in `tools/build/build_windows.ps1` by removing `-SkipValidation` and executing `validate.ps1 -RequireAll` prior to export.
  - Implemented consistent staged pair generation and validation: staged manifest (`build-info.json`) is generated and verified before build promotion.
  - Implemented safe build promotion with automatic rollback: preserves previous functional build pair on promotion failure and prevents overwriting with broken builds.
  - Added non-destructive running game instance check without terminating active Product Owner processes.
  - Enabled dynamic build identification: automatically discovers project name, version, iteration, and task from `project.godot` and `STATUS.md`, with optional CLI overrides.
  - Added `config/version="0.0.1-pre"` to `project.godot` and added test coverage in `tests/test_project_settings.gd` (7 tests, 24 assertions).
  - Enhanced repository hygiene check (Step 7e in `tools/validation/validate.ps1`) to verify that all required development scripts (`tools/`) are tracked or staged in Git.
  - Introduced strict `-RequireAll` mode and transparent partial validation reporting (`OVERALL RESULT: PASSED (PARTIAL)`) in `tools/validation/validate.ps1`.
  - Hardened GitHub Actions CI workflow (`.github/workflows/validate.yml`) with UTF-8 environment variable export and quoted paths.
  - Delivered updated standalone Windows playtest executable at `build/windows/Triumvirat.exe` (104.22 MB) with verified provenance manifest, passing headless and graphical smoke tests.
- **Build Reproducibility and CI Fix (I00-P05-F01)**:
  - Root-anchored `/build/` in `.gitignore`, allowing `tools/build/build_windows.ps1` to be tracked while keeping generated binaries excluded.
  - Created root-level `requirements.txt` (`Pillow==12.1.1`) resolving GitHub Actions pip cache failure.
  - Enhanced CI workflow (`.github/workflows/validate.yml`) to use dependency manifest caching and prefer console-capable Godot executable for headless validation.
  - Enhanced `tools/validation/validate.ps1` with multiline Godot error detection, dynamic test count reporting, and staged/unstaged hygiene checks.
- **Windows Playtest Executable & CI (I00-P05)**:
  - Delivered first standalone Windows executable (`build/windows/Triumvirat.exe`, 104.22 MB, embedded PCK).
  - Created automated build pipeline with staging and safe rollback (`tools/build/build_windows.ps1`).
  - Configured Windows release export preset in `export_presets.cfg`.
  - Generated build provenance manifest (`build/windows/build-info.json`).
  - Configured GitHub Actions CI workflow (`.github/workflows/validate.yml`).
  - Created Windows build and export technical guide (`docs/technical/build-and-export.md`).
- **Full HD Reference Resolution (I00-P04, D021)**: Configured 1920 × 1080 (16:9) logical design resolution in `project.godot`, `docs/decisions.md`, and `docs/art/art-direction.md`.
- **Permanent Windows Playtest Executable Policy (I00-P04, D022)**: Mandated deliverable at `build/windows/Triumvirat.exe` on every completed iteration before owner playtesting (`WORKFLOW.md`, `AGENTS.md`, `docs/decisions.md`).
- **Headless GDScript Test Runner (I00-P04)**: Implemented native, dependency-free SceneTree test runner (`tests/test_runner.gd`) and assertion base (`tests/test_case.gd`).
- **Initial Project Test Coverage (I00-P04)**: Created automated tests for project settings (`tests/test_project_settings.gd`) and main scene loading/nodes (`tests/test_main_scene.gd`).
- **Python/Pillow Asset Validation Tooling (I00-P04)**: Created `tools/assets/validate_assets.py` with tile profile (128x128 square RGBA) and unit test suite (`tests/test_validate_assets.py`).
- **Unified Automated Validation Command (I00-P04)**: Created `tools/validation/validate.ps1` orchestrating diagnostics, headless import, GDScript tests, asset checks, smoke tests, and git hygiene.
- **Technical Validation Documentation (I00-P04)**: Created `docs/technical/validation.md`.
- **Review Observations R01 & R02 (I00-P04)**: Addressed skills restoration hash semantics in `docs/technical/development-environment.md` and enforced strict Godot reference version checking (`4.7.2.stable.official.ed1daf0bf`) in `tools/environment/doctor.ps1`.
- **Godot Project Initialization (I00-P03)**: Initialized root-level `project.godot` configured for Godot 4.7.2, GL Compatibility renderer, and Nearest-neighbor texture filtering.
- **Minimal Application Startup Scene (I00-P03)**: Created `src/scenes/main/main.tscn` and `src/scenes/main/main.gd` featuring clean neutral styling and a procedural 16x16 pixel-art test pattern to verify integer scaling and aspect-ratio retention.
- **Repository Architecture (I00-P03)**: Established standardized directory layout (`src/core`, `src/scenes`, `src/ui`, `src/data`, `assets/tiles`, `assets/ui`, `assets/fonts`, `assets/audio`, `tests/`) using `.gitkeep`.
- **Environment Diagnostics Tooling (I00-P02)**: Created `tools/environment/doctor.ps1` for automated, portable environment inspection with default, detailed, and JSON output modes.
- **AI Tooling & Progressive Context Loading (I00-P02)**: Created `docs/technical/ai-tooling.md` establishing the 7-tier context loading model (L0–L6), Codebase Memory MCP usage policies, Context7 lookups, and Caveman evaluation.
- **Development Environment Guide (I00-P02)**: Created `docs/technical/development-environment.md` detailing required and optional tools, fresh Windows reproduction steps, and an inventory of selected external skills.
- **Context & Token Efficiency Rules (I00-P02)**: Updated `AGENTS.md` with explicit operational practices to prevent context bloat while preserving diagnostic rigor.
- **Project Governance & Workflow (I00-P01)**: Established canonical project workflow, role distributions, iteration lifecycle, and definition of done in `WORKFLOW.md`.
- **AI Agent Guidance (I00-P01)**: Created operational instructions and constraints for Codex and Gemini CLI in `AGENTS.md` and integrated Gemini CLI config in `GEMINI.md`.
- **Foundational Documentation (I00-P01)**:
  - `README.md`: Repository entry point and architecture overview.
  - `ROADMAP.md`: Multi-iteration development roadmap from prototype to stabilization.
  - `STATUS.md`: Operational project state tracking.
  - `docs/vision.md`: Product vision, confirmed mechanics, and unresolved design topics.
  - `docs/decisions.md`: Canonical register of approved architectural and design decisions (`D001`–`D020`).
  - `docs/art/art-direction.md`: Visual guidelines for medieval pixel art, resolution targets, and animation strategy.
  - `docs/art/asset-pipeline.md`: AI asset generation pipeline, technical validation rules, and iteration budget.
  - `docs/iterations/I00/`: Scope, backlog, acceptance criteria, and prompt records for iteration `I00`.
- **Git Configuration (I00-P01)**:
  - Configured `.gitignore` to track project-specific skills (`.agents/skills/triumvirat-*/`) while ignoring external skills and engine temporary files.
  - Initialized integration branch `develop`.

### Changed
- **Dynamic Startup Scene (I00-P04)**: Updated `src/scenes/main/main.gd` and `main.tscn` to query project viewport settings dynamically, removing obsolete hardcoded 1280x720 references.
- **Governance Alignment (I00-P02)**: Updated `docs/vision.md` to remove unapproved commitment postponing multiplayer until after version 1.0, preserving its status as an unresolved design and scheduling topic.
