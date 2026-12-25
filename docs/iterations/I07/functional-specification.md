# I07 — Provinces & Regional Rewards: Functional Specification

> **Product Owner Approval**: Explicitly approved by the Product Owner (I07-P01 specifications, decisions D144–D161, exact twelve-province reference map, province definitions, reward configurations, and keyboard shortcut `V`).

## 1. Province Topology & Map Partition
- **Irregular Grid Partitioning (D144)**: The 12 × 12 game board (144 cells, coordinates `(x, y)` with `0 <= x, y <= 11`) is partitioned into distinct provinces of irregular shapes and variable sizes.
- **Exhaustive & Disjoint Coverage**: Every board cell belongs to exactly one province. Unassigned cells, overlapping provinces, and gaps are prohibited.
- **Orthogonal Connectivity**: Every province is an orthogonally connected component (4-way adjacency: North, South, East, West). Disconnected fragments or diagonal-only connections are strictly invalid.
- **Predefined Map (D145)**: The reference map is fixed and declarative. Procedural map generation is explicitly out of scope for I07.
- **Variable Province Sizes (D146)**: The reference map features three size categories:
  - **Small** (5 cells): Fast early contestation, lower barrier to activation, moderate rewards.
  - **Medium** (11 cells): Mid-game strategic expansion, balanced completion difficulty and yields.
  - **Large** (23 cells): High-stakes central friction, requires substantial investment, produces commanding regional rewards.

## 2. Territorial Control & Production Activation
### 2.1 Absolute-Majority Control (D150)
- A player secures control of a province **immediately** upon owning strictly more than 50% of its total cells:
  $$\text{majority\_threshold} = \left\lfloor \frac{\text{cell\_count}}{2} \right\rfloor + 1$$
  - **Small province (5 cells)**: Requires **3** owned cells.
  - **Medium province (11 cells)**: Requires **6** owned cells.
  - **Large province (23 cells)**: Requires **12** owned cells.
- **Denominator Rule**: The majority threshold is computed against the province's *total cell count*, never against the currently occupied cell count.
- **Neutrality**: If no player owns strictly more than 50% of total cells, the province remains **Neutral** (`controller_id = 0`).
- **Ties**: A tie in cell ownership never grants control.
- **Immediate Political Dominance**: Control updates dynamically as soon as a qualifying tile is placed, even if the province is only partially filled. This supersedes the earlier full-occupancy control rule in D038.

### 2.2 Production Activation (D151)
A province becomes **productive** if and only if both conditions are simultaneously satisfied:
1. **Absolute-Majority Control**: A player controls the province (`controller_id > 0`).
2. **100% Occupancy**: Every constituent cell is occupied by a placed tile.
   - Tiles may be owned by **any player**. Opponent tiles contribute to filling the province.
   - Example: An 11-cell province containing 6 Player 1 tiles, 4 Player 2 tiles, and 1 empty cell is controlled by Player 1, but remains **inactive**. Once Player 2 places a tile on the 11th cell, the province becomes **productive for Player 1**.

### 2.3 Province Lifecycle States
Every province evaluates into one of three distinct mutually exclusive states:
1. **Neutral** (`State.NEUTRAL`): No player holds an absolute majority. Produces nothing.
2. **Controlled (Inactive)** (`State.CONTROLLED_INACTIVE`): One player holds an absolute majority, but at least one constituent cell remains empty. Produces nothing.
3. **Controlled & Productive** (`State.CONTROLLED_PRODUCTIVE`): One player holds an absolute majority, and 100% of constituent cells are occupied. Produces recurring regional rewards during the controlling player's end-of-turn resolution.

## 3. Recurring Regional Rewards (D147, D148, D149, D161)
- **Recurring Payouts**: Productive provinces generate their configured rewards at every eligible controller turn resolution.
- **No Immediate Conquest Bonus**: Conquering or filling a province grants no one-time instant reward. All gains are earned during the end-of-turn resolution phase.
- **Multi-Resource Specialization**: A province may produce Gold, Military Power, Faith, or any mixed combination thereof.
- **Balancing Ranges**:
  - Small (5 cells): 2–3 resource units total.
  - Medium (11 cells): 4–7 resource units total.
  - Large (23 cells): 8–12 resource units total.

