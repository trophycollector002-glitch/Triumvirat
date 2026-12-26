# Iteration I08 — Acceptance Criteria: Territorial Confrontation

This document establishes the authoritative, measurable acceptance criteria for Iteration `I08` (`v0.8.0`). All criteria must be verified through automated unit/integration tests, visual inspection, or hands-on playtesting before milestone completion.

---

## 1. Offensive Resolution

- [ ] **AC-OFF-01**: All 13 tile definitions declare independent intrinsic Military and Religious resistance values matching the authoritative catalog in D183.
- [ ] **AC-OFF-02**: Placed tiles maintain independent Physical Integrity and Religious Loyalty integer gauges that persist across turns until repaired, naturally recovered, or converted.
- [ ] **AC-OFF-03**: Combat resolution is 100% deterministic: an attack with Power $P$ directly subtracts $P$ from the target's relevant gauge with zero hit chance, critical strike, or random resistance modifiers.
- [ ] **AC-OFF-04**: Activating an offensive ability deducts its fixed cost atomically (5 Military Power for Barracks; 8 Faith for Church) from the active player's treasury upon confirmation.
- [ ] **AC-OFF-05**: An offensive command is atomically rejected if the player lacks sufficient resources, resulting in zero resource spending, zero cooldown triggering, and zero board mutation.
- [ ] **AC-OFF-06**: Newly constructed or converted offensive buildings cannot activate their offensive ability during their construction or conversion turn; their ability becomes available on their next owner turn.
- [ ] **AC-OFF-07**: Ability cooldowns are tracked per placed tile instance and decremented exclusively at the start of the owner's turn, enforcing exact owner-turn interval counting ($T_0 + N$).
- [ ] **AC-OFF-08**: Offensive abilities operate under independent allowances; each available offensive building may be activated once per cooldown cycle without consuming construction allowance.
- [ ] **AC-OFF-09**: Offensive targeting enforces Manhattan diamond geometry ($|x_1 - x_2| + |y_1 - y_2| \le \text{Range}$) without requiring line of sight.
- [ ] **AC-OFF-10**: A target cell is valid if and only if it is occupied by an opponent's tile, within the ability's range and geometry, and orthogonally adjacent to at least one tile owned by the attacking player (Frontier Rule D196).
- [ ] **AC-OFF-11**: Offensive targeting rejects empty cells, allied tiles, and opponent tiles that do not share an orthogonal frontier with an allied tile.
- [ ] **AC-OFF-12**: Frontier target eligibility recalculates immediately following any board mutation (construction, destruction, conversion) within the same turn.
- [ ] **AC-OFF-13**: Invalid, cancelled, stale, or duplicate offensive commands consume no resources, trigger no cooldowns, and leave match state unaltered.
- [ ] **AC-OFF-14**: Hovering a valid target displays a read-only deterministic preview showing target resistances, applicable protection, current/max gauges, expected post-attack gauge, cost, and outcome without mutating match state.

---

## 2. Destruction, Conversion, and Territory

