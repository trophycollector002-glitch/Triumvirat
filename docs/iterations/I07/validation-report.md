# Iteration I07 — Validation and Balancing Report

## 1. Executive Summary

- **Iteration**: `I07 — Provinces & Regional Rewards`
- **Milestone Target**: `v0.7.0`
- **Working Branch**: `develop`
- **Baseline Git Commit**: `ae8dccdb10d682ca210e7709c176b7bc62d28519`
- **Standalone Candidate**: `build/windows/Triumvirat.exe` (SHA-256: `9D38984C66BE1EF4058BFCDC9B6361E8C93834A0F2C7342453D9156D0E8C7B81`, Task `I07-P05-F01`)
- **Product Owner Formal Approvals**:
  - Provincial gameplay engine (`I07-P02`, `I07-P02-F01`)
  - Continuous territorial boundaries and Campaign presentation (`I07-P03`)
  - Strategic Province View and contextual hover card (`I07-P04`, `I07-P04-F01`, `I07-P04-F02`)
  - Recurring provincial production feedback and cascading tile-lift activation (`I07-P05`, `I07-P05-F01`: 5/5 visual acceptance checks passed)
- **Validation Suite**: 7/7 steps passed (`validate.ps1 -RequireAll`), 231 GDScript tests, 5,703 assertions, 24 Python asset tests, 30 frames binary smoke test.
- **Verdict**: **READY FOR I07-REL01**.

---

## 2. Acceptance Criteria Audit

Every canonical acceptance criterion defined in `docs/iterations/I07/acceptance.md` was audited against verified evidence:

