# I06 — Tri-Pillar Victory Paths: Scope

## 1. Goal
Introduce the core tri-pillar resource and victory system (Gold, Military power, and Faith) and provide the foundational elements to win the game through three distinct strategic paths, while avoiding excessive complexity or unrelated mechanics.

## 2. Included
- Typed multi-resource integer representation (Gold, Military power, Faith) in the domain.
- Two new production tile definitions: `barracks` and `church`.
- Integration of `barracks` and `church` into the standard free draft and the General Market catalogs.
- Expansion of the Player HUD to display three simultaneous resource trackers (balance, threshold, forecast progress, and distinct icons).
- Generalization of construction costs to support multiple resources with atomic deductions.
- Generalization of tile production to support multiple resources.
- Generalization of the floating negative and positive pop animations for all three resources (distinct colors and icons).
- Evaluation of all seven possible victory combinations at the end of the turn.
- A composable, personalized victory presentation screen honoring the specific paths satisfied.
- Integration tests ensuring all new mechanics are robust.

## 3. Excluded
- Opponent tile destruction (deferred).
- Ownership conversion (deferred).
- Provinces or regional rewards (deferred).
- Defensive mechanics (deferred).
- Additional merchant archetypes beyond the three established in I05.
- Additional production buildings beyond `barracks` and `church`.
- Tile rarity or weighted drafting probability configurations.
- AI opponents.
- Artifacts, experience, or unlocks.
- Campaign infrastructure.
- Main menu redesign or advanced graphical effects.
- Generic ability or economy frameworks.
- Unrelated refactoring.