## 4. End-of-Turn Resolution Ordering (D152)
The authoritative end-turn resolution sequence is:
1. **Ordinary Building Production**: Chronological evaluation of placed productive tiles (Houses, connected Trading Posts, connected Guilds, Barracks, Churches).
2. **Eligible Provincial Production**: Every province controlled by the active player that is in `CONTROLLED_PRODUCTIVE` state credits its configured resource rewards.
3. **Due Bank Interest**: Bank interest compounds on the updated gold balance, which **includes** any provincial gold credited in step 2.
4. **Victory Evaluation**: Tri-pillar victory thresholds (Gold, Military, Faith) are evaluated against final balances.
5. **Turn Transition or Victory Presentation**: Transition to the next player's draw phase or display of the `VictoryModal`.

### 4.1 Forecast Integration
- `forecast_turn_production(player_id)` includes expected provincial yields from all provinces currently in `CONTROLLED_PRODUCTIVE` state controlled by that player.
- Provincial gold forecast is reflected in predicted bank interest calculations.
- Forecast queries are pure and read-only, causing zero side-effect mutations.

## 5. Reference Map Design (D160, D161)
The reference map contains exactly twelve provinces covering all 144 cells:

### 5.1 Map Grid Layout (12 × 12)
```
      0   1   2   3   4   5   6   7   8   9  10  11  [X]
 0  [05, 05, 10, 10, 10, 10, 10, 10, 03, 10, 06, 06]
 1  [05, 05, 10, 10, 10, 03, 03, 03, 03, 10, 06, 06]
 2  [05, 05, 05, 10, 10, 10, 10, 10, 10, 10, 10, 06]
 3  [05, 05, 05, 10, 10, 11, 10, 10, 06, 06, 06, 06]
 4  [05, 01, 01, 01, 11, 11, 11, 11, 11, 11, 06, 06]
 5  [01, 01, 11, 11, 11, 11, 09, 11, 02, 02, 02, 02]  <- P1 start: (0, 5) | P2 start: (11, 5)
 6  [07, 07, 07, 11, 09, 09, 09, 11, 11, 11, 08, 02]
 7  [07, 07, 11, 11, 09, 09, 12, 12, 11, 11, 08, 08]
 8  [07, 07, 11, 11, 09, 09, 09, 12, 11, 12, 08, 08]
 9  [07, 07, 07, 09, 09, 12, 12, 12, 12, 12, 08, 08]
10  [12, 07, 12, 12, 12, 12, 04, 12, 08, 08, 08, 08]
11  [12, 12, 12, 04, 04, 04, 04, 12, 12, 12, 12, 12]
[Y]
```

### 5.2 Province Definitions & Reward Configuration
| ID | Identifier | French Name | English Name | Size | Majority | Gold | Military | Faith | Total | Tactical Role |
|:--:|:---|:---|:---|:--:|:--:|:--:|:--:|:--:|:--:|:---|
| `01` | `west_haven` | Val-d'Ouest | West Haven | 5 | 3 | +2 | 0 | 0 | 2 | P1 Western Home Province; early economic foothold |
| `02` | `east_march` | Marche-de-l'Est | East March | 5 | 3 | +2 | 0 | 0 | 2 | P2 Eastern Home Province; early economic foothold |
| `03` | `north_glade` | Clairière-du-Nord | North Glade | 5 | 3 | 0 | 0 | +2 | 2 | Northern sanctuary; accessible early faith source |
| `04` | `south_fen` | Marais-du-Sud | South Fen | 5 | 3 | 0 | +2 | 0 | 2 | Southern lowland; accessible early military outpost |
| `05` | `northwest_ridge` | Crête-du-Nord-Ouest | Northwest Ridge | 11 | 6 | +2 | +3 | 0 | 5 | Northwestern highlands; mixed economic-military expansion |
| `06` | `northeast_reach` | Fief-du-Nord-Est | Northeast Reach | 11 | 6 | +2 | +3 | 0 | 5 | Northeastern march; mixed economic-military expansion |
| `07` | `southwest_valley` | Val-du-Sud-Ouest | Southwest Valley | 11 | 6 | +2 | 0 | +3 | 5 | Southwestern basin; mixed economic-religious development |
| `08` | `southeast_hills` | Collines-du-Sud-Est | Southeast Hills | 11 | 6 | +2 | 0 | +3 | 5 | Southeastern uplands; mixed economic-religious development |
| `09` | `central_crossing` | Gué-du-Centre | Central Crossing | 11 | 6 | +2 | +2 | +2 | 6 | Central crossroad; balanced tri-pillar hub |
| `10` | `northern_highlands` | Hautes-Terres-du-Nord | Northern Highlands | 23 | 12 | 0 | +5 | +4 | 9 | Northern fortress domain; commanding military/religious stronghold |
| `11` | `grand_bastion` | Le Grand Bastion | The Grand Bastion | 23 | 12 | +4 | +4 | +2 | 10 | Central imperial heartland; premier strategic objective |
| `12` | `southern_plains` | Plaines-du-Sud | Southern Plains | 23 | 12 | +5 | 0 | +4 | 9 | Southern agricultural & spiritual breadbasket; high economic yield |

