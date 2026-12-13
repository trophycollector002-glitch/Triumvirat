# Iteration I03 — Backlog: Standard Tile Acquisition & Personal Reserve

This backlog tracks the foundational gameplay tasks required to deliver the third playable milestone of **Triumvirat** (`v0.3.0`).

---

## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I03-P01`** | Standard tile acquisition & personal reserve specifications | **Reviewed and approved** | [prompts/I03-P01.md](prompts/I03-P01.md) |
| **`I03-P02`** | Acquisition & reserve domain engine | **Reviewed and approved** | [prompts/I03-P02.md](prompts/I03-P02.md) |
| **`I03-P03`** | Acquisition & replacement interfaces (with i18n foundation) | **Reviewed and approved** | [prompts/I03-P03.md](prompts/I03-P03.md) |
| **`I03-P04`** | Reserve interface & playable integration | **Reviewed and approved** | [prompts/I03-P04.md](prompts/I03-P04.md) |
| **`I03-REL01`** | Final tile info refinement, regression coverage & v0.3.0 release | **Reviewed and approved** | [prompts/I03-REL01.md](prompts/I03-REL01.md) |

---

## Task Details

### I03-P01: Standard Tile Acquisition & Personal Reserve Specifications
- **Scope**:
  - Consolidate approved decisions `D054` through `D067` in `docs/decisions.md`.
  - Author iteration scope (`docs/iterations/I03/scope.md`), functional specification (`docs/iterations/I03/functional-specification.md`), and technical specification (`docs/iterations/I03/technical-specification.md`).
  - Establish measurable acceptance criteria (`docs/iterations/I03/acceptance.md`) and task backlog (`docs/iterations/I03/backlog.md`).
  - Specify proposal sampling, conditional anti-blocking algorithm, slot-based reserve, and native Godot internationalization architecture.
  - Update `ROADMAP.md` and `STATUS.md`.
  - Absorb small `I02` documentation corrections (record CI run `49117056163`, remove obsolete I07 roadmap note, fix relative decision links in `docs/releases/v0.2.0.md`).
- **Deliverables**: Complete documentation suite for iteration `I03`. (Documentation-only task; no code changes or executable rebuild).
- **Status**: Implemented.

### I03-P02: Acquisition & Reserve Domain Engine
- **Scope**:
  - Extend `MatchController` with turn phase tracking (`ACQUISITION`, `ACTIONS`) and proposal generation.
  - Implement uniform sampling without replacement for 3 distinct proposals.
  - Implement the conditional anti-blocking guarantee algorithm with seedable `RandomNumberGenerator` for deterministic testing.
  - Extend `PlayerState` with slot-based personal reserve (capacity 6, empty/occupied slots, independent selection).
  - Implement acquisition resolution commands: `resolve_acquisition_pick`, `resolve_acquisition_replace`, and `resolve_acquisition_skip`.
  - Integrate reserve placement into `MatchController`: `can_place_from_reserve`, `get_placement_diagnostics_from_reserve`, and `try_place_from_reserve` (atomic board placement, reserve removal, and allowance decrement).
  - Add comprehensive headless GDScript unit test suite covering proposal sampling, anti-blocking scenarios, reserve capacity, replacement, placement, and stale-turn protections.
- **Deliverables**: Core domain implementation and headless tests.
- **Status**: Reviewed and conditionally approved at baseline `8dca2943` ([successful CI run 49127498453](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49127498453)). I03-P03 integrated the reserve revision and authorized diagnostics corrections.

### I03-P03: Acquisition & Replacement Interfaces (with i18n Foundation)
- **Scope**:
  - Establish Godot native CSV internationalization foundation (`res://src/i18n/translations.csv`) with French (`fr`) and English (`en`) support.
  - Implement central `AcquisitionModal` (`src/scenes/match/acquisition_modal.tscn`) displaying three proposal cards with complete information (image, title, stats, cost, real-time compatibility badge).
  - Implement individual acquisition buttons and explicit `Passer l'acquisition` button.
  - Implement dedicated `ReplacementModal` (`src/scenes/match/replacement_modal.tscn`) for full-reserve replacement with discard slot selection, confirmation, and cancel return without reroll.
  - Implement modal input isolation blocking underlying board and HUD clicks.
  - Add component-level integration tests verifying modal flows, compatibility badges, replacement, and localization.
- **Deliverables**: Acquisition and replacement UI scenes, translation files, and UI tests.
- **Status**: Reviewed and approved on remote CI run `49129350052`.

### I03-P04: Reserve Interface & Playable Integration
- **Scope**:
  - Refactor `ConstructionPanel` to display the personal reserve grid (2 × 3 slots) with occupancy counter.
  - Display selected reserve slot details (enlarged illustration, stats, edge layout).
  - Implement direct placement activation upon clicking an occupied reserve slot (when allowance > 0).
  - Remove the redundant `Construire` toggle button.
  - Ensure remaining reserve slots remain selectable for consultation when allowance is 0.
  - Verify complete match flow from initial acquisition through victory, restart, and quit in the production scene.
  - Rebuild and promote the canonical standalone Windows executable (`build/windows/Triumvirat.exe`) with version `0.3.0`.
- **Deliverables**: Integrated sidebar, updated production scene, regression tests, and playable Windows executable.
- **Status**: Reviewed and approved on remote CI run `49133177440`. Product Owner hands-on playtest completed and approved.

### I03-REL01: Final Tile Info Refinement, Regression Coverage and v0.3.0 Release
- **Scope**:
  - Implement optional functional tile descriptions ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)) in `TileDefinition` and `TileInformation`.
  - Remove visually redundant descriptions from `house`, `straight_road`, `road_curve`, and `road_end`.
  - Register future 5-tier tile rarity requirement ([D069](../../decisions.md#d069-tile-rarity)) in decisions and roadmap (I09+).
  - Restore comprehensive behavioral regression coverage in `test_match_screen.gd` (purely interactive end-to-end match loop, road network connectivity, double-click protection, and optional description fixtures).
  - Execute full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Verify 54 of 55 acceptance criteria in `docs/iterations/I03/acceptance.md` (AC-PIPE-14 approved).
  - Prepare release candidate Windows executable (`build/windows/Triumvirat.exe`) with verified provenance manifest.
  - Prepare release notes (`docs/releases/v0.3.0.md`).
- **Deliverables**: Refined presentation, comprehensive regression suite, release candidate executable, and release documentation.
- **Status**: Reviewed and approved. Milestone v0.3.0 released, remote CI run [#49136650100](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49136650100) successful, tag `v0.3.0` created, clean standalone Windows executable delivered.
