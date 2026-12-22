# I07 — Provinces & Regional Rewards: Scope

## 1. Goal
Introduce the core provincial and regional rewards system (targeting version 0.7.0): partition the reference 12 × 12 board into twelve predefined irregular provinces, implement absolute-majority territorial control and full-occupancy production activation, integrate recurring multi-resource regional yields into the end-of-turn resolution sequence, provide dual board visualization modes (Campaign and Province views), render continuous outer ownership boundaries while removing individual player-number badges, and deliver polished activation and recurring production feedback.

## 2. Included
- Declarative province data model (`ProvinceDefinition`, `ProvinceMap`) and map partition validation (all 144 cells assigned, no overlaps, orthogonal connectivity).
- Reference map partition with exactly twelve predefined irregular provinces (4 small, 5 medium, 3 large).
- Absolute-majority control logic (`floor(size / 2) + 1`) and full-occupancy production activation (100% constituent cells occupied by any player).
- Three distinct province lifecycle states: Neutral, Controlled (inactive), and Controlled and Productive.
- Recurring provincial production of Gold, Military Power, and/or Faith credited during eligible controller end-of-turn resolution.
- Authoritative resolution ordering: ordinary building production -> eligible provincial production -> due bank interest -> victory evaluation -> turn transition / victory.
- Compounding of provincial gold into bank interest calculations and pure read-only forecast integration.
- Continuous external ownership boundaries around orthogonally connected same-owner tiles, removing permanent player-number squares.
- Discreet province boundaries and subtle controller-based province background tinting in Campaign View.
- Strategic Province View completely hiding building illustrations, emphasizing province boundaries, territorial control colors, reward icons, and occupation progress.
- Compact segmented occupation indicator bars in Province View displaying P1, P2, empty cell counts, majority thresholds, and control status.
- Province inspection sidebar panel displaying name, size, majority count, control state, current occupation, and reward breakdown.
- Polished, non-blocking territorial activation feedback (~1.5s luminous wave, boundary illumination, and reward reveal) upon transition to productive state.
- Restrained recurring provincial production feedback integrated into the existing adaptive cascade, preserving the <= 2.5s total resolution budget.
- Automatic view reset to Campaign View at the beginning of each player turn.
- Comprehensive domain, presentation, and lifecycle regression tests.
- Native bilingual French and English localization.

## 3. Excluded
- Opponent tile replacement, destruction, or contestation (explicitly deferred to I08).
- Military attacks or direct armed conflict (deferred to I08).
- Religious conversions or cultural annexation (deferred to I08).
- Defensive fortifications or counter-attack mechanics (deferred to I08).
- Procedural province generation or dynamic map layouts (I07 uses one predefined reference map).
- New building tile definitions or additional merchant archetypes.
- New resource currencies or modifier types.
- Tile rarity models or drafting probability adjustments (deferred to I09).
- AI opponents (deferred to I10).
- Persistent artifacts, progression profiles, or campaign map exploration (deferred to I11–I13).
- Major UI theme redesign or speculative visual effects frameworks.
- Unrelated refactoring of existing validated I01–I06 systems.
