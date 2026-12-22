# Iteration I07 — Acceptance Criteria: Provinces & Regional Rewards

This document establishes the authoritative, measurable acceptance criteria for Iteration `I07` (`v0.7.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

---

## 1. Map Topology and Province Definitions
- [ ] **AC-MAP-01**: Exactly twelve predefined provinces are registered and cover all 144 cells of the reference 12 × 12 grid without gaps.
- [ ] **AC-MAP-02**: Every province forms a strictly connected orthogonal component (4-way adjacency); disconnected or diagonal-only provinces are rejected.
- [ ] **AC-MAP-03**: Province definitions are disjoint: no cell belongs to more than one province.
- [ ] **AC-MAP-04**: Map validation rejects incomplete, overlapping, empty, or disconnected province map configurations.
- [ ] **AC-MAP-05**: Province size distribution conforms to the reference map: four small provinces (5 cells each), five medium provinces (11 cells each), and three large provinces (23 cells each).

## 2. Territorial Control and Activation
- [ ] **AC-CTRL-01**: Control is granted immediately when a player owns strictly more than 50% of total province cells: $\lfloor \text{cell\_count} / 2 \rfloor + 1$.
- [ ] **AC-CTRL-02**: The control denominator is always total province cells, not currently occupied cells.
- [ ] **AC-CTRL-03**: A province remains neutral when no player holds an absolute majority or when ownership is tied.
- [ ] **AC-CTRL-04**: A controlled province is inactive and produces zero resources as long as at least one constituent cell remains empty.
- [ ] **AC-CTRL-05**: A controlled province transitions to productive state when 100% of its cells are occupied, regardless of whether the final cell was placed by the controller or by an opponent.
- [ ] **AC-CTRL-06**: Full occupancy without an absolute majority leaves the province neutral and unproductive.
- [ ] **AC-CTRL-07**: No one-time or immediate conquest reward is credited upon gaining control or activating production.

## 3. Production and Resolution Ordering
- [ ] **AC-PROD-01**: Productive provinces credit their configured resource rewards (Gold, Military Power, Faith, or mixed combinations) during the controlling player's end-of-turn resolution.
- [ ] **AC-PROD-02**: Provincial production is credited exclusively to the controlling player; opponent tiles within the province yield no provincial rewards to the opponent.
- [ ] **AC-PROD-03**: Resolution order strictly follows: (1) Ordinary building production, (2) Eligible provincial production, (3) Due bank interest, (4) Victory evaluation, (5) Turn transition or victory modal.
- [ ] **AC-PROD-04**: Provincial Gold production is added to the treasury before Bank interest is evaluated and correctly compounds interest.
- [ ] **AC-PROD-05**: Provincial rewards produce exactly one gain record per productive province per eligible turn; no duplicate rewards are generated.
- [ ] **AC-PROD-06**: `forecast_turn_production` purely and accurately incorporates expected provincial yields and resulting bank interest without mutating match or RNG state.

## 4. Territorial Presentation and Visualization Modes
- [ ] **AC-PRES-01**: Continuous external ownership boundaries wrap orthogonally connected groups of tiles owned by the same player, with zero internal borders between same-owner tiles.
- [ ] **AC-PRES-02**: Permanent player-number squares (`1`, `2`) are completely removed from occupied tiles on the board.
- [ ] **AC-PRES-03**: Campaign View displays full pixel-art building illustrations, discreet province boundaries, and subtle controller-based background tinting.
- [ ] **AC-PRES-04**: Coincident province boundaries and player ownership boundaries remain clearly distinguishable in Campaign View.
- [ ] **AC-PRES-05**: Province View completely hides building illustrations, emphasizing province boundaries, solid controller fill colors (Blue=P1, Red=P2, Gray=Neutral), and reward icons.
- [ ] **AC-PRES-06**: Construction mode and tile placement are disabled while Province View is active.
- [ ] **AC-PRES-07**: The view automatically returns to Campaign View at the beginning of each player's turn.
- [ ] **AC-PRES-08**: Switching visualization modes is strictly presentation-only, consuming zero actions and leaving match state, placement allowances, and RNG unaltered.

## 5. Segmented Occupation Indicators and Inspection
- [ ] **AC-UI-01**: In Province View, each province displays a compact segmented occupation bar showing Player 1 cells, Player 2 cells, empty cells, and a majority threshold marker.
- [ ] **AC-UI-02**: The segmented indicator clearly distinguishes an exact 50% tie from an absolute majority.
- [ ] **AC-UI-03**: Segmented occupation bars are hidden in Campaign View.
- [ ] **AC-UI-04**: Clicking a province opens a dedicated sidebar inspection view displaying province name, size, majority threshold, control state, occupation breakdown, and resource rewards.

## 6. Feedback and Game Feel
- [ ] **AC-JUICE-01**: Transitioning a province to productive state triggers a polished ~1.5s visual activation animation (luminous wave from triggering tile, boundary illumination, reward reveal) without blocking gameplay or camera controls.
- [ ] **AC-JUICE-02**: The activation animation highlights all constituent tiles within the province, including tiles owned by an opponent, and does not illuminate unrelated cells outside the province.
- [ ] **AC-JUICE-03**: Recurring provincial production briefly pulses the province and spawns floating resource pops at the centroid during end-of-turn cascade step 2.
- [ ] **AC-JUICE-04**: Total end-of-turn production presentation (buildings, provinces, bank interest) remains bounded within the established <= 2.5s budget at normal animation scale.

## 7. Lifecycle, Localization, and Pipeline
- [ ] **AC-LIFE-01**: Authoritative match restart clears all province controller assignments, resets occupation bars, cancels pending activation tweens, and restores the initial clean board state.
- [ ] **AC-I18N-01**: All twelve province names, inspection labels, and view toggle controls are fully localized in French and English via `translations.csv`.
- [ ] **AC-REG-01**: All existing I01–I06 gameplay rules, drafting, merchant transactions, building abilities, forecasts, and tri-pillar victory paths pass without regression.
- [ ] **AC-PIPE-01**: Unified validation (`tools/validation/validate.ps1 -RequireAll`) passes with 0 exit code.
- [ ] **AC-PIPE-02**: Product Owner formal visual review and hands-on standalone executable approval for v0.7.0.
