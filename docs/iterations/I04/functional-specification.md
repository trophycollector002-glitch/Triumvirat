# Iteration I04 — Functional Specification: Economy & Target Turn Lifecycle

## 1. Overview & Core Gameplay Rules

**Iteration I04** introduces the strategic economic engine and target turn structure for **Triumvirat** (`v0.4.0`), consolidating approved decisions [D046](../../decisions.md#d046-target-turn-lifecycle), [D047](../../decisions.md#d047-immediate-production-eligibility), and [D070](../../decisions.md#d070-free-drawing-and-paid-placement) through [D101](../../decisions.md#d101-continue-when-territorially-blocked).

### Core Principles
1. **Target 3-Phase Turn Lifecycle**: Every player turn progresses sequentially through **Draw Phase $\to$ Actions Phase $\to$ End-of-Turn Resolution & Victory Evaluation** ([D046](../../decisions.md#d046-target-turn-lifecycle), [D070](../../decisions.md#d070-free-drawing-and-paid-placement)).
2. **Free Drawing & Paid Construction**: Drawing a tile is always free ([D070](../../decisions.md#d070-free-drawing-and-paid-placement)). Gold is deducted only upon confirming the legal placement of a tile with a positive construction cost ([D077](../../decisions.md#d077-configurable-base-construction-cost)).
3. **Immediate Production Eligibility**: Newly constructed tiles participate in resource production at the end of the same turn in which they are placed ([D047](../../decisions.md#d047-immediate-production-eligibility)).
4. **Deterministic Resolution**: End-of-turn production resolves ordinary revenue before interest, compounding deterministically across multiple periodic structures in chronological placement order ([D080](../../decisions.md#d080-interest-calculation-base), [D081](../../decisions.md#d081-multiplicative-interest-and-placement-order), [D093](../../decisions.md#d093-chronological-resolution-by-category)).
5. **Discrete Integer Arithmetic**: Resources are strictly integers; interest gains round half-up ($\ge 0.5$ rounds up) and apply immediately to the running treasury ([D082](../../decisions.md#d082-integer-resources-and-rounding)).
6. **No Anti-Blocking Override**: Drawing uses pure uniform random sampling without replacement from the accessible catalog ([D099](../../decisions.md#d099-remove-anti-blocking-guarantee)). Inability to place tiles is not a defeat condition ([D101](../../decisions.md#d101-continue-when-territorially-blocked)).

---

## 2. Match Initialization & Parameters

| Parameter | Default Value | Specification Reference |
| :--- | :--- | :--- |
| **Active Players** | 2 players (Local Hot-Seat) | [D004](../../decisions.md#d004-two-player-hot-seat) |
| **Board Dimensions** | 12 × 12 square cells (144 total) | [D023](../../decisions.md#d023-board-dimensions-and-navigation) |
| **Starting Structures** | Player 1: House at `(0, 5)` / Player 2: House at `(11, 5)` | [D026](../../decisions.md#d026-initial-player-positions) |
| **Initial Reserves** | Empty (0 / 6 slots) per player | [D054](../../decisions.md#d054-empty-initial-reserve) |
| **Reserve Capacity** | 6 slots (2 rows × 3 columns) | [D044](../../decisions.md#d044-extensible-reserve-capacity), [D059](../../decisions.md#d059-fixed-reserve-slots) |
| **Placement Allowance** | 1 successful placement per owner turn | [D027](../../decisions.md#d027-placement-allowance-and-adjacency-rules), [D043](../../decisions.md#d043-extensible-placement-allowance) |
| **Starting Gold** | **0 gold** per player | [D075](../../decisions.md#d075-starting-gold) |
| **Victory Threshold** | **100 gold** (Economic Victory) | [D084](../../decisions.md#d084-configurable-victory-threshold) |
| **Initial Production** | **None** (No production before the first draw) | [D075](../../decisions.md#d075-starting-gold) |
| **Production Catalog** | 6 accessible tile definitions | [D078](../../decisions.md#d078-i04-economic-catalog) |

---

## 3. Turn Lifecycle Architecture

```
[Start of Turn]
       │
       ▼
┌────────────────────────────────────────────────────────┐
│ Phase 1: Draw Phase (Pioche)                           │
│  - 3 distinct uniform random offers generated          │
│  - Free selection regardless of gold balance           │
│  - Voluntary replacement if reserve full (6/6)         │
│  - Explicit skip available                             │
└────────────────────────────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────────────────────┐
│ Phase 2: Actions Phase (Actions)                       │
│  - Inspect board tiles and reserve slots               │
│  - Direct placement from reserve (if allowance & gold) │
│  - Cost deducted atomically upon placement confirmation│
│  - Floating spending pop (-cost)                       │
│  - Explicit "Terminer le tour" button                  │
└────────────────────────────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────────────────────┐
│ Phase 3: End-of-Turn Resolution (Résolution)           │
│  - Read-only UI: camera & inspection available         │
│  - 1. Ordinary production (oldest to newest)           │
│  - 2. Advance periodic cycles & resolve due interest   │
│  - Floating production pops (+gain) & treasury count   │
│  - 3. Victory check (Gold >= 100)                      │
└────────────────────────────────────────────────────────┘
       │
       ├─────────────────────────────────┐
       ▼ [Victory Reached]               ▼ [Match Continues]
┌──────────────────────────────┐  ┌──────────────────────────────┐
│ Victory Modal Displayed      │  │ Switch Active Player         │
│ - Terminal match state       │  │ Reset placement allowance    │
│ - Restart / Quit available   │  │ Open Phase 1 for opponent    │
└──────────────────────────────┘  └──────────────────────────────┘
```

---

## 4. Phase 1 — Draw Phase (`Pioche` / `Draw`)

### 4.1 Proposal Generation
- **Catalog Sampling**: Draws three distinct tile definitions sampled uniformly without replacement from accessible definitions whenever catalog size $\ge 3$ ([D055](../../decisions.md#d055-distinct-acquisition-proposals), [D057](../../decisions.md#d057-uniform-acquisition-probabilities)).
- **Removal of Anti-Blocking**: No algorithmic override modifies proposal generation based on board layout, reserve contents, or affordability ([D099](../../decisions.md#d099-remove-anti-blocking-guarantee)).
- **Fresh Set**: Proposals are discarded upon phase resolution and never banked or locked across turns ([D056](../../decisions.md#d056-full-proposal-renewal)).

### 4.2 Presentation & Cost Feedback ([D098](../../decisions.md#d098-construction-cost-in-draw-cards))
- Central modal blocks board and HUD interactions until resolved ([D060](../../decisions.md#d060-modal-acquisition-interface)).
- Each proposal card displays:
  - 128 × 128 pixel-art illustration with nearest-neighbor filtering.
  - Localized tile name.
  - Optional functional description (omitted if definition has no special rules per [D068](../../decisions.md#d068-optional-functional-tile-descriptions)).
  - Base construction cost (`placement_cost`):
    - Displayed in neutral/light color if affordable (`placement_cost <= current_gold`).
    - Displayed in **red** with insufficient-funds notice if unaffordable (`placement_cost > current_gold`).
  - Base production information.
  - Show the canonical illustration. Evaluate all authorized orientations independently of gold, allowance and construction selection ([D107](../../decisions.md#d107-draw-compatibility-across-orientations)).
  - Real-time geometric placement compatibility badge (`Placement possible` / `Placement actuellement impossible`) ([D065](../../decisions.md#d065-current-placement-compatibility-indicator)).
  - Explicit action button: « `Choisir` » (or « `Remplacer` » if reserve is full).

### 4.3 Drawing Resolution ([D070](../../decisions.md#d070-free-drawing-and-paid-placement), [D076](../../decisions.md#d076-drawing-independent-of-affordability))
- **Free Action**: Drawing consumes **0 gold**, regardless of the tile's construction cost.
- **Open Reserve (< 6 tiles)**: Clicking « `Choisir` » adds the selected tile into the first available reserve slot and transitions to the Actions phase.
- **Full Reserve (6 tiles)**: Clicking « `Remplacer` » opens the dedicated replacement modal ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal)):
  - Player selects one existing reserve slot to discard.
  - Confirming replaces the discarded slot with the new tile. No gold is granted or lost ([D100](../../decisions.md#d100-discard-only-through-full-reserve-replacement)).
  - Canceling returns to the draw modal with the original three offers intact without rerolling ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal)).
- **Explicit Skip**: Clicking « `Passer la pioche` » resolves the draw phase without adding any tile to the reserve ([D058](../../decisions.md#d058-optional-acquisition-with-explicit-resolution), [D070](../../decisions.md#d070-free-drawing-and-paid-placement)).

---

## 5. Phase 2 — Actions Phase (`Actions`)

### 5.1 Direct Reserve Placement ([D067](../../decisions.md#d067-immediate-placement-activation), [D077](../../decisions.md#d077-configurable-base-construction-cost))
- Clicking an occupied reserve slot initiates placement if `placement_allowance > 0` and the player can afford the tile (`current_gold >= placement_cost`):
  - Green legal-cell highlights appear on all eligible board cells.
  - Hovering a cell displays semi-transparent ghost preview and contacting edge mismatch indicators in red ([D053](../../decisions.md#d053-edge-incompatibility-feedback)).
  - Clicking another occupied slot switches the candidate instantly.
  - Right-click or `Escape` cancels placement mode.
- **Confirming Placement on a Legal Cell**:
  1. Spawns the tile instance on the board with active player ownership and sets placement timestamp.
  2. Atomically deducts `placement_cost` from the active player's gold balance.
  3. Atomically removes the specific instance from that exact reserve slot.
  4. Decrements `placement_allowance` by 1.
  5. Clears active construction selection and board highlights.
  6. Displays localized success feedback (`Tuile placée.`).
  7. If `placement_cost > 0`, triggers negative floating spending animation (`-cost`) above the placed cell ([D097](../../decisions.md#d097-construction-spending-feedback)).

### 5.1.1 Selective Rotation ([D102–D106](../../decisions.md#d102-selective-pre-placement-rotation))

During active construction, Straight Road cycles between 0° and 90°. Road Curve and Road End cycle through all four quarter-turns. House, Trading Post and Bank stay at 0°. Buttons below the illustration, R / Shift+R and board wheel up / down cycle clockwise / counterclockwise. Right-click and Escape cancel.

The current orientation controls the illustration, ghost, highlights and red contact lines. Rotating is free and does not change allowance or reserve. Each new selection starts at 0°. Cancellation, switching slots, placement, turn transition and restart clear the temporary orientation. A placed tile retains its final orientation.

### 5.2 Affordability Consultation ([D087](../../decisions.md#d087-unaffordable-reserve-tile-consultation))
- If a reserve tile's construction cost exceeds the player's current gold balance (`current_gold < placement_cost`):
  - Clicking the slot displays its details in the sidebar with cost in red and localized notice (`Or insuffisant pour construire`).
  - Does **not** activate placement mode, legal highlights, or ghost previews on the board.
  - Clicks on board cells cannot trigger placement.

### 5.3 Reserve Consultation After Allowance Exhaustion ([D066](../../decisions.md#d066-reserve-consultation-after-placement))
- When `placement_allowance == 0`, occupied reserve slots remain selectable for detail consultation.
- No placement mode or board preview is activated.

### 5.4 In-Match Board Inspection ([D091](../../decisions.md#d091-board-state-visualization-and-inspection), [D092](../../decisions.md#d092-sidebar-tile-inspection))
- While not in active placement mode, clicking any placed tile on the board (friendly or opponent) opens its inspection details in the sidebar card below the reserve grid:
  - Localized tile name and portrait.
  - Owner indicator and color badge.
  - Production condition status (active / inactive / periodic).
  - Periodic progress counter (e.g. `Cycle : 2 / 3 tours`).
- Selecting a reserve slot replaces board inspection with reserve placement/consultation.

### 5.5 Ending the Actions Phase
- Clicking the explicit « `Terminer le tour` » button concludes the Actions phase and enters End-of-Turn Resolution ([D031](../../decisions.md#d031-manual-turn-completion)).

---

## 6. Phase 3 — End-of-Turn Resolution (`Résolution`)

### 6.1 Input Gating & Decoupling ([D094](../../decisions.md#d094-read-only-interaction-during-resolution))
- During resolution presentation:
  - Camera navigation (panning/scrolling) remains fully operational.
  - Board tile inspection remains available.
  - All gameplay mutations, placement commands, and turn actions are blocked.
  - The « `Terminer le tour` » button is disabled.

### 6.2 Resolution Pipeline ([D093](../../decisions.md#d093-chronological-resolution-by-category))
Resolution processes the active player's tiles in strictly deterministic order:

```
Step 1: Ordinary Production (Oldest to Newest Placement)
  - Iterate active player's placed tile instances in placement order:
    - House: generates +1 gold.
    - Trading Post: evaluates South road connectivity (ANY owner).
        If connected: generates +3 gold.
        If unconnected: generates 0 gold.
  - Each positive gain:
      - Adds integer gold to running treasury.
      - Enqueues positive floating pop (+gain) at tile coordinates.

Step 2: Periodic & Interest Production (Oldest to Newest Placement)
  - Iterate active player's periodic tile instances in placement order:
    - Bank: advances cycle progress by 1 (max 3).
        If cycle progress reaches 3:
          - Calculates interest: round_half_up(running_treasury * 0.05).
          - Adds interest integer to running treasury immediately.
          - Enqueues positive floating pop (+interest) at tile coordinates.
          - Resets cycle progress to 0.

Step 3: Victory Evaluation (D084)
  - Evaluates final resolved treasury against threshold (100 gold).
  - If treasury >= 100: opens VictoryModal immediately upon animation end.
  - If treasury < 100: resets placement allowance, switches active player,
    and opens opponent's Draw phase.
```

### 6.3 Immediate Production Eligibility ([D047](../../decisions.md#d047-immediate-production-eligibility))
- Tiles placed during the preceding Actions phase are included in Step 1 and Step 2 of the same turn.
- A newly placed House generates +1 gold at the end of its placement turn.
- A newly placed Trading Post generates +3 gold if connected at resolution time.
- A newly placed Bank advances from cycle 0 to cycle 1 on its placement turn.

### 6.4 Visual Presentation Sequence ([D085](../../decisions.md#d085-production-pop-and-fade-out), [D086](../../decisions.md#d086-animated-end-of-turn-resolution))
- Bounded animation duration (~0.6s to 1.5s total).
- Productive tiles display floating integer text pops rising vertically and fading out.
- The HUD treasury display interpolates progressively toward the authoritative final balance, accelerating for larger values.
- Inactive tiles produce zero visual pops.

---

## 7. Production Catalog & Building Specifications ([D078](../../decisions.md#d078-i04-economic-catalog))

| Identifier | Name (FR / EN) | Cost | Production | North | East | South | West | Condition / Mechanics |
| :--- | :--- | :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `house` | Maison / House | 0 | +1 Or / tour | Grass | Grass | Grass | Grass | None (produces unconditionally) |
| `straight_road` | Route droite / Straight Road | 0 | 0 | Grass | Road | Grass | Road | Zero production |
| `road_curve` | Virage / Road Curve | 0 | 0 | Grass | Road | Road | Grass | Zero production |
| `road_end` | Bout de route / Road End | 0 | 0 | Grass | Grass | Grass | Road | Zero production |
| `trading_post` | Comptoir / Trading Post | 4 | +3 Or / tour (conditionnel) | Grass | Grass | **Road** | Grass | Produces +3 gold only when South road connects to an occupied road edge of ANY owner ([D089](../../decisions.md#d089-definition-specific-production-conditions), [D090](../../decisions.md#d090-configurable-neighbor-ownership)) |
| `bank` | Banque / Bank | 8 | 5 % d'intérêts tous les 3 tours | Grass | Grass | Grass | Grass | Produces 5% compounding interest on running treasury every 3 owner turns ([D079](../../decisions.md#d079-individual-periodic-production-cycles), [D080](../../decisions.md#d080-interest-calculation-base)) |

---

## 8. Mathematical Models & Verification Scenarios

### 8.1 Compounding Interest & Placement Order (D080, D081, D082)
Formula:
$$\text{gain} = \lfloor \frac{\text{treasury} \times 5 + 50}{100} \rfloor$$

**Authoritative Multi-Bank Test Case**:
- Starting treasury after ordinary production: **35 gold**.
- Player owns three due Banks (placed in order: Bank A, Bank B, Bank C).
- **Bank A**:
  $$\text{gain}_A = \lfloor \frac{35 \times 5 + 50}{100} \rfloor = \lfloor \frac{175 + 50}{100} \rfloor = \lfloor 2.25 \rfloor = 2 \implies \text{treasury} = 37$$
- **Bank B**:
  $$\text{gain}_B = \lfloor \frac{37 \times 5 + 50}{100} \rfloor = \lfloor \frac{185 + 50}{100} \rfloor = \lfloor 2.35 \rfloor = 2 \implies \text{treasury} = 39$$
- **Bank C**:
  $$\text{gain}_C = \lfloor \frac{39 \times 5 + 50}{100} \rfloor = \lfloor \frac{195 + 50}{100} \rfloor = \lfloor 2.45 \rfloor = 2 \implies \text{treasury} = 41$$
- Total interest generated: **+6 gold**. Final treasury: **41 gold**.

**Half-Up Boundary Verification**:
- Treasury = 10 gold: $10 \times 0.05 = 0.50 \to \mathbf{1\text{ gold}}$.
- Treasury = 30 gold: $30 \times 0.05 = 1.50 \to \mathbf{2\text{ gold}}$.
- Treasury = 50 gold: $50 \times 0.05 = 2.50 \to \mathbf{3\text{ gold}}$.
- Treasury = 9 gold: $9 \times 0.05 = 0.45 \to \mathbf{0\text{ gold}}$.

### 8.2 Income Forecasting (D096)
- Evaluated on demand during the Actions phase whenever treasury or board state changes.
- **Read-Only**: Simulates Step 1 and Step 2 using a copy of current treasury and instance cycle states without mutating match state.
- **HUD Format**: Localized string `X / 100 (+Y)` and a secondary progress bar fill indicating projected progress.

---

## 9. Board Visualization & Visual States ([D091](../../decisions.md#d091-board-state-visualization-and-inspection))

### 9.1 Conditional Inactivity (Trading Post)
- When a placed Trading Post has an unconnected South road:
  - Rendered with visual desaturation (e.g. shader/canvas modulate).
  - Ownership color border/badge remains fully saturated.
  - Automatically restores normal saturation as soon as an adjacent connecting road is placed.

### 9.2 Periodic Progress Indicators (Bank)
- Placed Banks render three discrete square pips (e.g. bottom-right corner):
  - Cycle 1 / 3: 1 green square, 2 empty/muted squares.
  - Cycle 2 / 3: 2 green squares, 1 empty/muted square.
  - Cycle 3 / 3 (due turn): 3 green squares.
  - Post-payment: resets to 0 squares until next progression.

---

## 10. Localization Dictionary Extensions (FR / EN)

| Translation Key | French (`fr`) | English (`en`) |
| :--- | :--- | :--- |
| `PHASE_DRAW` | Phase de pioche | Draw Phase |
| `PHASE_ACTIONS` | Phase d'action | Action Phase |
| `PHASE_RESOLUTION` | Phase de résolution | Resolution Phase |
| `DRAW_TITLE` | Choisissez une tuile | Choose a Tile |
| `DRAW_SKIP` | Passer la pioche | Skip Draw |
| `BTN_CHOOSE` | Choisir | Choose |
| `COST_GOLD` | Coût : {amount} or | Cost: {amount} gold |
| `COST_FREE` | Coût : Gratuit | Cost: Free |
| `STATUS_INSUFFICIENT_GOLD` | Or insuffisant | Insufficient gold |
| `HUD_PREDICTED_INCOME` | +{amount} | +{amount} |
| `TILE_TRADING_POST_NAME` | Comptoir | Trading Post |
| `TILE_TRADING_POST_DESC` | Produit 3 or par tour si son accès routier sud est raccordé. | Produces 3 gold per turn if its south road entrance is connected. |
| `TILE_BANK_NAME` | Banque | Bank |
| `TILE_BANK_DESC` | Rapporte 5 % de la trésorerie tous les 3 tours. | Earns 5% of the treasury every 3 turns. |
| `INSPECTION_OWNER` | Propriétaire : {player} | Owner: {player} |
| `INSPECTION_STATUS_ACTIVE` | Actif | Active |
| `INSPECTION_STATUS_INACTIVE` | Inactif (non raccordé) | Inactive (disconnected) |
| `INSPECTION_PERIODIC_CYCLE` | Cycle : {current} / {max} tours | Cycle: {current} / {max} turns |