### 5.3 Symmetry and Gameplay Balance
- **Fair Starting Proximity & Correct Starting Timing**: Player 1 starts with an occupied house at `(0, 5)` within `west_haven` (`01`); Player 2 starts with an occupied house at `(11, 5)` within `east_march` (`02`).
  - **Control Timing**: Each player already owns 1 of the 5 constituent cells. Therefore, **two additional successful placements** are sufficient to reach the 3-cell absolute majority threshold ($\lfloor 5 / 2 \rfloor + 1 = 3$) and secure control.
  - **Activation Timing**: **Four additional successful placements** are required to complete the province alone (or fewer if an opponent places a tile within it).
  - **Theoretical Bounds**: These represent theoretical minimum placement counts, not guaranteed turn durations, as standard draw availability, gold affordability, and edge compatibility still govern placement pacing.
  - **Distinction**: Territorial control (political dominance) and production activation (100% full occupancy) remain strictly decoupled.
- **Flank Balance**: The northern flank features `north_glade` (`03`, Faith) and two military/gold medium provinces (`05`, `06`). The southern flank features `south_fen` (`04`, Military) and two faith/gold medium provinces (`07`, `08`).
- **Contested Center**: The three large provinces (`10`, `11`, `12`) and the central medium crossing (`09`) form the high-value battleground where mid-to-late game territorial friction occurs.

## 6. Board Presentation & Visualization Modes (D153, D154, D155, D156, D159)
### 6.1 Continuous Territorial Ownership Boundaries (D153)
- Replaces individual per-cell tile borders with a single continuous outer boundary contour wrapping orthogonally connected groups of tiles owned by the same player.
- Internal borders between same-owner tiles are completely removed.
- Permanent player-number squares (`1`, `2`) are removed from tiles to eliminate clutter. Owner identity remains fully inspectable via the sidebar.

### 6.2 Dual Visualization Modes (D154)
1. **Campaign View (Default Operational View)**:
   - Displays full pixel-art building illustrations.
   - Tile placement, preview ghost, drafting, and construction interactions occur here.
   - Shows continuous player ownership boundaries and discreet province borders.
   - Applies subtle background tinting indicating province controller.
2. **Province View (Strategic Consultation View)**:
   - Completely hides building illustrations to expose pure territorial geometry.
   - Highlights province shapes, territorial boundaries, and controller colors (D155: Blue for P1, Red for P2, neutral gray for Neutral).
   - Shows resource reward icons and values directly over each province.
   - Displays compact segmented occupation bars (D156).
   - Tile placement is disabled while in Province View.

### 6.3 Segmented Occupation Indicator (D156)
- Displayed exclusively on the Province View board, at each province's representative anchor cell.
- Horizontal segmented bar showing:
  - Blue segment: cells owned by Player 1.
  - Red segment: cells owned by Player 2.
  - Dark gray segment: unoccupied cells.
  - Marker line at 50% as a visual reference.
  - Occupied cells over total cells. The inspector shows each owner's count, empty cells, and the absolute-majority requirement (`floor(size / 2) + 1`).

### 6.4 Operational Mode Reset (D159)
- At the start of every player turn, the mode automatically returns to **Campaign View** with the existing camera framing.
- View switching is presentation-only, consuming zero actions and leaving match state and RNG strictly unaltered.
- A permanent toggle button on the HUD and keyboard shortcut (`V`) allow seamless switching.

## 7. Visual Feedback & Game Feel (D157, D158)
### 7.1 Polished Production Activation Feedback (D157)
- Triggered exactly once when a province transitions from inactive to `CONTROLLED_PRODUCTIVE`.
- A warm impulse starts at the tile that completes occupation. All constituent tile illustrations, including opponent tiles, lift in orthogonal distance order and settle onto their original cells.
- A shared landing accent traces the external boundary. The localized reward banner reveals recurring production near the representative anchor within the approximately 1.6-second sequence.
- Non-blocking: camera does not lock or force-pan.

### 7.2 Recurring Provincial Production Feedback (D158)
- During the end-turn resolution cascade (step 2 of resolution), productive provinces briefly pulse with their controller's color.
- Spawns floating resource pop badges (`+Gold`, `+Mil`, `+Faith`) at the province centroid.
- Fits seamlessly within the existing adaptive cascade budget (<= 2.5 seconds total end-turn presentation, D143).
