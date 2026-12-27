# I08 — Territorial Confrontation: Functional Specification

> **Product Owner Decisions**: Based on approved design decisions D162 through D202 in `docs/decisions.md`. Supersedes nonpersistent and binary combat models from historical notes (D038, D164, D165).

---

## 1. Core Confrontation Principles

### 1.1 Tri-Pillar Archetypes (D162)
Confrontation in *Triumvirat* mirrors the game's tri-pillar foundation:
- **Gold**: Supports economic growth, building construction, and paid physical repairs.
- **Military Power**: Fuels offensive strikes that physically damage and ultimately destroy opponent structures.
- **Faith**: Powers spiritual influence that undermines opponent loyalty and converts intact structures to the player's realm.

### 1.2 Tile-Based Offensive Abilities (D163)
There is no global or abstract player-level attack action. All offensive capabilities originate strictly from active abilities attached to placed building instances on the board. Each offensive ability encapsulates its own power, range, activation cost, targeting rules, and recurring cooldown.

### 1.3 Deterministic Resolution (D165)
Combat resolution is 100% deterministic:
- An attack with power $P$ directly subtracts $P$ from the target's relevant gauge.
- No dice rolls, random hit probabilities, critical strikes, or randomized resistance calculations exist.
- Players can calculate the exact consequence of every offensive action in advance.

---

## 2. Catalog Scope and Resiliencies

### 2.1 Thirteen-Definition Catalog (D180)
The production catalog expands from 11 to 13 tile definitions:
- Existing `barracks` retains its +2 Military production and gains the **Military Attack** ability.
- Existing `church` retains its +2 Faith production and gains the **Religious Influence** ability.
- New `watchtower` (*Tour de garde*): Defensive fortification providing physical protection to allied neighbors.
- New `monastery` (*Monastère*): Defensive sanctuary providing religious protection to allied neighbors.

### 2.2 Intrinsic Resistance Catalog (D164, D183)
Every placed tile definition possesses independent intrinsic Military and Religious resistance values:

| Tile Identifier | Localized Name (FR / EN) | Military Resistance | Religious Resistance | Notes |
| :--- | :--- | :---: | :---: | :--- |
| `house` | Maison / House | 1 | 1 | Basic settlement; baseline fragility |
| `straight_road` | Route droite / Straight Road | 1 | 1 | Road infrastructure is a valid target |
| `road_curve` | Route courbe / Curved Road | 1 | 1 | Road infrastructure is a valid target |
| `road_end` | Cul-de-sac / Dead End | 1 | 1 | Road infrastructure is a valid target |
| `trading_post` | Comptoir commercial / Trading Post | 1 | 2 | Commercial hub; higher religious resilience |
| `bank` | Banque / Bank | 2 | 2 | Sturdy stone vault; resilient to both pillars |
| `general_market` | Marché général / General Market | 1 | 2 | Civic marketplace; spiritual resilience |
| `materials_merchant` | Marchand de matériaux / Materials Merchant | 2 | 1 | Masonry depot; physically reinforced |
| `merchants_guild` | Guilde des marchands / Merchants Guild | 2 | 2 | Substantial guildhall; dual resilience |
| `barracks` | Caserne / Barracks | 3 | 1 | Heavy stone garrison; high physical resistance |
| `church` | Église / Church | 1 | 3 | Consecrated sanctuary; high religious resistance |
| `watchtower` | Tour de garde / Watchtower | 3 | 1 | Fortified stone battlement; high physical resistance |
| `monastery` | Monastère / Monastery | 1 | 3 | Cloistered religious redoubt; high religious resistance |

---

## 3. Persistent Dual-Gauge Damage Model

### 3.1 Gauge Definitions (D184)
Each placed tile instance maintains two independent persistent integer gauges:
- **Physical Integrity**: Represents structural durability against military attacks.
- **Religious Loyalty**: Represents cultural and spiritual allegiance against religious conversions.