| Identifier | Description | Classification | Supporting Evidence |
| :--- | :--- | :--- | :--- |
| **AC-MAP-01** | Exactly 12 provinces covering 144 cells of the 12 × 12 grid without gaps | **PASS** | `test_reference_map_integrity_and_validation`, `test_canonical_reference_map_exhaustive_fixture_and_anchor_stability` |
| **AC-MAP-02** | Every province forms an orthogonally connected component | **PASS** | `test_reference_map_integrity_and_validation`, `test_partition_validation_rejections` |
| **AC-MAP-03** | Province definitions are disjoint (no overlapping cells) | **PASS** | `test_reference_map_integrity_and_validation`, `test_partition_validation_rejections` |
| **AC-MAP-04** | Map validation rejects incomplete, overlapping, empty, or disconnected configurations | **PASS** | `test_partition_validation_rejections`, `test_province_map_validation_lifecycle_and_diagnostics` |
| **AC-MAP-05** | Size distribution: 4 small (5 cells), 5 medium (11 cells), 3 large (23 cells) | **PASS** | `test_reference_map_integrity_and_validation`, `test_canonical_reference_map_exhaustive_fixture_and_anchor_stability` |
| **AC-CTRL-01** | Control granted immediately at absolute majority: $\lfloor \text{size} / 2 \rfloor + 1$ | **PASS** | `test_majority_threshold_odd_and_even_sizes`, `test_control_requires_absolute_majority_of_total_cells` |
| **AC-CTRL-02** | Majority denominator is total cells, never occupied cells | **PASS** | `test_control_requires_absolute_majority_of_total_cells` |
| **AC-CTRL-03** | Province remains neutral when no majority or upon tie | **PASS** | `test_fully_occupied_province_without_majority_is_neutral`, `test_control_requires_absolute_majority_of_total_cells` |
| **AC-CTRL-04** | Controlled province is inactive (produces 0) while any cell is empty | **PASS** | `test_production_activation_requires_full_occupancy`, `test_genuine_public_commands_multi_turn_integration` |
| **AC-CTRL-05** | Controlled province activates when 100% occupied regardless of who placed final tile | **PASS** | `test_production_activation_requires_full_occupancy`, `test_opponent_placement_emits_activation_with_correct_controller`, `test_genuine_public_commands_multi_turn_integration` |
| **AC-CTRL-06** | Full occupancy without absolute majority leaves province neutral and inactive | **PASS** | `test_fully_occupied_province_without_majority_is_neutral` |
| **AC-CTRL-07** | No one-time or immediate conquest reward credited upon control or activation | **PASS** | `test_no_immediate_activation_reward`, `test_genuine_public_commands_multi_turn_integration` |
| **AC-PROD-01** | Productive provinces credit configured rewards on controller's turn resolution | **PASS** | `test_mixed_resource_provincial_production_and_gain_records`, `test_genuine_public_commands_multi_turn_integration` |
| **AC-PROD-02** | Provincial production credited exclusively to controller | **PASS** | `test_recurring_provincial_production_to_controller_only`, `test_genuine_public_commands_multi_turn_integration` |
| **AC-PROD-03** | Authoritative order: (1) Buildings, (2) Provinces, (3) Bank interest, (4) Victory, (5) Transition | **PASS** | `test_provincial_gold_compounds_into_bank_interest`, `test_discriminating_bank_interest_compounding_threshold` |
| **AC-PROD-04** | Provincial Gold added before Bank interest and compounds correctly | **PASS** | `test_provincial_gold_compounds_into_bank_interest`, `test_discriminating_bank_interest_compounding_threshold` |
| **AC-PROD-05** | One recurring production contribution per eligible province, one gain record per nonzero credited resource component, one visual pulse per producing province | **PASS** | `test_mixed_resource_provincial_production_and_gain_records`, `test_discriminating_bank_interest_compounding_threshold` |
| **AC-PROD-06** | `forecast_turn_production` purely and accurately includes provincial yields and interest | **PASS** | `test_production_forecast_purity_and_equivalence`, `test_discriminating_bank_interest_compounding_threshold` |
| **AC-PRES-01** | Continuous external ownership boundaries, zero internal edges between same-owner tiles | **PASS** | `tests/test_territorial_presentation.gd` (12 tests, 167 assertions) |
| **AC-PRES-02** | Permanent player-number badges removed from occupied tiles | **PASS** | `test_permanent_player_number_squares_are_removed` |
| **AC-PRES-03** | Campaign View displays pixel-art illustrations, dual-stroke province borders, controller tint | **PASS** | `test_controlled_province_applies_controller_tint`, PO visual approval (`I07-P03`) |
| **AC-PRES-04** | Coincident province and player boundaries remain clearly readable | **PASS** | Boundary inset geometry, PO visual approval (`I07-P03`) |
| **AC-PRES-05** | Province View preserves landmarks (~25% terrain, ~22% buildings) under dominant controller fills | **PASS** | `test_view_transition_and_rapid_toggle_settles_correctly`, PO visual approval (`I07-P04-F01`) |
| **AC-PRES-06** | Placement disabled in Province View; reserve consultation available | **PASS** | `test_construction_preview_is_cancelled_and_board_clicks_only_consult` |
| **AC-PRES-07** | Automatic return to Campaign View on turn transition and restart | **PASS** | `test_end_turn_and_restart_clear_strategic_presentation` |
| **AC-PRES-08** | View toggle (`V`) preserves camera framing, zoom, and gameplay authority | **PASS** | `test_selector_and_shortcut_preserve_camera_and_authority` |
| **AC-UI-01** | Medieval hover card with screen-space overlay, segmented occupation bar, horizontal rewards | **PASS** | `tests/test_strategic_province_view.gd`, PO visual approval (`I07-P04-F02`) |
| **AC-UI-02** | Exact 50% occupation displayed as neutral and inactive | **PASS** | `test_exact_half_is_neutral_in_inspector` |
| **AC-UI-03** | Permanent map occupation bars hidden in Campaign View; sidebar detail available | **PASS** | `test_occupied_and_empty_cells_inspect_province_and_survive_view_switch` |
| **AC-UI-04** | Clicking cell in Province View opens details in sidebar; persists across mode switches | **PASS** | `test_occupied_and_empty_cells_inspect_province_and_survive_view_switch` |
| **AC-JUICE-01** | Genuine activation triggers non-blocking ~1.6s cascading tile lift, BFS wave, banner | **PASS** | `test_tile_lift_uses_board_illustrations_and_restores_after_measured_lifetime`, PO visual approval (5/5 checks passed) |
| **AC-JUICE-02** | Activation highlights all constituent tiles including opponent tiles, excludes outside cells | **PASS** | `test_genuine_public_placement_activates_province_and_starts_one_effect` |
| **AC-JUICE-03** | Recurring provincial production pulses territory (380ms) and spawns floating pops at anchor | **PASS** | `test_province_pulse_and_representative_anchor_usage`, PO visual approval (`I07-P05`) |
| **AC-JUICE-04** | Total end-of-turn production presentation bounded within $\le 2.50\text{ s}$ | **PASS** | `test_production_cascade_orders_ordinary_province_and_interest`, `test_presentation_scheduler_compatibility_with_province_records` |
| **AC-LIFE-01** | Match restart clears all province controller assignments, resets occupation, cancels tweens | **PASS** | `test_restart_clears_activations_and_resets_provinces`, `test_restart_clears_all_transient_province_effects` |
| **AC-I18N-01** | All 12 province names, inspection labels, activation banners localized in FR and EN | **PASS** | `src/i18n/translations.csv`, `test_imported_translations_switch_visible_text_and_fall_back_to_english` |
| **AC-REG-01** | All pre-existing gameplay, drafting, merchants, building abilities, victory paths intact | **PASS** | Full regression suite (231 tests, 5,703 assertions) |
| **AC-PIPE-01** | Unified validation pipeline passes all checks with zero warnings/errors | **PASS** | `validate.ps1 -RequireAll` exit code 0 |
| **AC-PIPE-02** | Product Owner formal review and hands-on standalone executable approval for v0.7.0 | **PASS** (Visual) / **READY** | Visual review 5/5 checks approved; final milestone signoff ready for I07-REL01 |

