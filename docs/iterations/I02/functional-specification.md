# Iteration I02 — Functional Specification: Four-Edge Tile Connectivity

## 1. Overview & Core Loop

Iteration `I02` enriches the playable baseline established in `I01` by introducing **four-edge tile connectivity** ([D006](../../decisions.md#d006-four-edge-tile-compatibility-model), [D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition)–[D036](../../decisions.md#d036-compatibility-with-all-neighbors), [D050](../../decisions.md#d050-i02-edge-types)–[D053](../../decisions.md#d053-edge-incompatibility-feedback)).

Two players compete locally in hot-seat mode on a shared 12 × 12 square grid. Players expand their territory by placing tiles that must connect orthogonally to their existing domain **and** satisfy strict edge matching against every adjacent occupied cell.

---

## 2. Physical Tile Edges & Fixed Orientation

### 2.1 Supported Edge Types ([D050](../../decisions.md#d050-i02-edge-types))
In `I02`, exactly two physical edge types are active:
1. **Grass** (`Herbe`): Standard unpaved grassland terrain.
2. **Road** (`Route`): Paved medieval dirt/stone thoroughfare.

*(The four remaining target edge types—Farmland, Wall, Castle interior, and Forest—are approved in [D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition) but deferred beyond I02).*

### 2.2 Cardinal Orientation & Immutability ([D035](../../decisions.md#d035-fixed-orientation))
- Every tile defines four immutable cardinal edges: **North**, **East**, **South**, and **West**.
- **No Tile Rotation**: Tiles cannot be rotated before or after placement. Their cardinal orientation is strictly fixed as authored in their definition.
- A road oriented East–West cannot be rotated into a North–South road. Players must choose a tile whose authored orientation matches the target location.

---

## 3. Playable Tile Catalog ([D051](../../decisions.md#d051-i02-minimal-catalog), [D052](../../decisions.md#d052-road-production-and-costs))

Iteration `I02` features exactly four selectable tile definitions:

| Tile ID | Display Name (FR) | North Edge | East Edge | South Edge | West Edge | Turn Production | Placement Cost | Function / Tactical Role |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `house` | `Maison` | `Grass` | `Grass` | `Grass` | `Grass` | **+1 Or / tour** | **Gratuit (0)** | Core economic engine; all 4 edges connect to Grass. |
| `straight_road` | `Route droite` | `Grass` | `Road` | `Grass` | `Road` | **0 Or / tour** | **Gratuit (0)** | Horizontal linear corridor connecting East to West. |
| `road_curve` | `Virage` | `Grass` | `Road` | `Road` | `Grass` | **0 Or / tour** | **Gratuit (0)** | 90-degree bend connecting East to South. |
| `road_end` | `Bout de route` | `Grass` | `Grass` | `Grass` | `Road` | **0 Or / tour** | **Gratuit (0)** | Cul-de-sac / road termination connecting to West. |

### Economic Rules for Roads ([D052](../../decisions.md#d052-road-production-and-costs))
- **Zero Production**: Road tiles produce 0 gold. Only Houses produce gold (+1 gold/turn).
- **Free Placement**: Placement cost is 0 gold for all four definitions during `I02`.
- **Territorial Value**: Road tiles are fully owned tiles that expand player territory, allowing subsequent placement of Houses or further roads adjacent to them.

---

## 4. Placement & Adjacency Rules

A placement command for a candidate tile $T$ at coordinate $(x, y)$ is **valid** if and only if **all** of the following conditions are simultaneously satisfied:

### 4.1 Match & Turn State Conditions
1. The match state is `PLAYER_TURN`.
2. The active player is the command's author.
3. The active player has a placement allowance $> 0$ (default allowance = 1 per turn).

### 4.2 Spatial & Occupancy Conditions
4. The target coordinate $(x, y)$ is within board boundaries: $0 \le x < 12$ and $0 \le y < 12$.
5. The target cell is **empty** (no tile is currently placed at $(x, y)$).

### 4.3 Territorial Connection Condition ([D005](../../decisions.md#d005-territorial-expansion-and-connectivity))
6. At least one orthogonally adjacent cell contains a tile owned by the active player:
   $$\exists \, (nx, ny) \in \text{OrthogonalNeighbors}(x, y) \quad \text{such that} \quad \text{Tile}(nx, ny) \neq \text{null} \quad \land \quad \text{Owner}(\text{Tile}(nx, ny)) = \text{ActivePlayer}$$
   *(Diagonal neighbors alone do not satisfy territorial connection).*

### 4.4 Strict Edge Compatibility Condition ([D034](../../decisions.md#d034-strict-edge-matching), [D036](../../decisions.md#d036-compatibility-with-all-neighbors))
7. For **every** orthogonally adjacent cell $(nx, ny)$ that contains an occupied tile $N$ (whether owned by the active player or by the opponent):
   - The contacting edge of candidate tile $T$ must be **identical** to the contacting edge of neighbor tile $N$:
     - **North neighbor** $(x, y - 1)$: $T.\text{North} == N.\text{South}$
     - **East neighbor** $(x + 1, y)$: $T.\text{East} == N.\text{West}$
     - **South neighbor** $(x, y + 1)$: $T.\text{South} == N.\text{North}$
     - **West neighbor** $(x - 1, y)$: $T.\text{West} == N.\text{East}$
8. **Single-Mismatch Rejection**: If even one occupied orthogonal neighbor presents an incompatible contacting edge, the placement is **strictly invalid**.
9. **Neutral Boundaries**: Empty cells, diagonal neighbors, and the perimeter boundaries of the board impose **no** edge matching constraints.

---

## 5. Visual Feedback & Ergonomics ([D053](../../decisions.md#d053-edge-incompatibility-feedback))

### 5.1 Placement Highlights
When the player selects a tile in the construction panel:
- All eligible board cells across the board that satisfy territorial connection and all edge matching constraints are highlighted with a global positive indicator (green overlay / border).
- Non-hovered cells that fail edge compatibility or territorial adjacency remain unhighlighted.

### 5.2 Hover Preview & Edge Mismatch Highlighting (R06)
While hovering the mouse over a board cell with an active tile selection:
- A semi-transparent preview of the selected tile snaps to the currently hovered cell.
- If the hovered cell is valid: positive feedback (green tint) is shown.
- If the hovered cell is invalid due to edge incompatibility:
  - The hovered cell display indicates rejection (red tint).
  - **Every contacting edge that violates compatibility is explicitly highlighted in red** on the boundary between the hovered cell and the offending neighbor.
  - Red mismatch indicators appear on the currently hovered candidate cell only; global non-hovered board cells never display red mismatch borders.
  - Matching contacting edges and empty boundaries are **not** highlighted in red.
  - Feedback consumes authoritative validation diagnostics from the core domain engine.

### 5.3 Interaction Ergonomics
- **Confirm Placement**: Left-click on an eligible, compatible cell places the tile, consumes the placement allowance, and clears selection.
- **Cancel Selection**: Right-click or pressing `Escape` clears active construction selection without penalty.
- **Click Isolation**: Clicks on UI buttons (sidebar, HUD, modal) do not trigger board placements underneath.

---

## 6. Player Interface & Controls

### 6.1 Layout Overview (1920 × 1080 Full HD)
The interface maintains the established three-zone composition:
1. **Top Status HUD**: Round number, player gold balances, victory threshold progress (`X / 20 Or`), player colors, active turn indicator.
2. **Main Gameplay Viewport**: Scrollable 12 × 12 board grid with nearest-neighbor pixel-art rendering and edge-scrolling camera.
3. **Right Construction & Action Panel (~380px width)**:
   - **Catalog Selector**: List or selector displaying the four available tile definitions (House, Straight Road, Road Curve, Road End) with portraits, titles, and stats.
   - **Selected Building Card**: Enlarged portrait, display name, production value, and cost (`Gratuit`).
   - **Construction Toggle**: « `Construire` » / « `Annuler la construction` » button.
   - **Primary Action**: « `Terminer le tour` » (PrimaryAction button).
   - **Secondary Action**: « `Quitter le jeu` » (secondary button).

---

## 7. Match Lifecycle & Economic Model

The match lifecycle is preserved identically from `I01`:
1. **Initialization**: Board initializes with Player 1's House at `(0, 5)` and Player 2's House at `(11, 5)`. Initial balances are 0 gold. Player 1 starts Round 1 with +1 gold production and 1 placement allowance.
2. **Turn Flow**:
   - Active player may place up to 1 tile (House or Road) from the catalog.
   - Active player clicks « `Terminer le tour` ».
   - Active player switches; if passing from P2 to P1, Round counter increments.
   - Start-of-turn production executes: each House owned by the new active player generates +1 gold. (Roads produce 0 gold).
   - Economic victory threshold ($\ge 20$ gold) is evaluated.
3. **Victory & Restart**:
   - First player to reach or exceed 20 gold wins immediately.
   - Victory modal displays winner, gold, and round.
   - « `Recommencer` » resets the match cleanly to starting state.
   - « `Quitter le jeu` » cleanly exits the application.

---

## 8. Localized French Strings

- `Maison` (House)
- `Route droite` (Straight Road)
- `Virage` (Road Curve)
- `Bout de route` (Road End)
- `Herbe` (Grass)
- `Route` (Road)
- `Production : +1 Or / tour` (Production: +1 Gold/turn)
- `Production : 0 Or / tour` (Production: 0 Gold/turn)
- `Coût : Gratuit` (Cost: Free)
- `Bâtiment de base produisant de l'or.` (House description)
- `Voie de communication est-ouest.` (Straight road description)
- `Virage reliant l'est et le sud.` (Road curve description)
- `Terminaison de voie vers l'ouest.` (Road end description)
- `Bords incompatibles.` (Incompatible edges feedback)
- `Placement impossible sur cette case.` (Invalid placement feedback)
- `Terminer le tour` (End turn)
- `Quitter le jeu` (Quit game)
- `Recommencer` (Restart)