### 3.2 Effective Maximum Capacities (D184)
The effective maximum capacity of each gauge is dynamic and derived from intrinsic resistance plus applicable passive defensive bonuses:
$$\text{MaxPhysicalIntegrity} = \text{IntrinsicMilitaryResistance} + \text{ApplicableMilitaryProtection}$$
$$\text{MaxReligiousLoyalty} = \text{IntrinsicReligiousResistance} + \text{ApplicableReligiousProtection}$$

### 3.3 Initial State & Persistence (D184)
- Newly constructed and starting tiles initialize both gauges at their effective maximum.
- Damage persists across turns until actively repaired, naturally recovered, or converted.
- The two gauges are strictly decoupled: physical damage does not weaken religious loyalty, and religious weakening does not reduce physical integrity.

### 3.4 Protection Dynamics and Clamping (D190)
When passive defensive bonuses on a tile change (due to construction, destruction, or conversion of neighboring defensive buildings):
- Current gauge points are preserved and clamped to the new effective maximum:
  $$\text{CurrentGauge} = \min(\text{CurrentGauge}, \text{NewEffectiveMax})$$
- An increase in maximum protection **does not** automatically heal missing points (e.g., a tile at 2/3 receiving +2 protection becomes 2/5, not 4/5 or 5/5).
- A decrease in maximum protection **never** causes indirect destruction or conversion: if a tile is at 2/4 and loses +2 protection, its integrity clamps to $\min(2, 2) = 2/2$. Since clamped values never drop below 1 from protection loss alone, a building cannot fall purely from the destruction of an adjacent defense.

---

## 4. Offensive Actions & Abilities

### 4.1 Ability Specifications (D181)

| Parameter | Barracks (Military Attack) | Church (Religious Influence) |
| :--- | :--- | :--- |
| **Pillar** | Military | Religious |
| **Target Gauge Affected** | Target's Physical Integrity | Target's Religious Loyalty |
| **Attack Power ($P$)** | 2 points | 2 points |
| **Range Geometry (D169)** | Manhattan diamond ($|x_1 - x_2| + |y_1 - y_2| \le 2$) | Manhattan diamond ($|x_1 - x_2| + |y_1 - y_2| \le 2$) |
| **Targeting Mode (D170)** | Single target | Single target |
| **Line of Sight (D171)** | Not required (direct ballistic/spiritual arc) | Not required |
| **Activation Cost (D166)** | 5 Military Power | 8 Faith |
| **Cooldown (D167, D194)** | 2 owner turns | 3 owner turns |
| **Initial Availability (D168)** | Unavailable on turn constructed; available on next owner turn | Unavailable on turn constructed; available on next owner turn |

### 4.2 Fixed Activation Costs (D166)
Activating an ability consumes its fixed cost atomically from the active player's treasury upon confirmation. If the player lacks sufficient Military Power or Faith, the action is rejected with zero state mutation.

### 4.3 Cooldown Lifecycle (D167, D168, D194)
- Cooldowns are tracked per placed tile instance.
- Activating an ability on owner turn $T_0$ sets its next available owner turn to $T_0 + \text{Cooldown}$.
- Example for Barracks (Cooldown 2) placed on Player 1 Turn 1:
  - Turn 1: Initial delay; cannot activate.
  - Turn 2: Ready. If activated on Turn 2, next available turn is $2 + 2 = \text{Turn } 4$.
- Converted offensive buildings become available on the new owner's next turn (D175, D194).

### 4.4 Uninhibited Action Phase (D195)
There is no global offensive action quota. A player may activate every available offensive building independently during their action phase. Offensive activations do not consume the turn's construction allowance.

---

## 5. Territorial Frontier Targeting Rules