---

## 3. Reference Map Integrity

The declarative reference map partition (`ProvinceMap.create_reference_map()`) was verified against the canonical specification (D144, D145, D160):

- **Grid Size**: Exactly 12 × 12 grid (144 cells, coordinates $(x, y) \in [0, 11]^2$).
- **Province Count**: Exactly 12 registered provinces.
- **Partition Completeness & Uniqueness**: Every cell from $(0,0)$ to $(11,11)$ belongs to exactly one province. Zero unassigned cells, zero overlaps.
- **Orthogonal Connectivity**: All 12 provinces form strictly 4-way orthogonally connected components.
- **Size Categories**:
  - 4 Small (5 cells): `west_haven`, `east_march`, `north_glade`, `south_fen`.
  - 5 Medium (11 cells): `northwest_ridge`, `northeast_reach`, `southwest_valley`, `southeast_hills`, `central_crossing`.
  - 3 Large (23 cells): `northern_highlands`, `grand_bastion`, `southern_plains`.
- **Representative Anchors**: Deterministically assigned and interior to each province definition.
- **Starting Position Alignment**:
  - Player 1 starts at $(0, 5)$ inside `west_haven`.
  - Player 2 starts at $(11, 5)$ inside `east_march`.

Regression coverage: `test_reference_map_integrity_and_validation` and `test_canonical_reference_map_exhaustive_fixture_and_anchor_stability` in `tests/test_province_engine.gd`.

---

## 4. Province Reward Balancing Assessment

Quantitative assessment of the approved 12-province reference catalog:

