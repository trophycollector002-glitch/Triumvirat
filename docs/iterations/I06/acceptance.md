# Iteration I06 — Acceptance Criteria: Tri-Pillar Victory Paths

## 1. Domain and Resources
- [ ] **AC-DOM-01**: Players start with configured initial balances, defaulting to 0 for gold, military power, and faith.
- [ ] **AC-DOM-02**: Configurable independent victory thresholds exist for each resource, defaulting to 100.
- [ ] **AC-DOM-03**: Mixed-resource construction using synthetic test definitions correctly triggers atomic deduction: success strictly decreases all specified resources, whereas insufficient balance for ANY required resource aborts the placement completely with zero mutations.
- [ ] **AC-DOM-04**: Mixed-resource production correctly outputs the exact configured resource type per tile, maintaining deterministic chronological ordering across all categories.

## 2. Catalog and New Tiles
- [ ] **AC-CAT-01**: Exactly 11 production tile definitions are registered.
- [ ] **AC-CAT-02**: `barracks` costs 3 gold, produces +2 military power, requires no road connection, has fixed orientation 0, and has 4 Grass edges.
- [ ] **AC-CAT-03**: `church` costs 3 gold, produces +2 faith, requires no road connection, has fixed orientation 0, and has 4 Grass edges.
- [ ] **AC-CAT-04**: Standard free draft and the General Market merchant catalog sample correctly from all 11 definitions. The Materials Merchant and Merchants Guild catalogs remain unaffected.
- [ ] **AC-CAT-05**: Merchant transactions for all definitions (including `barracks` and `church` at 2 gold) remain strictly gold-only.

## 3. Resolution and Victory Evaluation
- [ ] **AC-RES-01**: Bank interest exclusively rounds and multiplies the gold balance without affecting military or faith.
- [ ] **AC-RES-02**: Immediate production eligibility allows `barracks` and `church` to yield +2 of their respective resources on the very turn they are constructed.
- [ ] **AC-RES-03**: The match cleanly evaluates all 7 possible victory combinations strictly after the final stage of end-of-turn resolution.
- [ ] **AC-RES-04**: Authoritative match reset cleanly zeros all resources, victory trackers, and resets to default configuration values.

## 4. Presentation and UI
- [ ] **AC-UI-01**: The player HUD clearly displays three distinct, horizontal resource trackers per player with appropriate visual identities (Golden coin, Red swords, Purple faith symbol).
- [ ] **AC-UI-02**: HUD forecasts perfectly replicate authoritative resolution outcomes for all three resources simultaneously, correctly scaling progress extensions without applying side-effect mutations.
- [ ] **AC-UI-03**: Tile Information and merchant modal cards dynamically expose non-zero mixed-resource placement costs while hiding zero values, with red warning typography explicitly matching the insufficient resource.
- [ ] **AC-UI-04**: Construction spending and end-of-turn production spawn correctly colored floating pops (e.g. Red `-3` for military, Purple `+2` for faith).

## 5. Playability and Integration
- [ ] **AC-INT-01**: A composable victory modal honors the explicit pillars satisfied (e.g., visually distinguishing an Economic + Military win from a pure Faith win) with appropriate localized text.
- [ ] **AC-INT-02**: Existing D022 regression suites for modal isolation, stale commands, placement highlights, rotation, and reserve replacements pass fully.
- [ ] **AC-INT-03**: Complete user-driven integration tests automatically reach victory using separate Economic, Military, and Religious standalone playlines with all 11 definitions involved.

## 6. Pipeline and Sign-Off
- [ ] **AC-PIPE-01**: Unified validation (`tools/validation/validate.ps1 -RequireAll`) passes successfully with 0 exit code.
- [ ] **AC-PIPE-02**: Product Owner formal visual review, automated test count verification, and hands-on standalone executable approval for v0.6.0.