### 5.1 The Four Frontier Conditions (D196)
To be eligible as a target for an offensive ability, a board cell must satisfy all four conditions simultaneously:
1. **Opponent Ownership**: The cell must be occupied by a tile owned by an opponent. Empty cells and allied tiles are strictly invalid.
2. **Within Range**: The cell must be within the offensive ability's range (Manhattan distance $\le \text{Range}$).
3. **Within Geometry**: The cell must fall within the ability's geometric footprint (Manhattan diamond).
4. **Frontier Adjacency**: The target cell must be orthogonally adjacent (North, South, East, or West) to **at least one tile owned by the attacking player**.

*Note*: The adjacent friendly tile does not need to be the offensive source itself. Any allied tile creates an offensive frontier through which nearby allied siege engines or churches can strike.

### 5.2 Dynamic Immediate Frontier Updates (D197)
Frontier eligibility is recalculated dynamically after every board mutation:
- If a player builds a road or house adjacent to an enemy structure, that enemy structure immediately becomes eligible for targeting by existing ready barracks within range.
- If an enemy tile is destroyed or converted, neighboring enemy tiles that lose all friendly contact immediately lose target eligibility.

### 5.3 Enclaves and Supply Lines (D172, D173)
- Disconnected territories and isolated enclaves remain fully operational.
- Supply lines to a starting house or capital are not required.
- Each disjoint allied territory projects its own independent offensive frontiers.
- Starting houses follow normal vulnerability and confrontation rules with no special immunity.

---

## 6. Resolution Outcomes

### 6.1 Military Destruction (D162, D176, D184)
When a military attack reduces a target's Physical Integrity to zero:
1. **Permanent Removal**: The target building and its instance state are permanently deleted.
2. **Immediate Cell Neutrality**: The cell becomes immediately empty and neutral.
3. **Immediate Construction Availability**: The newly vacated cell may be constructed upon during the same turn if the player possesses remaining construction allowance and satisfies standard placement rules.
4. **Immediate System Recalculation**:
   - Defensive protections granted by or to the destroyed tile are recalculated.
   - Affected province occupation and control are recalculated (e.g., a productive province deactivates if a cell becomes empty).
   - Territorial frontiers are updated.
   - Total player tile counts are checked for elimination (Section 9).

### 6.2 Religious Conversion (D162, D175, D184, D191)
When a religious attack reduces a target's Religious Loyalty to zero:
1. **Immediate Ownership Transfer**: The tile immediately transfers ownership to the attacking player.
2. **Preserved State (D175)**:
   - Tile definition, board coordinates, and visual orientation remain unchanged.
   - Intrinsic resistances remain unchanged.
   - Production cycle progress (e.g., Bank maturation count) is preserved.
   - Natural recovery cycle progress is preserved.
3. **Gauges Post-Conversion (D191)**:
   - Physical Integrity is preserved as-is, clamped to the new owner's effective maximum.
   - Religious Loyalty is **fully restored** to the new owner's effective maximum.
4. **Immediate Production Eligibility (D175)**:
   - Converted tiles produce resources for their new owner during that owner's current end-turn resolution, provided standard production conditions (such as road connectivity for Trading Posts) are satisfied.
5. **Active Ability Delay (D175)**:
   - Offensive abilities and merchant purchase abilities on the converted tile become unavailable until the new owner's next turn.
6. **Immediate System Recalculation**:
   - Defensive auras are updated to protect allied tiles of the new owner.
   - Province control is recalculated (may flip controller without deactivating full occupancy).
   - Territorial elimination is evaluated for the former owner.

---

## 7. Passive Defensive Systems

### 7.1 Defensive Building Specifications (D182)

| Parameter | Watchtower (*Tour de garde*) | Monastery (*Monastère*) |
| :--- | :--- | :--- |
| **Acquisition Price** | 3 Gold (merchant purchases; standard draft remains free) | 3 Gold (merchant purchases; standard draft remains free) |
| **Construction Cost** | 5 Gold | 5 Gold |
| **Resource Production** | None | None |
| **Defensive Protection** | **+2 Military Protection** | **+2 Religious Protection** |
| **Protection Range** | Range 1 (Manhattan: 4 orthogonally adjacent cells) | Range 1 (Manhattan: 4 orthogonally adjacent cells) |
| **Self-Protection (D179)** | No (protects neighbors only) | No (protects neighbors only) |
| **Edge Types** | Grass on all four edges | Grass on all four edges |
| **Orientation** | Fixed (0°) | Fixed (0°) |

