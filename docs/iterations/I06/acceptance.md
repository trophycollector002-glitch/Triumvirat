# Iteration I06 — Acceptance Criteria: Tri-Pillar Victory Paths

This document establishes the authoritative, measurable acceptance criteria for Iteration `I06` (`v0.6.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

As of `I06-VAL01`, **all 25 of 25 criteria are verified**. The unified gate passed with 170 GDScript tests, 4,538 assertions, and 24 Python tests. The composable victory presentation (`VictoryModal`), adaptive production cascade with Bank wave (D143), three-resource HUD, real-time forecasts, multi-resource costs and yields with `ResourceAmountsBar`, full user-driven multi-turn integration scenarios (Economic, Military, Religious), controller-level coverage for all 7 victory paths, and all 10 Product Owner manual playtest criteria are fully satisfied.

---

## 1. Domain and Resources
- [x] **AC-DOM-01**: Players start with configured initial balances, defaulting to 0 for gold, military power, and faith.
- [x] **AC-DOM-02**: Configurable independent victory thresholds exist for each resource, defaulting to 100.
- [x] **AC-DOM-03**: Mixed-resource construction using synthetic test definitions correctly triggers atomic deduction: success strictly decreases all specified resources, whereas insufficient balance for ANY required resource aborts the placement completely with zero mutations.
- [x] **AC-DOM-04**: Mixed-resource production correctly outputs the exact configured resource type per tile, maintaining deterministic chronological ordering across all categories.
- [x] **AC-DOM-05**: Detached player and match state snapshots prevent caller mutation from affecting authoritative resource balances or match state.
- [x] **AC-DOM-06**: Multi-resource affordability diagnostics identify overall validity and report every specific insufficient resource with required and available/missing amounts.

## 2. Catalog and New Tiles
- [x] **AC-CAT-01**: Exactly 11 production tile definitions are registered.
- [x] **AC-CAT-02**: `barracks` costs 3 gold, produces +2 military power, requires no road connection, has fixed orientation 0, and has 4 Grass edges.
- [x] **AC-CAT-03**: `church` costs 3 gold, produces +2 faith, requires no road connection, has fixed orientation 0, and has 4 Grass edges.
- [x] **AC-CAT-04**: Standard free draft and the General Market merchant catalog sample correctly from all 11 definitions. The Materials Merchant and Merchants Guild catalogs remain unaffected. *(Note: Standard draw samples 3 distinct proposals among 11 definitions without replacement, yielding approximately 27.3% uniform sampling probability per definition; reserve capacity is 6).*
- [x] **AC-CAT-05**: Merchant transactions for all definitions (including `barracks` and `church` at 2 gold) remain strictly gold-only.

## 3. Resolution and Victory Evaluation
- [x] **AC-RES-01**: Bank interest exclusively rounds and multiplies the gold balance without affecting military or faith.
- [x] **AC-RES-02**: Immediate production eligibility allows `barracks` and `church` to yield +2 of their respective resources on the very turn they are constructed.
- [x] **AC-RES-03**: The match cleanly evaluates all 7 possible victory combinations strictly after the final stage of end-of-turn resolution.
- [x] **AC-RES-04**: Authoritative match restart restores the configured starting balances and thresholds (including custom configurations), clears all victory trackers, and resets turn state cleanly.
- [x] **AC-RES-05**: Production forecasts calculate expected gains for Gold, Military, and Faith using authoritative production rules without mutating any match, player, periodic counter, or RNG state.

## 4. Presentation and UI
- [x] **AC-UI-01**: The player HUD clearly displays three distinct, horizontal resource trackers per player with appropriate visual identities (Golden coin, Red swords, Purple faith symbol).
- [x] **AC-UI-02**: HUD forecasts perfectly replicate authoritative resolution outcomes for all three resources simultaneously, correctly scaling progress extensions without applying side-effect mutations.
- [x] **AC-UI-03**: Tile Information and merchant modal cards dynamically expose non-zero mixed-resource placement costs while hiding zero values, with red warning typography explicitly matching the insufficient resource.
- [x] **AC-UI-04**: Construction spending and end-of-turn production spawn correctly colored floating pops (e.g. Red `-3` for military, Purple `+2` for faith).

## 5. Playability and Integration
- [x] **AC-INT-01**: A composable victory modal honors the explicit pillars satisfied (e.g., visually distinguishing an Economic + Military win from a pure Faith win) with appropriate localized text.
- [x] **AC-INT-02**: Existing D022 regression suites for modal isolation, stale commands, placement highlights, rotation, and reserve replacements pass fully.
- [x] **AC-INT-03**: Complete user-driven integration tests reach victory using separate Economic, Military, and Religious playlines, with separate explicit coverage ensuring all 11 definitions are verified across the test suite without requiring every individual match to use all 11 definitions. *(Note: Multi-turn integration scenarios exercise authoritative controller command sequences and verify resulting victory presentation; they are not fully GUI-driven end-to-end input simulations. The mixed-resource construction test executes an actual placement transaction, while its merchant interruption test simulates the deduction event to validate presentation synchronization. Standalone manual playtest by Product Owner confirmed full hands-on gameplay loop).*

## 6. Pipeline and Sign-Off
- [x] **AC-PIPE-01**: Unified validation (`tools/validation/validate.ps1 -RequireAll`) passes successfully with 0 exit code.
- [x] **AC-PIPE-02**: Product Owner formal visual review, automated test count verification, and hands-on standalone executable approval for v0.6.0. All 10 manual playtest criteria approved (animation fluidity, dense production cascade, resource counters, tile information, economic/military/religious/combined victories, restart, quit). Unified validation passing 100% (170 GDScript tests, 4,538 assertions, 24 Python asset tests).