- [ ] **AC-TERR-01**: A military attack reducing a target's Physical Integrity to zero permanently removes the tile from the board.
- [ ] **AC-TERR-02**: A cell vacated by destruction becomes immediately neutral and empty, and is legally available for construction during the same turn subject to standard placement rules and quotas.
- [ ] **AC-TERR-03**: A religious attack reducing a target's Religious Loyalty to zero transfers tile ownership immediately to the attacker while preserving tile definition, coordinates, orientation, intrinsic resistances, production cycle progress, and natural recovery cycle progress.
- [ ] **AC-TERR-04**: Active offensive abilities and merchant purchase abilities on a converted tile are locked until the new owner's next turn.
- [ ] **AC-TERR-05**: Conversion preserves current Physical Integrity (clamped to the new owner's effective maximum) and fully restores Religious Loyalty to the new owner's effective maximum.
- [ ] **AC-TERR-06**: Disconnected enclaves and separated territories remain 100% functional without cascading destruction, ownership loss, or production penalties.
- [ ] **AC-TERR-07**: Starting houses follow standard resistance and attack rules with no special immunity; losing the starting house does not eliminate a player if other owned tiles remain.
- [ ] **AC-TERR-08**: A player is immediately and permanently eliminated the moment they lose their last remaining owned tile on the board.
- [ ] **AC-TERR-09**: When all opponents are eliminated through territorial loss, the sole surviving player immediately wins through Territorial Victory as a fourth victory path.
- [ ] **AC-TERR-10**: Existing three-pillar resource victory evaluations (Gold, Military, Faith) and thresholds remain active and evaluate normally at end-of-turn resolution.

---

## 3. Defensive Protection

- [ ] **AC-DEF-01**: Watchtowers grant +2 Military Protection and Monasteries grant +2 Religious Protection passively to orthogonally adjacent allied tiles (Range 1).
- [ ] **AC-DEF-02**: Military and Religious protection bonuses are calculated and applied independently.
- [ ] **AC-DEF-03**: Applicable defensive bonuses stack additively without a gameplay cap.
- [ ] **AC-DEF-04**: Defensive structures do not protect their own source tile by default (no self-protection).
- [ ] **AC-DEF-05**: Effective maximum gauges and defensive auras recalculate immediately upon building construction, destruction, or conversion.
- [ ] **AC-DEF-06**: When protection changes, current gauge points are clamped to the new effective maximum; increasing protection provides zero free healing; decreasing protection never indirectly destroys or converts a building.

---

## 4. Recovery Mechanics

- [ ] **AC-REC-01**: Placed buildings naturally recover damage according to configured amounts and periods (Roads: disabled; standard buildings: +1 every 4 turns; Barracks/Watchtower: +1 phys / 3 turns, +1 loy / 4 turns; Church/Monastery: +1 phys / 4 turns, +1 loy / 3 turns).
- [ ] **AC-REC-02**: Natural recovery cycles for Physical Integrity and Religious Loyalty are tracked independently per tile instance.
- [ ] **AC-REC-03**: Natural recovery is evaluated and credited at the start of the owner's turn alongside cooldown updates.
- [ ] **AC-REC-04**: Natural recovery cycles start at construction and progress every owner turn, even when gauges are full; combat damage and paid repairs do not reset cycle progress; cycle progress is preserved across conversion.
- [ ] **AC-REC-05**: Paid recovery is available on demand from the inspection panel, costing exactly 3 Gold per restored Physical Integrity point and 5 Faith per restored Religious Loyalty point.
- [ ] **AC-REC-06**: Paid recovery executes as an atomic transaction without global quotas, per-tile quotas, or cooldowns, and does not consume construction allowance; unaffordable requests are rejected atomically.

---

## 5. Existing Gameplay Integration

- [ ] **AC-INT-01**: Damaged or weakened buildings retain 100% of their resource production, offensive power and range, defensive bonuses, merchant offers, and province occupancy until destroyed or converted.
- [ ] **AC-INT-02**: A converted tile produces resources for its new owner during that owner's current end-turn resolution, provided standard production conditions (e.g. road connectivity) are satisfied.
- [ ] **AC-INT-03**: A converted merchant tile discards the former owner's offers and purchasing state; new offers generate for the new owner on their next turn.
- [ ] **AC-INT-04**: Bank 3-turn periodic maturation cycles are preserved intact across damage and conversion.
- [ ] **AC-INT-05**: Destruction of a tile in a productive province deactivates the province by creating an empty cell; conversion recalculates majority control without deactivating full occupancy; valid construction on a vacated cell can reactivate a province.
- [ ] **AC-INT-06**: Turn resolution ordering strictly maintains: (1) Ordinary building production, (2) Eligible provincial production, (3) Due bank interest, (4) Victory evaluation, (5) Turn transition.

---

## 6. Interface and Presentation

- [ ] **AC-UI-01**: The placed-tile inspection panel displays intrinsic resistance, effective protection, current/max gauges, and contextual attack/influence/repair buttons with availability and cost details.
- [ ] **AC-UI-02**: Entering offensive targeting mode highlights the Manhattan diamond range and marks valid frontier targets with distinctive reticles on the Campaign board.
- [ ] **AC-UI-03**: Hovering a valid target displays the detailed deterministic preview card; right-clicking or pressing Escape exits targeting cleanly.
- [ ] **AC-UI-04**: Offensive targeting and construction preview are mutually exclusive; entering one cleanly cancels the other.
- [ ] **AC-UI-05**: The board renders clean pixel-art illustrations for intact buildings, discrete damage/weakening overlays for damaged tiles, compact conditional gauge bars (red for physical, violet for loyalty) strictly when below effective maximum, and compact defense badges.
- [ ] **AC-UI-06**: Generic reusable confrontation animations (military impact/collapse, religious pulse/conversion flare, recovery flashes) execute within established budgets (400–600ms nonterminal, 800–1200ms terminal) without forced camera movement or screen shake, cleaning up safely on restart.
- [ ] **AC-UI-07**: All thirteen tile definitions, abilities, inspection labels, recovery controls, and preview descriptions are localized in French and English via `translations.csv`.

---

## 7. Delivery and Pipeline

- [ ] **AC-PIPE-01**: The existing regression suite (231 GDScript tests, 5,703 assertions, 24 Python asset tests) remains 100% passing throughout all implementation increments.
- [ ] **AC-PIPE-02**: Each playable increment delivers focused automated tests and an updated D022 standalone Windows executable at `build/windows/Triumvirat.exe`.
- [ ] **AC-PIPE-03**: Product Owner formal visual review and hands-on standalone executable approval for v0.8.0.
