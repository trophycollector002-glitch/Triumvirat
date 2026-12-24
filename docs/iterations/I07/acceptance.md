# Iteration I07 — Acceptance Criteria: Provinces & Regional Rewards

This document establishes the authoritative, measurable acceptance criteria for Iteration `I07` (`v0.7.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

---

## 1. Map Topology and Province Definitions
- [x] **AC-MAP-01**: Exactly twelve predefined provinces are registered and cover all 144 cells of the reference 12 × 12 grid without gaps (verified by `test_reference_map_integrity_and_validation` and `test_canonical_reference_map_exhaustive_fixture_and_anchor_stability` in `tests/test_province_engine.gd`).
- [x] **AC-MAP-02**: Every province forms a strictly connected orthogonal component (4-way adjacency); disconnected or diagonal-only provinces are rejected (verified by `test_reference_map_integrity_and_validation` and `test_partition_validation_rejections`).
- [x] **AC-MAP-03**: Province definitions are disjoint: no cell belongs to more than one province (verified by `test_reference_map_integrity_and_validation` and `test_partition_validation_rejections`).
- [x] **AC-MAP-04**: Map validation rejects incomplete, overlapping, empty, or disconnected province map configurations (verified by `test_partition_validation_rejections` and `test_province_map_validation_lifecycle_and_diagnostics`).
- [x] **AC-MAP-05**: Province size distribution conforms to the reference map: four small provinces (5 cells each), five medium provinces (11 cells each), and three large provinces (23 cells each) (verified by `test_reference_map_integrity_and_validation` and `test_canonical_reference_map_exhaustive_fixture_and_anchor_stability`).

## 2. Territorial Control and Activation
- [x] **AC-CTRL-01**: Control is granted immediately when a player owns strictly more than 50% of total province cells: $\lfloor \text{cell\_count} / 2 \rfloor + 1$ (verified by `test_majority_threshold_odd_and_even_sizes` and `test_control_requires_absolute_majority_of_total_cells`).
- [x] **AC-CTRL-02**: The control denominator is always total province cells, not currently occupied cells (verified by `test_control_requires_absolute_majority_of_total_cells`).
- [x] **AC-CTRL-03**: A province remains neutral when no player holds an absolute majority or when ownership is tied (verified by `test_fully_occupied_province_without_majority_is_neutral` and `test_control_requires_absolute_majority_of_total_cells`).
- [x] **AC-CTRL-04**: A controlled province is inactive and produces zero resources as long as at least one constituent cell remains empty (verified by `test_production_activation_requires_full_occupancy` and `test_genuine_public_commands_multi_turn_integration`).
- [x] **AC-CTRL-05**: A controlled province transitions to productive state when 100% of its cells are occupied, regardless of whether the final cell was placed by the controller or by an opponent (verified by `test_production_activation_requires_full_occupancy`, `test_opponent_placement_emits_activation_with_correct_controller`, and `test_genuine_public_commands_multi_turn_integration`).
- [x] **AC-CTRL-06**: Full occupancy without an absolute majority leaves the province neutral and unproductive (verified by `test_fully_occupied_province_without_majority_is_neutral`).
- [x] **AC-CTRL-07**: No one-time or immediate conquest reward is credited upon gaining control or activating production (verified by `test_no_immediate_activation_reward` and `test_genuine_public_commands_multi_turn_integration`).

## 3. Production and Resolution Ordering
- [x] **AC-PROD-01**: Productive provinces credit their configured resource rewards (Gold, Military Power, Faith, or mixed combinations) during the controlling player's end-of-turn resolution (verified by `test_mixed_resource_provincial_production_and_gain_records` and `test_genuine_public_commands_multi_turn_integration`).
- [x] **AC-PROD-02**: Provincial production is credited exclusively to the controlling player; opponent tiles within the province yield no provincial rewards to the opponent (verified by `test_recurring_provincial_production_to_controller_only` and `test_genuine_public_commands_multi_turn_integration`).
- [x] **AC-PROD-03**: Resolution order strictly follows: (1) Ordinary building production, (2) Eligible provincial production, (3) Due bank interest, (4) Victory evaluation, (5) Turn transition or victory modal (verified by `test_provincial_gold_compounds_into_bank_interest` and `test_discriminating_bank_interest_compounding_threshold`).
- [x] **AC-PROD-04**: Provincial Gold production is added to the treasury before Bank interest is evaluated and correctly compounds interest (verified by `test_provincial_gold_compounds_into_bank_interest` and `test_discriminating_bank_interest_compounding_threshold`).
- [x] **AC-PROD-05**: Provincial rewards produce exactly one gain record per productive province per eligible turn; no duplicate rewards are generated (verified by `test_mixed_resource_provincial_production_and_gain_records` and `test_discriminating_bank_interest_compounding_threshold`).
- [x] **AC-PROD-06**: `forecast_turn_production` purely and accurately incorporates expected provincial yields and resulting bank interest without mutating match or RNG state (verified by `test_production_forecast_purity_and_equivalence` and `test_discriminating_bank_interest_compounding_threshold`).

## 4. Territorial Presentation and Visualization Modes
- [x] **AC-PRES-01**: Continuous external ownership boundaries wrap orthogonally connected groups of tiles owned by the same player, with zero internal borders between same-owner tiles (verified by `test_single_occupied_cell_has_four_external_edges`, `test_adjacent_same_owner_cells_have_no_shared_internal_edge`, `test_irregular_and_concave_territory_corners_meet_cleanly`, and `test_diagonal_only_contact_does_not_merge_territories` in `tests/test_territorial_presentation.gd`).
- [x] **AC-PRES-02**: Permanent player-number squares (`1`, `2`) are completely removed from occupied tiles on the board (verified by `test_permanent_player_number_squares_are_removed` in `tests/test_territorial_presentation.gd`).
- [x] **AC-PRES-03**: Campaign View displays full pixel-art building illustrations, discreet province boundaries, and subtle controller-based background tinting (verified by `test_controlled_province_applies_controller_tint`, `test_neutral_province_tint_is_fully_transparent`, and review screenshots `01_initial_board_neutral_provinces.png`, `04_controlled_incomplete_province.png`).
- [x] **AC-PRES-04**: Coincident province boundaries and player ownership boundaries remain clearly distinguishable in Campaign View (verified by inward boundary inset `BOUNDARY_INSET = 3.0` vs 0px dashed seam lines and `test_shared_borders_between_opposing_players_preserve_both_sides`).
- [ ] **AC-PRES-05**: Province View completely hides building illustrations, emphasizing province boundaries, solid controller fill colors (Blue=P1, Red=P2, Gray=Neutral), and reward icons (pending I07-P04).
- [ ] **AC-PRES-06**: Construction mode and tile placement are disabled while Province View is active (pending I07-P04).
- [ ] **AC-PRES-07**: The view automatically returns to Campaign View at the beginning of each player's turn (pending I07-P04).
- [ ] **AC-PRES-08**: Switching visualization modes is strictly presentation-only, consuming zero actions and leaving match state, placement allowances, and RNG unaltered (pending I07-P04).

## 5. Segmented Occupation Indicators and Inspection
- [ ] **AC-UI-01**: In Province View, each province displays a compact segmented occupation bar showing Player 1 cells, Player 2 cells, empty cells, and a majority threshold marker (pending I07-P04).
- [ ] **AC-UI-02**: The segmented indicator clearly distinguishes an exact 50% tie from an absolute majority (pending I07-P04).
- [ ] **AC-UI-03**: Segmented occupation bars are hidden in Campaign View (pending I07-P04).
- [ ] **AC-UI-04**: Clicking a province opens a dedicated sidebar inspection view displaying province name, size, majority threshold, control state, occupation breakdown, and resource rewards (pending I07-P04).

## 6. Feedback and Game Feel
- [ ] **AC-JUICE-01**: Transitioning a province to productive state triggers a polished ~1.5s visual activation animation (luminous wave from triggering tile, boundary illumination, reward reveal) without blocking gameplay or camera controls (domain signal contract, committed state, and reentrancy protection verified by `test_province_activated_signal_emission` and `test_province_activated_notification_integrity_and_reentrancy`; visual presentation pending I07-P05).
- [ ] **AC-JUICE-02**: The activation animation highlights all constituent tiles within the province, including tiles owned by an opponent, and does not illuminate unrelated cells outside the province (pending I07-P05).
- [ ] **AC-JUICE-03**: Recurring provincial production briefly pulses the province and spawns floating resource pops at the centroid during end-of-turn cascade step 2 (pending I07-P05).
- [ ] **AC-JUICE-04**: Total end-of-turn production presentation (buildings, provinces, bank interest) remains bounded within the established <= 2.5s budget at normal animation scale (presentation scheduler compatibility verified by `test_presentation_scheduler_compatibility_with_province_records`; visual polish pending I07-P05).

## 7. Lifecycle, Localization, and Pipeline
- [x] **AC-LIFE-01**: Authoritative match restart clears all province controller assignments, resets occupation bars, cancels pending activation tweens, and restores the initial clean board state (verified by `test_restart_clears_activations_and_resets_provinces`).
- [ ] **AC-I18N-01**: All twelve province names, inspection labels, and view toggle controls are fully localized in French and English via `translations.csv` (12 province names registered; UI labels pending I07-P04).
- [x] **AC-REG-01**: All existing I01–I06 gameplay rules, drafting, merchant transactions, building abilities, forecasts, and tri-pillar victory paths pass without regression (verified: 210 GDScript tests, 5,385 assertions).
- [x] **AC-PIPE-01**: Unified validation (`tools/validation/validate.ps1 -RequireAll`) passes with 0 exit code.
- [ ] **AC-PIPE-02**: Product Owner formal visual review and hands-on standalone executable approval for v0.7.0.
