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
The Product Owner explicitly approved the I07-P03 Campaign visuals before I07-P04. I07-P04 visual acceptance remains pending.

- [x] **AC-PRES-01**: Continuous external ownership boundaries wrap orthogonally connected groups of tiles owned by the same player, with zero internal borders between same-owner tiles (verified by `test_single_occupied_cell_has_four_external_edges`, `test_adjacent_same_owner_cells_have_no_shared_internal_edge`, `test_irregular_and_concave_territory_corners_meet_cleanly`, and `test_diagonal_only_contact_does_not_merge_territories` in `tests/test_territorial_presentation.gd`).
- [x] **AC-PRES-02**: Permanent player-number squares (`1`, `2`) are completely removed from occupied tiles on the board (verified by `test_permanent_player_number_squares_are_removed` in `tests/test_territorial_presentation.gd`).
- [x] **AC-PRES-03**: Campaign View displays full pixel-art building illustrations, high-contrast dual-stroke province boundaries (4.5px dark backing + 2.5px light warm-neutral dashed line), and subtle controller-based background tinting (verified by `test_controlled_province_applies_controller_tint`, `test_neutral_province_tint_is_fully_transparent`, and review screenshots `01_campaign_view_dual_stroke_boundaries.png`, `04_controlled_incomplete_province.png`).
- [x] **AC-PRES-04**: Coincident province boundaries and player ownership boundaries remain clearly distinguishable in Campaign View (verified by inward boundary inset `BOUNDARY_INSET = 3.0` vs 0px dashed seam lines and `test_shared_borders_between_opposing_players_preserve_both_sides`).
- [x] **AC-PRES-05**: Province View preserves geographic landmarks (terrain ~25%, buildings ~22%) beneath dominant controller fills, hiding tactical outlines/indicators, with a smooth 220ms view blend transition (D154 amendment, verified by `test_view_transition_and_rapid_toggle_settles_correctly` and screenshots `02_province_view_uncluttered_no_hover.png`, `03_province_view_hovered_province_with_card.png`).
- [x] **AC-PRES-06**: Construction mode and tile placement are disabled while Province View is active. Reserve consultation remains available (verified by `test_construction_preview_is_cancelled_and_board_clicks_only_consult`).
- [x] **AC-PRES-07**: The view returns to Campaign at the beginning of each player's turn and on restart (verified by `test_end_turn_and_restart_clear_strategic_presentation`).
- [x] **AC-PRES-08**: Switching leaves gameplay and RNG unaltered and preserves camera framing (verified by `test_selector_and_shortcut_preserve_camera_and_authority` and `test_strategic_wheel_fits_the_board_and_campaign_inherits_the_framing`).

## 5. Segmented Occupation Indicators and Inspection
- [x] **AC-UI-01**: Refined medieval hover information card with fixed screen-space overlay positioning (horizontally centered within visible board viewport, 20px below HUD, independent of camera zoom/scroll, mouse-transparent) displays province identity, horizontal resource production rewards, segmented occupation bar with majority threshold, and activation condition upon hovering (I07-P04-F02, verified by `test_cards_show_mixed_rewards_and_segmented_occupation` and `test_hover_independent_from_click_inspection_and_modal_cleanup`).
- [x] **AC-UI-02**: An exact 50% share leaves the province neutral and its production inactive (verified by `test_exact_half_is_neutral_in_inspector`).
- [x] **AC-UI-03**: Permanent map occupation bars are hidden in Campaign View. A selected province can retain its sidebar details.
- [x] **AC-UI-04**: Clicking an occupied or empty cell in Province View opens the province's details alongside the reserve. Selection persists across mode changes and refreshes as the authoritative state changes (verified by `test_occupied_and_empty_cells_inspect_province_and_survive_view_switch` and `test_same_turn_updates_selected_province_from_inactive_to_productive`).

## 6. Feedback and Game Feel
- [x] **AC-JUICE-01**: Genuine activation triggers one non-blocking ~1.6s tile lift. All constituent illustrations, including opponent tiles and rotated/desaturated assets, move from their board cells in BFS order. The exact contour is accented on landing and the localized banner displays recurring rewards. Drawing is restored after completion, cancellation and restart. Technical evidence comes from `tests/test_province_feedback.gd` and the Campaign/Province captures in `build/previews/i07-p05-f01/`. Product Owner visual approval remains pending.
- [x] **AC-JUICE-02**: The activation animation highlights all constituent tiles within the province, including tiles owned by an opponent, and does not illuminate unrelated cells outside the province (verified by `test_genuine_public_placement_activates_province_and_starts_one_effect`).
- [x] **AC-JUICE-03**: Recurring provincial production briefly pulses the province and spawns floating resource pops at the representative anchor during end-of-turn cascade step 2 (verified by `test_province_pulse_and_representative_anchor_usage` and review screenshot `03_recurring_provincial_production_cascade.png`).
- [x] **AC-JUICE-04**: Total end-of-turn production presentation (buildings, provinces, bank interest) remains bounded within the established <= 2.5s budget at normal animation scale (verified by `test_production_cascade_orders_ordinary_province_and_interest` in `tests/test_province_feedback.gd`).

## 7. Lifecycle, Localization, and Pipeline
- [x] **AC-LIFE-01**: Authoritative match restart clears all province controller assignments, resets occupation bars, cancels pending activation tweens, and restores the initial clean board state (verified by `test_restart_clears_activations_and_resets_provinces` and `test_restart_clears_all_transient_province_effects`).
- [x] **AC-I18N-01**: All twelve province names, inspection labels, activation messages, and view toggle controls are localized in French and English via `translations.csv`.
- [x] **AC-REG-01**: Existing gameplay, drafting, merchant transactions, building abilities, forecasts, and tri-pillar victory paths pass the unified regression suite (230 GDScript tests, 5,663 assertions).
- [x] **AC-PIPE-01**: Unified validation (`tools/validation/validate.ps1 -RequireAll`) passes all seven checks, including 24 Python asset tests.
- [ ] **AC-PIPE-02**: Product Owner formal visual review and hands-on standalone executable approval for v0.7.0.
