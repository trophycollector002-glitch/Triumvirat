# Iteration I05 — Backlog: Tile Abilities & Merchants

This backlog tracks the tasks required to implement and deliver the fifth playable milestone of **Triumvirat** (`v0.5.0`).

---

## Tasks Overview

| Identifier | Description | Status | Reference |
| :--- | :--- | :--- | :--- |
| **`I05-P01`** | Tile abilities & merchant gameplay specifications | **Reviewed and approved** (CI 49900477673) | [prompts/I05-P01.md](prompts/I05-P01.md) |
| **`I05-P02`** | Ability and merchant domain | **Reviewed and approved** (CI 50148077391) | [prompts/I05-P02.md](prompts/I05-P02.md) |
| **`I05-P03`** | Merchant tile assets (General Market, Materials, Guild) | **Reviewed and approved** (CI 50479457198) | [prompts/I05-P03.md](prompts/I05-P03.md) |
| **`I05-P04`** | Merchant UI, commercial modal & inspection | **Implemented** (in review; includes I05-P04-F01) | [prompts/I05-P04.md](prompts/I05-P04.md) |
| **`I05-P05`** | Resource spending feedback & playable integration | Planned | — |
| **`I05-REL01`** | Iteration closure and v0.5.0 release versioning | Planned | — |

---

## Task Details

### I05-P01: Tile Abilities & Merchant Gameplay Specifications
- **Scope**:
  - Consolidate approved decisions `D109` through `D128` in `docs/decisions.md` based on Product Owner questions Q01–Q20.
  - Reconcile historical decisions (`D037`, `D040`, `D041`, `D048`, `D049`, `D070`, `D099`, `D100`, `D102`).
  - Author complete iteration documentation suite (`scope.md`, `functional-specification.md`, `technical-specification.md`, `acceptance.md` with 36 criteria, and `backlog.md`).
  - Update `STATUS.md` and `ROADMAP.md` reflecting active I05 specification work while preserving `v0.4.0` as released baseline.
  - Archive prompt to `docs/iterations/I05/prompts/I05-P01.md`.
- **Deliverables**: Canonical I05 documentation suite.
- **Status**: Reviewed and approved (CI 49900477673).

### I05-P02: Ability and Merchant Domain
- **Scope**:
  - Extend `TileDefinition` with `purchase_price`, `is_merchant`, `merchant_catalog_ids`, and `road_connection_edges`.
  - Extend `TileInstance` with `purchase_allowance` and `merchant_offers`.
  - Generalize `ProductionService.is_road_connected` for multi-edge candidate evaluation.
  - Integrate Merchants Guild +2 ordinary gold yield in `ProductionService` resolution and forecasting.
  - Register definitions `general_market`, `materials_merchant`, and `merchants_guild` in `TileCatalog` (using placeholder references if needed).
  - Implement deterministic offer generation and independent merchant instance allowances in `MatchController`.
  - Implement atomic `try_purchase_from_merchant` transaction adding purchased tiles to the reserve or replacing an existing reserve slot (never directly placing on the board).
  - Implement mutation guard re-entrancy protection for synchronous merchant purchase notifications (I05-P02-F01).
  - Add comprehensive unit tests in `tests/test_merchants_and_abilities.gd`.
- **Deliverables**: Core domain models, transactional APIs, and test suite.
- **Status**: Reviewed and approved (CI 50148077391, commit `7b843cfc82dc193984623c8d3f75c44371ce82a6`).

### I05-P03: Merchant Tile Assets
- **Scope**:
  - Produce three original 128 × 128 pixel-art PNG assets: `general_market.png`, `materials_merchant.png`, and `merchants_guild.png`.
  - Validate exact 32px road seam alignments and cardinal edge types via Python test suite (`validate_assets.py`).
  - Integrate textures into `.tres` resource files with fixed orientation 0°.
  - Preserve approved assets and checksums for existing tiles.
- **Deliverables**: Three validated production textures and Godot resource bindings.
- **Status**: Reviewed and approved (CI 50479457198, commit `a2e94421d7ee53b22ad471c45ad85e4001b4369c`; note: commit message was inadvertently titled `[I05-P04]` but contained exclusively I05-P03 deliverables).

### I05-P04: Merchant UI, Commercial Modal & Inspection
- **Scope**:
  - Create `MerchantModal` (`merchant_modal.tscn` / `.gd`) displaying 3 proposals with dedicated purchase badges, construction costs, and real-time compatibility.
  - Implement full-reserve replacement view within `MerchantModal`.
  - Extend `ConstructionPanel` / `TileInformation` with merchant status, ability description, and « Consulter les offres » button.
  - Render compact 3-state ability indicators (Green / Gray / Amber) in `BoardView`.
  - Hook desaturation shaders for disconnected merchants.
  - Add complete French and English localization entries in `translations.csv`.
  - Transmit captured transaction context directly from `MerchantModal` to `try_purchase_from_merchant` and strengthen UI regression tests (I05-P04-F01).
- **Deliverables**: Commercial UI scenes, board indicator rendering, transaction context hardening, and localization.
- **Status**: Reviewed and approved (Product Owner playtest validated all 10 inspection, indicator, modal, and reserve points).

### I05-P05: Resource Spending Feedback & Playable Integration
- **Scope**:
  - Integrate negative integer floating pops (`-purchase_price`) over merchant cells on successful purchase.
  - Synchronize purchase expenditure with progressive HUD treasury countdown and victory progress bar.
  - Handle overlapping spending animations, successive purchases, and end-of-turn/restart cleanup safely.
  - Implement complete end-to-end user-driven integration test covering all 9 production definitions with zero domain state injection.
  - Deliver standalone Windows development candidate `v0.5.0` at `build/windows/Triumvirat.exe` with verified provenance manifest and passing smoke test.
  - Capture 11 Full HD visual evidence screenshots under `build/previews/i05-p05/`.
- **Deliverables**: Integrated game scene, visual feedback, regression tests, and playable development candidate.
- **Status**: Implemented (in review).

### I05-REL01: Iteration Closure and v0.5.0 Release Versioning
- **Scope**:
  - Execute full unified automated validation suite (`tools/validation/validate.ps1 -RequireAll`).
  - Verify all 36 acceptance criteria in `docs/iterations/I05/acceptance.md`.
  - Conduct Product Owner hands-on playtest on the standalone candidate.
  - Synchronize `develop` and `master` branches (fast-forward merge).
  - Create annotated Git tag `v0.5.0`.
  - Rebuild clean standalone Windows release executable (`working_tree_dirty = false`).
  - Prepare release notes (`docs/releases/v0.5.0.md`).
- **Deliverables**: Tagged release milestone, clean binary, and release documentation.
- **Status**: Completed. All 36/36 criteria verified. PO explicitly authorized closure.
