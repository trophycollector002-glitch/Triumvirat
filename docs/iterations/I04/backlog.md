# Iteration I04 — Backlog: Economy & Target Turn Lifecycle

This backlog tracks the tasks required to implement and deliver the fourth playable milestone of **Triumvirat** (`v0.4.0`).

---

## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I04-P01`** | Economy, target turn lifecycle & updated roadmap specifications | **Reviewed and approved** (CI 49154016442) | [prompts/I04-P01.md](prompts/I04-P01.md) |
| **`I04-P02`** | Economy and turn lifecycle domain | **Reviewed and approved** (CI 49379230441) | [prompts/I04-P02.md](prompts/I04-P02.md) |
| **`I04-P03`** | Conditional and periodic production domain | **Reviewed and approved** (CI 49385599719) | [prompts/I04-P03.md](prompts/I04-P03.md) |
| **`I04-P04`** | Economic tile assets (Trading Post & Bank) | **Reviewed and approved** | [prompts/I04-P04.md](prompts/I04-P04.md) |
| **`I04-P04B`** | Selective pre-placement rotation | **Reviewed and approved** (CI 49399019146) | [prompts/I04-P04B.md](prompts/I04-P04B.md) |
| **`I04-P05`** | Economy interface and inspection | **Reviewed and approved** (CI 49642032440) | [prompts/I04-P05.md](prompts/I04-P05.md) |
| **`I04-P06`** | Resource feedback and complete playable integration | **Reviewed and approved** (CI 49647776038) | [prompts/I04-P06.md](prompts/I04-P06.md) |
| **`I04-REL01`** | Iteration closure and v0.4.0 release versioning | **Completed and approved** (CI 49650086018) | [prompts/I04-REL01.md](prompts/I04-REL01.md) |

---

## Task Details

### I04-P01: Economy, Target Turn Lifecycle & Updated Roadmap Specifications
- **Scope**:
  - Consolidate approved decisions `D070` through `D101` in `docs/decisions.md`.
  - Reconcile historical decisions (`D028`, `D029`, `D037`, `D039`, `D046`, `D047`, `D052`, `D057`, `D069`).
  - Author iteration scope (`docs/iterations/I04/scope.md`), functional specification (`docs/iterations/I04/functional-specification.md`), and technical specification (`docs/iterations/I04/technical-specification.md`).
  - Establish measurable acceptance criteria (`docs/iterations/I04/acceptance.md`) and task backlog (`docs/iterations/I04/backlog.md`).
  - Update `ROADMAP.md` (extensible sequence I04 through Final v1.0.0 and post-release).
  - Correct residual `I03` documentation inconsistencies and record deferred regression observation.
  - Update `STATUS.md`.
- **Deliverables**: Complete documentation suite for iteration `I04`. (Documentation-only task; no code changes, no executable rebuild).
- **Status**: In Progress.