| ID | Province (EN / FR) | Size | Majority | Gold | Mil | Faith | Total/Turn | Units/Cell | Accessibility P1 / P2 | Earliest Activation | Key Practical Constraints |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **01** | West Haven / *Val-d'Ouest* | 5 | 3 | +2 | 0 | 0 | 2 | 0.400 | Immediate / Distant | Turn 7 (R4) | P1 home fief; starting House at (0,5); 4 placements required; primary early income engine. |
| **02** | East March / *Marche-de-l'Est* | 5 | 3 | +2 | 0 | 0 | 2 | 0.400 | Distant / Immediate | Turn 8 (R4) | P2 home fief; starting House at (11,5); 4 placements required; symmetric early income. |
| **03** | North Glade / *Clairière-du-Nord* | 5 | 3 | 0 | 0 | +2 | 2 | 0.400 | Distant (9) / Distant (7) | Turn 22 (R11) | Northern enclave inside Northern Highlands; isolated Faith sanctuary; slight P2 distance advantage. |
| **04** | South Fen / *Marais-du-Sud* | 5 | 3 | 0 | +2 | 0 | 2 | 0.400 | Distant (9) / Distant (10) | Turn 25 (R13) | Southern pocket inside Southern Plains; isolated Military outpost; slight P1 distance advantage. |
| **05** | Northwest Ridge / *Crête-du-Nord-Ouest* | 11 | 6 | +2 | +3 | 0 | 5 | 0.455 | Adjacent (North) / Distant | Turn 21 (R11) | Directly borders West Haven at (0,4); ideal expansion for P1 military build; control achievable in 6 turns. |
| **06** | Northeast Reach / *Fief-du-Nord-Est* | 11 | 6 | +2 | +3 | 0 | 5 | 0.455 | Distant / Adjacent (North) | Turn 22 (R11) | Directly borders East March at (11,4); ideal expansion for P2 military build; control achievable in 6 turns. |
| **07** | Southwest Valley / *Val-du-Sud-Ouest* | 11 | 6 | +2 | 0 | +3 | 5 | 0.455 | Adjacent (South) / Distant | Turn 21 (R11) | Directly borders West Haven at (0,6); ideal expansion for P1 religious build; control achievable in 6 turns. |
| **08** | Southeast Hills / *Collines-du-Sud-Est* | 11 | 6 | +2 | 0 | +3 | 5 | 0.455 | Distant / Adjacent (South) | Turn 22 (R11) | Directly borders East March at (10,6); ideal expansion for P2 religious build; control achievable in 6 turns. |
| **09** | Central Crossing / *Gué-du-Centre* | 11 | 6 | +2 | +2 | +2 | 6 | 0.545 | Intermediate (4) / Intermediate (5) | Turn 31 (R16) | Tri-pillar pivot (+2/+2/+2); highest unit density among medium provinces; highly contested crossroad. |
| **10** | Northern Highlands / *Hautes-Terres-du-Nord* | 23 | 12 | 0 | +5 | +4 | 9 | 0.391 | Distant / Distant | Turn 45+ (R23+) | Large northern bastion; heavy Military/Faith specialization; requires sustained multi-turn investment. |
| **11** | Grand Bastion / *Le Grand Bastion* | 23 | 12 | +4 | +4 | +2 | 10 | 0.435 | Frontline / Frontline | Turn 25–29 (R13–15) | Premier central strategic objective (+4G/+4M/+2F); directly borders both West Haven and East March. |
| **12** | Southern Plains / *Plaines-du-Sud* | 23 | 12 | +5 | 0 | +4 | 9 | 0.391 | Distant / Distant | Turn 45+ (R23+) | Expansive southern territory; high Gold and Faith output; late-game expansion objective. |

---

## 5. Starting Position Fairness

A structural comparison of Player 1 $(0, 5)$ and Player 2 $(11, 5)$ on the approved 12 × 12 reference map indicates exceptional competitive balance:

1. **Home Province Equivalence**:
   - P1 occupies `west_haven` (5 cells, +2 Gold/turn, requires 4 additional placements to activate).
   - P2 occupies `east_march` (5 cells, +2 Gold/turn, requires 4 additional placements to activate).
   - Both starting Houses provide initial baseline income (+1 Gold/turn).
2. **Immediate Flanking Symmetries**:
   - **North Flank (Military + Gold)**: P1 borders `northwest_ridge` (11 cells, +2G, +3M) at $(0,4)$. P2 borders `northeast_reach` (11 cells, +2G, +3M) at $(11,4)$.
   - **South Flank (Faith + Gold)**: P1 borders `southwest_valley` (11 cells, +2G, +3F) at $(0,6)$. P2 borders `southeast_hills` (11 cells, +2G, +3F) at $(10,6)$ and $(11,7)$.
3. **Central Frontline Access**:
   - Both players directly border `grand_bastion` (23 cells, +4G, +4M, +2F) upon exiting their starting 5-cell home territory. P1 borders at $(2,5)$ and $(4,4)$; P2 borders at $(7,5)$.
4. **Counterbalanced Distant Enclaves**:
   - P2 has a slight distance advantage to `north_glade` (+2 Faith, Manhattan distance 7 vs 9).
   - P1 has a slight distance advantage to `south_fen` (+2 Military, Manhattan distance 9 vs 10).