### 7.2 Additive Protection Aura (D177, D178)
- Defensive protection is passive, permanent, and costs zero recurring resources.
- Protection applies strictly to **allied tiles** located within Range 1 (orthogonal neighbors).
- Multiple defensive buildings stack additively (e.g., two allied Watchtowers neighboring a House grant $1 + 2 + 2 = 5$ effective maximum Physical Integrity).
- Military and Religious protection stack independently.
- Defensive auras are recalculated immediately whenever a building is placed, destroyed, or converted.

---

## 8. Recovery Mechanics

### 8.1 Paid Recovery on Demand (D185, D186, D187, D188)
Players may actively repair physical damage or restore religious loyalty during their action phase:
- **Currencies**: Physical repairs consume **Gold**; Religious restoration consumes **Faith**.
- **Per-Point Costs**:
  - Physical Integrity: **3 Gold per point restored**.
  - Religious Loyalty: **5 Faith per point restored**.
- **Granular Selection**: The player selects the exact quantity of points to restore, from 1 up to the current missing amount.
- **Immediate Effect**: Restored points are credited immediately upon transaction confirmation.
- **No Quotas**: Paid recovery has no global quota, no per-tile quota, no cooldown, and does not consume construction allowance.

### 8.2 Natural Periodic Recovery (D189, D192, D193, D194)
Placed buildings naturally recover damage over time through institutional maintenance:
- **Cycle Timing (D193)**: Natural recovery is evaluated at the start of the owner's turn, alongside offensive cooldown refreshes.
- **Cycle Persistence (D192)**: Recovery cycles progress every owner turn starting from construction ($T_0 + N$). Cycles progress even when a gauge is full; combat damage or paid repairs do not reset cycle progress. Excess recovery beyond maximum capacity is discarded.
- **Periodicity Configuration (D189)**:

| Tile Category | Natural Physical Recovery | Natural Loyalty Recovery |
| :--- | :--- | :--- |
| **Roads** (`straight_road`, `road_curve`, `road_end`) | Disabled (0) | Disabled (0) |
| **Standard Buildings** (`house`, `trading_post`, `bank`, `general_market`, `materials_merchant`, `merchants_guild`) | +1 every 4 owner turns | +1 every 4 owner turns |
| **Military Structures** (`barracks`, `watchtower`) | **+1 every 3 owner turns** | +1 every 4 owner turns |
| **Religious Structures** (`church`, `monastery`) | +1 every 4 owner turns | **+1 every 3 owner turns** |

---

## 9. Territorial Elimination & Sudden-Death Victory

### 9.1 Immediate Elimination (D174)
A player is immediately and permanently eliminated from the match the moment they lose their last remaining owned tile on the board (via military destruction or religious conversion).

### 9.2 Territorial Victory (D174)
When all opponents have been eliminated through territorial loss, the sole surviving player immediately wins through **Territorial Victory**:
- Territorial victory is evaluated immediately upon offensive resolution (it does not wait for end-of-turn resolution).
- It constitutes a fourth distinct victory route alongside Gold, Military, and Faith supremacy.
- Existing three-pillar resource victory conditions and thresholds remain fully functional and unchanged.

---

## 10. User Interface & Visual Presentation

### Contextual Tile Cards (I08-P02-F02)

Standard draft, merchant acquisition, reserve/construction, and placed inspection use the same presentation component. Information is the default view, and Details provides supplemental rules and geometric range. The selected view survives refreshes of the same tile. Contextual actions remain in the footer in both views.