### I04-P02: Economy and Turn Lifecycle Domain
- **Scope**:
  - Implement the target 3-phase lifecycle in `MatchController`: `TurnPhase.DRAW`, `TurnPhase.ACTIONS`, `TurnPhase.RESOLUTION` ([D046](../../decisions.md#d046-target-turn-lifecycle)).
  - Remove the anti-blocking guarantee override ([D099](../../decisions.md#d099-remove-anti-blocking-guarantee)); implement pure uniform random sampling without replacement.
  - Make standard drawing strictly free (cost 0) ([D070](../../decisions.md#d070-free-drawing-and-paid-placement)).
  - Implement paid construction in `try_place_from_reserve`: enforce affordability, deduct cost atomically, decrement placement allowance ([D077](../../decisions.md#d077-configurable-base-construction-cost)).
  - Shift production execution to end-of-turn resolution ([D046](../../decisions.md#d046-target-turn-lifecycle), [D093](../../decisions.md#d093-chronological-resolution-by-category)); grant immediate production eligibility to newly constructed tiles ([D047](../../decisions.md#d047-immediate-production-eligibility)).
  - Configure starting gold to 0 and victory threshold to 100 ([D075](../../decisions.md#d075-starting-gold), [D084](../../decisions.md#d084-configurable-victory-threshold)).
  - Preserve four existing tile definitions baseline.
- **Deliverables**: Domain engine updates and comprehensive unit tests.
- **Status**: Planned.

### I04-P03: Conditional and Periodic Production Domain
- **Scope**:
  - Create definitions for `Trading Post` (cost 4, +3 gold conditional) and `Bank` (cost 8, 5% interest periodic) ([D078](../../decisions.md#d078-i04-economic-catalog)).
  - Implement single-neighbor road connection check with `ANY` owner mode ([D089](../../decisions.md#d089-definition-specific-production-conditions), [D090](../../decisions.md#d090-configurable-neighbor-ownership)).
  - Track instance placement sequence numbers for deterministic ordering ([D081](../../decisions.md#d081-multiplicative-interest-and-placement-order)).
  - Track instance periodic cycle progress (advancing on owner turn, placement turn is turn 1) ([D079](../../decisions.md#d079-individual-periodic-production-cycles)).
  - Implement deterministic compounding interest with integer half-up rounding ([D080](../../decisions.md#d080-interest-calculation-base), [D081](../../decisions.md#d081-multiplicative-interest-and-placement-order), [D082](../../decisions.md#d082-integer-resources-and-rounding)).
  - Implement shared pure calculation function producing `ProductionResolutionResult` and read-only income forecast ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
- **Deliverables**: Domain extension and unit tests covering compounding boundary cases.
- **Status**: Reviewed and approved. Commit `73cfdbc53ddba94944d5603aabd82e4b1e8df91e` passed [CI #49385599719](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49385599719).

### I04-P04: Economic Tile Assets
- **Scope**:
  - Prepare and integrate the owner-supplied `trading_post.png` (128 × 128 opaque PNG RGBA, 32px South road seam).
  - Prepare and integrate the owner-supplied `bank.png` (128 × 128 opaque PNG RGBA, four Grass edges).
  - Preserve existing palette, medieval pixel-art direction, and grass tile density.
  - Run Pillow normalization and Python asset validation.
- **Deliverables**: Two validated tile assets and associated `.tres` texture references, deterministic preparation, review previews, and updated [asset pipeline](../../art/asset-pipeline.md#i04-economic-tile-preparation).
- **Status**: Technically verified. Product Owner visual approval pending.
- **At I04-P04**: The six canonical orientations had Grass North edges. Its technical preview used a rotated Straight Road texture. I04-P04B resolves this with a production 90° orientation.

### I04-P04B: Selective Pre-Placement Rotation

- **Scope**: Road-only orientation metadata and seven prebuilt textures, rotation controls, effective edges for placement and production, draw compatibility across orientations, and the P03-F01 snapshot and restart correction.
- **Deliverables**: Production-catalog Trading Post regression, orientation and camera regressions, contact sheet and standalone development candidate at `build/windows/Triumvirat.exe`. The previous stable executable and manifest are archived byte-for-byte in `build/windows/v0.3.0-stable/`.

### I04-P05: Economy Interface and Inspection
- **Scope**:
  - Update draw modal cards with construction cost and red unaffordable highlight ([D098](../../decisions.md#d098-construction-cost-in-draw-cards)).
  - Update draw terminology to « `Pioche` », « `Choisir` », and « `Passer la pioche` » ([D070](../../decisions.md#d070-free-drawing-and-paid-placement)).
  - Implement unaffordable reserve tile consultation without activating placement mode ([D087](../../decisions.md#d087-unaffordable-reserve-tile-consultation)).
  - Implement top HUD income forecast (`Current / 100 (+Predicted)`) and progress bar extension ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
  - Implement clicking board tiles to open sidebar inspection ([D091](../../decisions.md#d091-board-state-visualization-and-inspection), [D092](../../decisions.md#d092-sidebar-tile-inspection)).
  - Implement visual desaturation of disconnected Trading Posts ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
  - Implement discrete square cycle indicators on Banks ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
  - Complete French and English translations for all new elements.
- **Deliverables**: Updated GUI scenes, localization table, and presentation tests.
- **Deferred P03 review findings**:
  - `P03-F02` Guarantee arithmetic safety for configurable interest rates.
  - `P03-T01` Simplify the legacy Variant-based production API.
  - `P03-T02` Derive localized economic presentation values from definition metadata.
- **Status**: Reviewed and approved. On 2026-12-15 the Product Owner approved all ten playtest points against `2f04ede0d76096e7666c68821fadf1a046eebd85`. [CI #49642032440](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49642032440) passed. The baseline recorded 96 GDScript tests, 2,674 assertions, 15 Python tests, 48/55 verified criteria, and a Windows v0.4.0 development candidate.
- **P05-F01**: Minor follow-up assigned to I04-P06 to distinguish fixed and rotatable definitions in the no-compatible-cell message.

### I04-P06: Resource Feedback and Complete Playable Integration
- **Scope**:
  - Correct P05-F01 in French and English. Only the rotatable definition's no-compatible-cell message suggests rotation. D108 precedence is preserved.
  - Implement floating gain pops (`+X`) and spending pops (`-X`) with vertical rise and fade out ([D085](../../decisions.md#d085-production-pop-and-fade-out), [D097](../../decisions.md#d097-construction-spending-feedback)).
  - Implement bounded progressive treasury interpolation during resolution ([D086](../../decisions.md#d086-animated-end-of-turn-resolution)).
  - Implement resolution-phase input restrictions: camera and inspection enabled, mutations blocked ([D094](../../decisions.md#d094-read-only-interaction-during-resolution)).
  - Complete the full genuine user-driven end-to-end scene test covering draw through victory, restart, and quit.
  - Execute full regression validation.
  - Export standalone Windows playable candidate `v0.4.0` at `build/windows/Triumvirat.exe` with provenance manifest.
- **Deliverables**: End-to-end integrated match scene, animated feedback, and playable Windows candidate.
- **Status**: Locally validated. The strict pipeline passed with 100 GDScript tests, 3,081 assertions and 15 Python tests. The seeded scene test used all six production definitions and a 20-gold victory threshold. A separate playthrough used the standalone Windows UI and the default 100-gold threshold. It reached 101 gold in round 16, restarted and exited with code 0.
- **Evidence**: `build/previews/i04-p06/` contains French and English Full HD animation captures and a recording. The verified playable candidate and provenance are under `build/windows/`. See the [acceptance checklist](acceptance.md) for the evidence and remaining sign-off.

### I04-REL01: Iteration Closure and v0.4.0 Release Versioning
- **Scope**:
  - Execute full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Verify all acceptance criteria in `docs/iterations/I04/acceptance.md`.
  - Conduct Product Owner hands-on playtest on the standalone candidate.
  - Synchronize `develop` and `master` branches (fast-forward merge).
  - Create annotated Git tag `v0.4.0`.
  - Rebuild clean standalone Windows executable (`working_tree_dirty = false`).
  - Prepare release notes (`docs/releases/v0.4.0.md`).
- **Deliverables**: Tagged release milestone, clean binary, and release documentation.
- **Status**: Completed and approved. Remote CI run [#49650086018](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49650086018) passed on release commit `b2648e95c965988e328e91ccade0d2a012a843bd`. Tag `v0.4.0` verified. Release executable and manifest verified with SHA-256 `38C1C3B4CCADD5774AD9293EDE0543EE704191623622890D49EAD04B7AA79ED6` and `working_tree_dirty = false`.
