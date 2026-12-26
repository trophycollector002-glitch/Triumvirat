# I08 — Territorial Confrontation: Scope

## 1. Goal
Introduce direct tactical confrontation to *Triumvirat* (targeting version `v0.8.0`): deliver military destruction and religious conversion of opponent tiles through tile-based active abilities, persistent physical integrity and religious loyalty gauges, passive additive defensive fortifications, natural and paid recovery mechanics, immediate frontier targeting along shared borders, and sudden-death territorial victory upon total annihilation of an opponent's holdings.

## 2. Included
- **Confrontation Archetypes (D162, D163)**:
  - Military confrontation: consumes Military Power, inflicts physical damage, permanently destroys opponent tiles upon reaching zero integrity, and clears the cell for neutral reuse.
  - Religious confrontation: consumes Faith, inflicts loyalty loss, converts opponent tiles to the attacker upon reaching zero loyalty, preserving building identity and cycle progress while imposing a one-turn active ability delay.
  - Tile-anchored abilities: offensive power, range, cost, and cooldown belong to placed tile instances (no global player-level attacks).
- **Persistent Dual-Gauge Model (D184)**:
  - Two independent persistent gauges per tile instance: Physical Integrity and Religious Loyalty.
  - Maximum values equal intrinsic resistance plus applicable passive defensive bonuses.
  - Damage persists across turns until repaired or converted.
  - Clamping rules prevent indirect destruction or conversion when defensive bonuses change (D190, D191).
- **Authoritative Deterministic Resolution (D165, D199)**:
  - 100% deterministic combat: attack power directly subtracts from target gauge; no dice rolls, hit chances, or critical hits.
  - Read-only detailed preview in inspection panel showing costs, resistances, protection, expected gauges, and outcome.
- **Territorial Frontier Targeting (D196, D197)**:
  - Targets must be opponent-owned, within Manhattan diamond range (D169, D170, D171), and orthogonally adjacent to at least one tile owned by the attacking player.
  - Immediate frontier recalculation following any board mutation (construction, destruction, conversion).
- **Catalog Expansion (11 to 13 Definitions) (D180, D181, D182, D183)**:
  - Existing `barracks` gains military attack ability (Power 2, Range 2, Cost 5 Military, Cooldown 2 owner turns).
  - Existing `church` gains religious influence ability (Power 2, Range 2, Cost 8 Faith, Cooldown 3 owner turns).
  - New `watchtower` (Tour de garde): acquisition 3g, construction 5g, grants +2 military protection over Range 1.
  - New `monastery` (Monastère): acquisition 3g, construction 5g, grants +2 religious protection over Range 1.
  - Authoritative intrinsic resistance catalog for all 13 tile definitions.
- **Passive Additive Defenses (D177, D178, D179)**:
  - Automatic, no-cost protection auras covering orthogonally adjacent allied tiles.
  - Additive stacking without gameplay caps; separate military and religious calculations.
  - Default behavior is no self-protection.
- **Recovery Systems (D185, D186, D187, D188, D189, D192, D193)**:
  - Paid recovery on demand: Gold restores physical integrity (3g/pt); Faith restores religious loyalty (5f/pt); no turn quota or cooldown.
  - Natural periodic recovery: independent cycles per gauge progressing every owner turn, processed at turn start.
- **Territory & Victory Rules (D172, D173, D174)**:
  - Disconnected enclaves remain fully functional without supply line penalties.
  - Starting houses follow normal vulnerability and confrontation rules with no special immunity.
  - Immediate territorial elimination when a player loses their last owned tile.
  - Immediate territorial victory for the surviving player as a fourth distinct victory route.
- **Operational Rules & State Preservation (D168, D194, D195, D201)**:
  - Newly constructed or converted offensive buildings cannot activate on their initial turn (available on next owner turn).
  - Uninhibited action phase: independent offensive activation allowances; attacks and repairs do not consume construction allowance.
  - Damaged buildings retain 100% production, range, power, defense, and merchant utility until destroyed or converted.
- **User Interface & Visual Feedback (D198, D200, D202)**:
  - Inspection-panel offensive workflow with board target highlights and read-only deterministic preview.
  - Hybrid building-state presentation: intact illustrations preserved, discrete damage/weakening overlays, conditional gauges (visible only when damaged), and compact protection indicators.
  - Generic reusable confrontation animations (military impact/collapse, religious weakening/conversion, recovery flashes) without forced camera shake.
- **Full Localization**: Bilingual French and English support for all new buildings, abilities, inspection labels, and previews.

## 3. Excluded
- Randomized hit chance, critical hits, or dice roll confrontation mechanics (strictly deterministic, D165).
- Global player-level attack actions or spellcasting menus (strictly tile-anchored abilities, D163).
- Multiple-target, splash damage, or area-of-effect offensive attacks (strictly single-target in I08, D170).
- Complex range geometries (Chebyshev squares, lines, cones, rings deferred; Manhattan diamond only, D169).
- Line-of-sight algorithms, raycasting, or obstacle occlusion systems (deferred, D171).
- Supply network, road dependency, or capital connectivity requirements for territory survival (deferred, D172).
- Persistent ruins, impassable rubble, or blocked-cell mechanics after destruction (cells become immediately empty, D176).
- Partial damage penalties on building production, defense, or merchant offers (full functionality until death, D201).
- Sabotage, espionage, temporary disabling, or building freezing mechanics.
- Additional tile definitions beyond `watchtower` and `monastery` (catalog strictly capped at 13).
- Autonomous AI opponent decision-making for confrontation (deferred to I10).
- Campaign mode progression, leveling, or persistent artifact modifiers (deferred to I11–I13).
- Bespoke animations for every individual tile definition (generic reusable effects in I08, D202).
- Unrelated redesign of HUD, camera navigation, or existing drafting interfaces.