A green/red outline denotes geometric compatibility, independent of affordability and placement allowance. Unplaced cards use lock or rotation pictograms with localized tooltips. The selected construction preview uses its current orientation. Placed cards show owner, province, available production, integrity, and implemented abilities. Acquisition prices appear only on merchant offers, with construction priced separately. Tile-edge diagrams are omitted.

The gameplay sidebar, tile cards, and offer rows fit the fixed 1920 × 1080 logical layout without scrolling. Reserve slots use a three-column, two-row grid, and the player HUD and turn controls stay visible across card states.

### 10.1 Inspection-Panel Activation Workflow (D198)
1. **Selection**: Left-clicking an allied offensive building displays its ability card in the sidebar inspection panel.
2. **Inspection**: Displays ability name, icon, cost, range, and cooldown status. If ready, the "Attack" or "Influence" button is enabled.
3. **Targeting Mode**: Clicking the contextual button enters targeting mode. The board highlights the Manhattan diamond range and illuminates valid frontier targets with distinctive targeting reticles.
4. **Deterministic Preview (D199)**: Hovering a valid target displays a detailed preview overlay:
   - Target identity and owner.
   - Intrinsic resistance and applicable defensive bonuses.
   - Current / Max gauge and expected post-attack gauge.
   - Exact activation cost.
   - Deterministic outcome: `Damage (-2)`, `Destruction`, `Loyalty Loss (-2)`, or `Conversion`.
5. **Confirmation & Cancellation**: Left-clicking a valid target executes the attack; right-clicking or pressing `Escape` cancels targeting cleanly without resource expenditure.

### 10.2 Hybrid Building-State Presentation (D200)
- **Intact Buildings**: Display clean pixel-art illustrations.
- **Damaged Tiles**: Display discrete graphical overlays (cracks/rubble for physical damage, violet ethereal glow for religious weakening).
- **Conditional Gauges**: Discrete mini-gauges (red for integrity, violet for loyalty) appear beneath a tile **only when its current value is strictly below its effective maximum**. Intact buildings show zero gauge bars.
- **Defensive Indicators**: Compact shield icons (silver/steel for military, gold/violet for religious) indicate active protection auras.

### 10.3 Audiovisual Feedback (D202)
Generic, expressive animations decoupled from authoritative logic:
- **Military Impact (400–600 ms)**: Localized flash, dust/sparks particle burst, floating `-P` damage pop.
- **Military Destruction (800–1200 ms)**: Structural collapse animation, smoke cloud, transition to clean empty grass cell.
- **Religious Weakening (400–600 ms)**: Violet pulse, shimmering halo, floating `-P` loyalty pop.
- **Religious Conversion (800–1200 ms)**: Radiant ownership color wipe, banner flare, seamless territory border re-knitting.
- **Camera Decoupling**: Zero global camera shake or forced viewport scrolling.

---

## 11. Proposed Implementation Conventions & Open Points

The following conventions are proposed implementation defaults (Section 5):
1. **Initial Gauges**: Starting tiles at $(0,5)$ and $(11,5)$ and all newly constructed tiles initialize at their effective maximum capacity.
2. **Defensive Aura Timing**: Newly placed defensive buildings project protection immediately upon placement.
3. **Merchant Conversion**: A converted merchant tile clears the previous owner's purchasing state; new offers regenerate for the new owner on their next turn.
4. **Draft Catalogs**: `watchtower` and `monastery` are added to the standard free draft and General Market. Specialized merchant catalogs (`materials_merchant`, `merchants_guild`) remain unchanged.
5. **Mode Exclusivity**: Offensive targeting, construction preview, and modal dialogues are mutually exclusive. Entering targeting cancels construction previews.
6. **Campaign View Limitation**: Offensive targeting is restricted to the active player's action phase in Campaign View.
7. **No Open Game Design Questions**: All 41 decisions D162–D202 form a complete, self-consistent ruleset. Any unforeseen edge cases will be logged as implementation observations.