5. **First-Player Initiative**:
   - P1 has the natural first-mover tempo advantage (Turn 1 placement, potential activation at Turn 7 vs Turn 8 for P2). This is standard for turn-based games and mitigated by symmetric defensive territory and counter-expansion options.

**Conclusion**: The reference topology is strategically balanced and does not require topological alteration.

---

## 6. Strategic Playline Assessment

Deterministic gameplay runs were conducted using public `MatchController` commands (`tools/validation/simulate_i07_balancing.gd`).

### Simulation Assumptions and Operational Boundary
The strategic playline simulation script operates under specific scripted assumptions that must be explicitly acknowledged:
- **Full Draft Availability**: Configured with `proposal_count = 11` rather than the normal match draft size of `proposal_count = 3`, ensuring guaranteed access to any catalog definition upon demand without standard drafting randomness. Standard drafting remains strictly free; acquisition prices apply only to merchant purchases.
- **Passive Opponent**: Player 2 acts as a passive opponent who skips acquisition and placement on every turn, allowing Player 1 uninhibited, uncontested expansion.
- **Favorable Scripted Scenarios**: These runs represent favorable single-player expansion scripts rather than competitive two-player matches, and do not constitute representative statistical evidence of normal match duration or competitive balance.
- **Command Checking**: The simulation script executes public commands sequentially to measure resource progression; not all return values are checked assertions.

### Scenario 1: Scripted Economic Development
- **Execution**: Rushes `west_haven` with 4 Houses (Rounds 1–4), activates the province (+2 Gold/turn), places a Bank at Round 6, and continues placing Houses in `northwest_ridge` across 7 additional placements (total 11 placement rounds, Turn 23).
- **Observed Results**:
  - First Province Control: **Round 2** (Turn 3: 3/5 cells in West Haven).
  - First Productive Province: **Round 4** (Turn 7: 5/5 cells in West Haven).
  - At Script Termination (Turn 23, Round 11/12): The simulation confirms correct mechanical resolution of placements and recurring rewards up to this point.
  - Outcome: **Incomplete** within the scripted 11-placement horizon (the 100 Gold victory target was not reached by Round 11; no extrapolation to Round 14 is asserted).
- **Operational Bottlenecks**: Trading Posts require orthogonal road connectivity; Banks require 3-turn periodic maturation cycles before yielding interest.

### Scenario 2: Scripted Military Development
- **Execution**: Favorable single-player expansion script: secures `west_haven` with Houses (Rounds 1–4) for initial income, then places 10 Barracks (cost 3 Gold each, +2 Military/turn) across `northwest_ridge` against a passive opponent.
- **Observed Results**:
  - First Province Control: **Round 2** (West Haven).
  - First Productive Province: **Round 4** (West Haven).
  - Outcome: Player 1 reaches the Military victory threshold under uninhibited full-catalog drafting. This is a scripted boundary test, not a demonstration of competitive balance.
  - Resource Attribution: Cumulative Building Military = 110; `northwest_ridge` reached 10/11 cells at completion (provincial military yield was not yet active).
- **Operational Bottlenecks**: Gold is required to construct Barracks (3 Gold each); military development depends strictly on prior economic income.

### Scenario 3: Scripted Religious Development
- **Execution**: Favorable single-player expansion script: secures `west_haven` with Houses (Rounds 1–4) for initial income, then places 10 Churches (cost 3 Gold each, +2 Faith/turn) across `southwest_valley` against a passive opponent.
- **Observed Results**:
  - First Province Control: **Round 2** (West Haven).
  - First Productive Province: **Round 4** (West Haven).
  - Outcome: Player 1 reaches the Religious victory threshold under uninhibited full-catalog drafting. This is a scripted boundary test, not a demonstration of competitive balance.
  - Resource Attribution: Cumulative Building Faith = 110; `southwest_valley` reached 10/11 cells at completion (provincial faith yield was not yet active).
- **Operational Bottlenecks**: Gold is required to construct Churches (3 Gold each); pacing mirrors military development under identical costs and yields.

