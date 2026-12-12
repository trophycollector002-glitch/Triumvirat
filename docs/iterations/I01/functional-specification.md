# Iteration I01 — Functional Specification: First Playable Prototype

## 1. Overview & Core Loop

Iteration `I01` delivers the first playable prototype of **Triumvirat** (`v0.1.0`), establishing the primary gameplay loop:

$$\text{Select Tile} \longrightarrow \text{Place Tile} \longrightarrow \text{Produce Resources} \longrightarrow \text{Win Match}$$

Two human players compete locally in hot-seat mode on a shared 12 × 12 board, expanding their territory by placing Houses and accumulating gold turn-by-turn until one player reaches the victory threshold of 20 gold.

---

## 2. Terminology & Core Concepts

- **Board**: A 2D square grid composed of discrete cells.
- **Cell**: A discrete position identified by integer coordinates `(x, y)`. A cell can be empty or occupied by at most one tile.
- **Tile Definition**: A static, data-driven template describing a building type (identifier, display name, illustration, base production, cost).
- **Tile Instance**: A physical tile placed on the board, referencing its tile definition, its owner, and its coordinates.
- **Player**: A match participant identified by index (Player 1, Player 2), display name, color indicator, gold balance, and placement allowance.
- **Turn**: The period during which a single player is active and permitted to act.
- **Round**: A full cycle where all players have completed their individual turns (Round 1: P1 turn, then P2 turn).
- **Placement Allowance**: The number of tiles the active player is permitted to construct during their current turn (maximum 1 in `I01`).
- **Territory / Ownership**: Cells occupied by tiles assigned to a specific player.

---

## 3. Board Geometry & Starting Layout