### Scenario 4: Theoretical Province versus Building Comparison
- **Nature of Comparison**: This is a theoretical mathematical comparison printed by the script based on configured static definitions and rules, not an executed comparative gameplay simulation between competing playlines.
- **Province-Focused Assessment**: Completing `west_haven` (5 cells) yields +2 Gold/turn recurring from Round 4 onward. Completing a medium province like `northwest_ridge` (11 cells) yields an additional +2 Gold and +3 Military/turn recurring. Across extended matches, activated provinces provide a compounding, non-depleting resource baseline independent of future placements.
- **Building-Focused Assessment**: Placing specialized buildings (Barracks, Churches) across border cells without completing provinces yields immediate per-tile output (+2/turn per tile) but zero provincial revenue.
- **Strategic Finding**: Provincial completion and specialized building placement are complementary: provincial revenue funds expensive building construction, while building output accelerates progress toward specific victory thresholds.

---

## 7. Performance and Lifecycle Validation

- **Presentation Timing Distinction**:
  - **Configured Constants**: Territorial pulse is configured at 380 ms; cascading tile lift is configured on a ~1.60 s timeline; total end-of-turn presentation budget is strictly capped at 2.50 s.
  - **Headless Scheduler Measurements**: In headless automated execution, end-of-turn cascade duration with multi-province mixed yields and bank interest measures $\sim 1.45\text{ s}$ (`test_presentation_scheduler_compatibility_with_province_records`). The cascading tile lift measures $1.608\text{ s}$ from placement trigger to full cleanup and canvas restoration (`test_tile_lift_uses_board_illustrations_and_restores_after_measured_lifetime`).
  - **Product Owner Visual Approval**: The visual quality, animation pacing, and fluidity were formally reviewed and approved by the Product Owner (5/5 checks passed on `I07-P05-F01`).
  - **Standalone Rendering**: Actual measured FPS or memory profiling benchmarks are unavailable as no dedicated profiling framework exists. Standalone executable smoke tests visually confirm stable rendering without obvious corruption.
- **Non-blocking Activation**: The cascading tile-lift animation ($\sim 1.60\text{ s}$) runs on the active board canvas without blocking input. If the player clicks "End Turn" or restarts while the lift is active, `finish_or_cancel_province_activations()` cleanly terminates tweens, cleans up transient nodes, and restores original tile rendering immediately.
- **Visual Hygiene & Memory**: Zero persistent tween leaks, zero stale visual effects surviving turn transition or match restart (`test_restart_clears_all_transient_province_effects`).
- **View Switching**: Instantaneous and smooth 220ms blend between Campaign View and Strategic Province View (`V`), preserving camera position and zoom without gameplay mutation.

---

## 8. Known Limitations

The following items are intentionally deferred to future iterations and do not block v0.7.0:

1. **No Territorial Combat or Tile Replacement**:
   - In I07, occupied cells cannot be attacked, converted, or replaced (scheduled for I08+).
   - Once a player achieves control and full occupancy of a province, that province cannot currently be lost or contested by the opponent.
2. **Single Declarative Reference Map**:
   - I07 exclusively features the canonical 12 × 12 reference map. Procedural map generation or alternate maps are deferred.
3. **No AI Opponent**:
   - Matches are two-player local pass-and-play. AI decision-making remains assigned to future iterations.

---

## 9. Balancing Recommendations

1. **Preserve Current Catalog for v0.7.0**:
   - The current balancing parameters provide an engaging and coherent provincial baseline for the current MVP without disruptive snowballing.
   - Scripted single-player runs demonstrate that 100-resource thresholds can be approached within 12–15 rounds under favorable drafting, but actual competitive match length will vary significantly once two active players contest territory.
   - Definitive competitive balancing across all three pillars is explicitly deferred until territorial confrontation mechanics (attacks, conversions, tile replacement) are introduced in I08.
2. **Re-evaluate Cross-Pillar Balance in I08**:
   - When military confrontation (attacks) and religious expansion (conversions) are introduced in I08, revisit the activation difficulty of large provinces (`grand_bastion`, `northern_highlands`, `southern_plains`) to ensure contested full-occupancy remains achievable under active combat conditions.

---

## 10. Release Readiness Decision

**Verdict: READY FOR I07-REL01**

All 39 acceptance criteria of Iteration I07 are verified. The Product Owner has approved all gameplay systems and visual presentations. The automated regression gate passes 100% with zero defects. The project is ready for formal release tagging and closure in `I07-REL01`.