### Coordinate System
- Grid dimensions: $W = 12$, $H = 12$ ($144$ cells total, [D023](../../decisions.md#d023-board-dimensions-and-navigation)).
- Coordinates are zero-based: $x \in [0, 11]$, $y \in [0, 11]$.
- Origin `(0, 0)` is the top-left corner. $X$ increases eastward (right), and $Y$ increases southward (down).

### Initial Layout ([D024](../../decisions.md#d024-empty-initial-board), [D026](../../decisions.md#d026-initial-player-positions))
- The board starts completely empty except for two initial player-owned Houses:
  - **Player 1**: Initial House at `(0, 5)` (western edge).
  - **Player 2**: Initial House at `(11, 5)` (eastern edge).
- Starting positions are horizontally symmetrical across the central band of the board.
- For configurable board dimensions $(W, H)$, positions are derived as:
  $$\text{Player 1} = \left(0, \left\lfloor\frac{H}{2}\right\rfloor - 1\right), \quad \text{Player 2} = \left(W - 1, \left\lfloor\frac{H}{2}\right\rfloor - 1\right)$$
- Ownership colors:
  - Player 1: **Blue** (`#2E68B2` / visual marker).
  - Player 2: **Red** (`#B22E2E` / visual marker).

---

## 4. Playable Building Catalog ([D025](../../decisions.md#d025-single-initial-tile-type))

Iteration `I01` contains exactly **one** playable building type:

| Field | Value | Description |
| :--- | :--- | :--- |
| **Identifier** | `house` | Stable programmatic ID |
| **Player-Facing Name** | `Maison` | Localized French display name |
| **Illustration Asset** | `res://assets/tiles/house.png` | 128 × 128 pixel-art building |
| **Base Gold Production** | `1` | Produces 1 gold per turn |
| **Placement Cost** | `0` | Free placement in I01 |

Empty terrain is represented by a dedicated ground illustration (`res://assets/tiles/ground.png`) and is not a selectable building.

---

## 5. Match Lifecycle & State Machine

```
                   ┌─────────────────┐
                   │  INITIALIZATION │
                   └────────┬────────┘
                            │
                            ▼
            ┌───────► START OF TURN ◄────────┐
            │       (Production, Victory)    │
            │               │                │
            │               ▼                │
            │          PLAYER ACTION         │
            │         (Select, Place)        │
            │               │                │
            │               ▼                │
            │          END OF TURN ──────────┘
            │       (Switch Active Player)
            │
            ▼ (Gold >= 20)
       ┌──────────┐
       │ VICTORY  │ ────(Restart)────► INITIALIZATION
       └──────────┘
```

### 5.1 Initialization
1. Instantiate match configuration ($12 \times 12$ board, 20 gold victory threshold).
2. Create empty board (all cells unoccupied).
3. Initialize Player 1 and Player 2 with $0$ gold.
4. Place initial House for Player 1 at `(0, 5)` and Player 2 at `(11, 5)`.
5. Set Player 1 as active player.
6. Initialize Round counter to `1`.
7. Transition to **Start of Turn** for Player 1.

### 5.2 Start of Turn
1. Reset the active player's placement allowance to `1`.
2. Calculate resource production:
   $$\text{Produced Gold} = \sum_{t \in \text{Owned Houses}} \text{Base Production}(t) = N_{\text{owned}} \times 1$$
3. Add produced gold directly to active player's balance:
   $$\text{Gold}_{\text{new}} = \text{Gold}_{\text{current}} + \text{Produced Gold}$$
4. Evaluate victory condition:
   - If $\text{Gold}_{\text{active}} \ge 20$, immediately transition to **Victory**.
   - Otherwise, transition to **Player Action** phase.

> **First Turn Behavior**: On Turn 1, Player 1 starts with 1 House and 0 gold. Start-of-turn production adds 1 gold, leaving Player 1 with 1 gold and 1 placement allowance. Player 2 remains at 0 gold until Player 2's first turn begins.

### 5.3 Player Action Phase
The active player may perform actions in arbitrary order before manually ending their turn:

1. **Select Building**: Click on the House in the construction panel to activate construction mode.
2. **Preview Placement**: While construction mode is active, hovering a cell displays a semi-transparent House preview with color-coded validity feedback.
3. **Cancel Selection**: Right-click or press Escape to cancel construction mode without penalty.
4. **Place House**: Left-click on an eligible cell. If valid:
   - Create and register a new House tile instance on the target cell.
   - Assign ownership to active player.
   - Decrement placement allowance to `0`.
   - Exit construction mode.
   - Disable House button in construction panel for the remainder of the turn.
5. **End Turn**: Click `Terminer le tour`. A player may end their turn even if they have not placed a House.

### 5.4 End of Turn
1. If the match is already in terminal victory state, reject action.
2. Clear any active construction mode or preview.
3. Switch active player:
   $$\text{Active Player} = \begin{cases} \text{Player 2}, & \text{if Player 1 was active} \\ \text{Player 1}, & \text{if Player 2 was active} \end{cases}$$
4. If switching from Player 2 to Player 1, increment the Round counter by `1`.
5. Transition to **Start of Turn** for the newly active player.

### 5.5 Victory & Match Restart
1. When active player gold reaches or exceeds $20$:
   - Record active player as winner.
   - Transition match state to terminal `MATCH_OVER`.
   - Disable all placement inputs, turn buttons, and camera edge scrolling.
   - Display victory modal/overlay:
     - Winning player name and emblem.
     - Final round count and gold balance.
     - `Recommencer` (Restart) button.
2. Clicking `Recommencer` cleanly re-initializes the entire match state back to Step 5.1.

---

## 6. Placement & Territorial Adjacency Rules ([D027](../../decisions.md#d027-placement-allowance-and-adjacency-rules))

A cell `(x, y)` is a **valid placement target** if and only if **all** of the following conditions are simultaneously met:

1. **Match Active**: The match has not reached a terminal victory state.
2. **Active Player**: The acting player is the currently active player.
3. **Allowance Available**: Active player's placement allowance $> 0$.
4. **Within Bounds**: $0 \le x < W$ and $0 \le y < H$.
5. **Cell Unoccupied**: Cell `(x, y)` contains no existing tile instance.
6. **Contiguous Orthogonal Adjacency**: At least one orthogonally adjacent cell contains a tile owned by the active player:
   $$\text{Adjacency Set} = \{(x+1, y), (x-1, y), (x, y+1), (x, y-1)\}$$
   $$\exists c \in \text{Adjacency Set} \quad \text{such that} \quad \text{Occupant}(c) \neq \emptyset \land \text{Owner}(\text{Occupant}(c)) = \text{Active Player}$$

### Invalidation Cases
- **Diagonal Only**: Neighboring an owned tile at `(x+1, y+1)`, `(x-1, y-1)`, etc., is **invalid**.
- **Opponent Tile Adjacency**: Neighboring an opponent's tile without neighboring an owned tile is **invalid**.
- **Occupied Cell**: Placing on top of any existing tile (friendly or enemy) is **invalid**.
- **Already Placed This Turn**: Placing when allowance is 0 is **invalid**.

An invalid placement attempt produces visual/auditory rejection feedback, leaves the board and player state completely unchanged, and does not consume the placement allowance.

---

## 7. Economic Progression & Victory Model ([D029](../../decisions.md#d029-initial-resource-economy-and-victory))

Because placement is free (0 cost) and each placed House yields 1 gold per turn starting on the turn following its placement, a player who places a House on every turn follows this exact triangular progression:

| Player Turn | Owned Houses at Start of Turn | Houses Placed This Turn | Turn Gold Production | Total Gold Balance | Victory Status |
| :---: | :---: | :---: | :---: | :---: | :---: |
| **Turn 1** | 1 (starting tile) | 1 | +1 | **1** | Playing |
| **Turn 2** | 2 | 1 | +2 | **3** | Playing |
| **Turn 3** | 3 | 1 | +3 | **6** | Playing |
| **Turn 4** | 4 | 1 | +4 | **10** | Playing |
| **Turn 5** | 5 | 1 | +5 | **15** | Playing |
| **Turn 6** | 6 | 0 (game ends) | +6 | **21** | **VICTORY ($\ge 20$)** |

- **Nominal Match Length**: When both players place every turn, Player 1 wins on Turn 6 (Round 6) after collecting 21 gold.
- **Skipped Turns**: If a player skips placements, their production growth stalls ($+N$ gold per turn). Either player can win if the opponent delays expansion.

---

## 8. Player Interface & Controls ([D030](../../decisions.md#d030-tile-placement-interaction), [D032](../../decisions.md#d032-initial-gameplay-interface))

### Screen Layout (1920 × 1080 Full HD)
```
+-------------------------------------------------------------------------+
| [TOP HUD]  Tour 3 (Manche 2) | J1: 6/20 Or [P1 Active] | J2: 3/20 Or   |
+-----------------------------------------------------------+-------------+
|                                                           | [SIDEBAR]   |
|                                                           | Maison      |
|                   GAMEPLAY VIEWPORT                       | [Icon]      |
|                   (Scrollable 2D Board)                   | +1 Or/tour  |
|                                                           | Coût: 0 Or  |
|                                                           | [Construire]|
|                                                           |             |
|                                                           | ----------- |
|                                                           | [Terminer   |
|                                                           |  le tour]   |
+-----------------------------------------------------------+-------------+
```

1. **Top HUD (Fixed)**:
   - Current Round / Turn indicator (`Manche X - Tour Joueur Y`).
   - Player 1 Banner: Name (`Joueur 1`), ownership color badge (Blue), current gold (`X / 20 Or`), active indicator.
   - Player 2 Banner: Name (`Joueur 2`), ownership color badge (Red), current gold (`Y / 20 Or`), active indicator.
2. **Main Gameplay Viewport (Scrollable)**:
   - Renders 12 × 12 board grid with ground tiles and placed Houses.
   - Houses display distinct color badges/banners for ownership.
   - Dynamic placement highlight overlay and mouse preview cursor.
3. **Right Action Panel (Fixed, ~380px width)**:
   - Selected building card: House portrait, title (`Maison`), description (`Bâtiment de base produisant de l'or.`), stats (`Production : +1 Or / tour`, `Coût : Gratuit`).
   - Action Button `Construire` (or direct tile button): Activates placement mode; disabled if allowance is 0.
   - Primary Action Button `Terminer le tour`: Confirms end of active turn.

### Camera Navigation ([D023](../../decisions.md#d023-board-dimensions-and-navigation))
- Edge scrolling triggers when the mouse is within $30$ pixels of viewport edges.
- Camera speed: $600$ pixels/second (configurable).
- Camera position is strictly clamped to the outer bounds of the 12 × 12 board.
- If the entire board fits horizontally or vertically at the current zoom, scrolling on that axis is disabled.

### Localized Player-Facing Strings (French)
- `Maison` (House)
- `Or` (Gold)
- `Manche {0}` (Round {0})
- `Tour de : {0}` (Turn of: {0})
- `Joueur 1` (Player 1)
- `Joueur 2` (Player 2)
- `Construire` (Construct)
- `Terminer le tour` (End turn)
- `Production : +{0} Or / tour` (Production: +{0} Gold / turn)
- `Objectif : 20 Or` (Objective: 20 Gold)
- `Victoire du Joueur {0} !` (Player {0} Victory!)
- `Recommencer` (Restart match)
