# Iteration I03 — Functional Specification: Standard Tile Acquisition & Personal Reserve

## 1. Overview & Core Loop

Iteration `I03` replaces the temporary open-catalog construction harness of `I01`/`I02` with a controlled, tactical tile acquisition and reserve management loop ([D054](../../decisions.md#d054-empty-initial-reserve)–[D067](../../decisions.md#d067-immediate-placement-activation)).

Two players compete in local hot-seat mode on a shared 12 × 12 grid. Each turn begins with start-of-turn gold production and victory evaluation. If the match continues, the active player is presented with three distinct tile proposals in a central modal. The player may acquire one tile into their personal reserve (replacing an existing tile if full) or explicitly skip. In the subsequent action phase, the player initiates placement directly by selecting an occupied reserve slot.

---

## 2. Playable Tile Catalog & Costs

Iteration `I03` reuses exactly the four approved tile definitions and artwork from `I02`:

| Definition ID | French Name | English Name | North | East | South | West | Turn Gold | Acquisition Cost | Placement Cost |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :---: | :---: | :---: |
| `house` | `Maison` | `House` | `grass` | `grass` | `grass` | `grass` | **+1** | **0** | **0** |
| `straight_road` | `Route droite` | `Straight Road` | `grass` | `road` | `grass` | `road` | **0** | **0** | **0** |
| `road_curve` | `Virage` | `Road Curve` | `grass` | `road` | `road` | `grass` | **0** | **0** | **0** |
| `road_end` | `Bout de route` | `Road End` | `grass` | `grass` | `grass` | `road` | **0** | **0** | **0** |

*In I03, all acquisitions and placements remain free (cost: 0 gold). Variable purchasing costs are deferred to I04.*

---

## 3. Temporary I03 Turn Lifecycle

Each player turn proceeds through the following sequential stages:

```
[Start Turn]
     │
     ▼
1. Start-of-Turn Production (+1 Gold per owned House)
     │
     ▼
2. Victory Check (Gold >= 20) ──────► [MATCH_OVER] (Victory Modal; no acquisition)
     │ (Match continues)
     ▼
3. Acquisition Phase (Central Modal)
   ├── Option A: Acquire proposal into open reserve slot
   ├── Option B: Replace an existing reserve slot (if reserve full)
   └── Option C: Skip acquisition explicitly
     │
     ▼
4. Action Phase (Sidebar & Board)
   ├── Select occupied reserve slot -> Direct placement activation (if allowance > 0)
   ├── Place tile on valid cell (consumes allowance and removes reserve instance)
   ├── Select reserve slots to inspect details (when allowance = 0)
   └── Cancel placement mode via Right-Click or Escape
     │
     ▼
5. Explicit End Turn (« Terminer le tour »)
     │
     ▼
[Switch Active Player / Increment Round]
```

### 3.1 Victory During Production
If start-of-turn gold production elevates the active player's balance to $\ge 20$ gold, the match transitions immediately to `MATCH_OVER`. The victory modal opens directly and the acquisition phase is **not** presented.

### 3.2 Production Timing
Houses placed during the action phase of turn $T$ begin producing gold on their owner's next turn ($T+2$). End-of-turn production ([D046](../../decisions.md#d046-target-turn-lifecycle), [D047](../../decisions.md#d047-immediate-production-eligibility)) remains deferred to `I04`.

---

## 4. Standard Tile Acquisition & Drafting Rules

### 4.1 Proposal Generation ([D055](../../decisions.md#d055-distinct-acquisition-proposals), [D056](../../decisions.md#d056-full-proposal-renewal), [D057](../../decisions.md#d057-uniform-acquisition-probabilities))
- At the start of the acquisition phase, exactly **three proposals** are generated.
- **Uniqueness**: The three proposals must represent distinct tile definitions whenever the accessible catalog contains at least 3 definitions ([D055](../../decisions.md#d055-distinct-acquisition-proposals)).
- **Full Renewal**: Unselected proposals are discarded upon phase resolution. Previous proposals are never carried over or locked across turns ([D056](../../decisions.md#d056-full-proposal-renewal)).
- **Uniform Distribution**: Proposals are sampled uniformly without replacement from the accessible catalog ([D057](../../decisions.md#d057-uniform-acquisition-probabilities)).

### 4.2 Conditional Anti-Blocking Guarantee ([D039](../../decisions.md#d039-conditional-anti-blocking-guarantee))
To prevent tactical deadlocks caused by unfavorable drafts:
- **Condition**: Evaluated when generating proposals. Does the active player have at least one tile in their reserve that has at least one currently legally placeable coordinate on the board?
- **Guarantee Execution**:
  - If the player has **no legally placeable tile in reserve** (including when the reserve is empty, nonempty, or full):
    - Identify all definitions in the catalog that have at least one legally valid placement on the board.
    - If at least one legally placeable definition exists, guarantee that **at least one** such definition is included in the three proposals.
    - The remaining proposals are sampled uniformly from the other definitions without replacement.
  - If the player **already possesses a legally placeable tile in reserve**: standard uniform sampling applies without guarantee.
  - If **no placeable definition exists in the entire catalog**: standard available proposals are generated without guarantee.
  - If the accessible catalog contains fewer definitions than the requested proposal count, return all available without duplication.
- **Non-Coercion**: The guarantee does not force acquisition, does not force replacement, does not guarantee future placement, and does not restrict the player from skipping acquisition or ending the turn.

### 4.3 Acquisition Phase Resolution ([D058](../../decisions.md#d058-optional-acquisition-with-explicit-resolution))
The player must resolve acquisition before entering the action phase by taking one of three mutually exclusive actions:
1. **Acquire**: Click the dedicated « `Acquérir` » button on one proposal card. If reserve slots are open, the tile is added to the first available slot and the phase ends.
2. **Replace**: If the reserve is full (6/6 slots occupied), clicking « `Acquérir` » opens the dedicated replacement modal ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal)).
3. **Skip**: Click « `Passer l'acquisition` ». No tile is acquired and the phase ends immediately.
Once resolved, standard acquisition cannot be reopened or redone during the same turn.

---

## 5. Personal Reserve & Replacement Workflow

### 5.1 Reserve Capacity & Slots ([D054](../../decisions.md#d054-empty-initial-reserve), [D059](../../decisions.md#d059-fixed-reserve-slots))
- **Initial State**: Each player begins the match with an **empty reserve** (0/6 tiles). The starting House placed on the board during setup is not part of the reserve ([D054](../../decisions.md#d054-empty-initial-reserve)).
- **Fixed Capacity**: Default capacity is **six slots**, displayed in the right sidebar as two rows of three slots ([D059](../../decisions.md#d059-fixed-reserve-slots)).
- **Slot Identity**: Slots are indexed 0 to 5. Each slot holds an independent tile entry. Multiple slots may hold instances of the same tile definition.
- **Slot States**: A slot is either `Empty` or `Occupied(definition_id)`.
- **Occupancy Counter**: The UI displays the current usage counter (e.g., `Réserve (3/6)`).

### 5.2 Dedicated Replacement Modal ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal))
When the active player attempts to acquire a tile while their reserve is at maximum capacity (6/6 slots):
1. The acquisition view transitions to the dedicated Replacement Modal.
2. The modal displays:
   - The proposed new tile card with complete information.
   - The six existing reserve slots with their respective tile portraits and names.
   - A selection mechanism allowing the player to select which slot to discard.
   - A confirmation button (« `Remplacer` »).
   - A cancellation button (« `Annuler` »).
3. **Atomic Execution**: Confirming replacement atomically removes the selected reserve slot, inserts the new tile into that slot, and closes the modal, transitioning to the action phase. Discarded tiles grant no compensation.
4. **Cancellation**: Clicking « `Annuler` » returns to the central acquisition modal with the original three proposals intact without rerolling them.

---

## 6. Action Phase & Direct Placement Integration ([D066](../../decisions.md#d066-reserve-consultation-after-placement), [D067](../../decisions.md#d067-immediate-placement-activation))

### 6.1 Direct Placement from Reserve
- Selecting an occupied reserve slot in the sidebar immediately activates placement mode if placement allowance remains ($> 0$).
- The board displays global green placement highlights on all legal cells for that definition.
- Hovering a cell displays the ghost preview and red edge mismatch indicators on contacting boundaries ([D053](../../decisions.md#d053-edge-incompatibility-feedback)).
- Selecting a different occupied reserve slot switches the active placement candidate instantly without consuming allowance.
- Confirming placement on a legal cell:
  - Spawns the tile on the board with the player's ownership.
  - **Atomically removes the specific tile instance from that reserve slot**.
  - Decrements placement allowance by 1 (allowance becomes 0).
  - Clears board preview and selection highlights.
- Right-click or pressing `Escape` cancels placement mode, deselecting the slot without consuming allowance or modifying inventory.

### 6.2 Reserve Consultation After Placement
- Once the placement allowance is consumed (allowance = 0), selecting reserve slots in the sidebar remains possible to inspect tile details.
- Consultation does not activate placement mode or render board highlights.
- The player finishes their turn explicitly via « `Terminer le tour` ».

---

## 7. User Interface & Information Architecture

### 7.1 Screen Composition (1920 × 1080 Full HD)
- **Top HUD**: Round counter, player gold, victory threshold (`X / 20 Or`), player colors, turn phase indicator (`Phase d'acquisition` / `Phase d'action`).
- **Main Gameplay Viewport**: 12 × 12 scrollable board, camera navigation, and placement indicators.
- **Right Sidebar (~380px width)**:
  - Header & Phase label.
  - Reserve grid: 6 slots (2 rows × 3 columns). Empty slots show muted style; occupied slots show 50 × 50 thumbnail.
  - Selected tile details card: enlarged illustration, localized name, production value, and free acquisition cost. Descriptions are optional per [D068](../../decisions.md#d068-optional-functional-tile-descriptions) and reserved for non-obvious functional rules; visually obvious edge topology is not repeated.
  - Action area: `Terminer le tour` (PrimaryAction) and `Quitter le jeu` (SecondaryAction).
  - *(The dedicated Build button is removed per [D067](../../decisions.md#d067-immediate-placement-activation)).*

### 7.2 Central Acquisition Modal ([D060](../../decisions.md#d060-modal-acquisition-interface), [D061](../../decisions.md#d061-complete-and-concise-tile-information), [D062](../../decisions.md#d062-individual-acquisition-buttons), [D068](../../decisions.md#d068-optional-functional-tile-descriptions))
- Opens at the center of the screen when entering the acquisition phase.
- Blocks all board clicks, keyboard shortcuts, and HUD interactions until resolved.
- Contains three distinct proposal cards side-by-side:
  - Localized tile name.
  - 128 × 128 tile illustration.
  - Optional functional description ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)): displayed only when the definition carries non-obvious gameplay effects; omitted and consumes no layout space when empty.
  - Production stat (`Production : +1 Or / tour` or `Production : 0 Or / tour`).
  - Cost stat (`Coût : Gratuit`).
  - **Real-Time Compatibility Indicator ([D065](../../decisions.md#d065-current-placement-compatibility-indicator))**:
    - Green badge: `Placement possible` (at least 1 legal cell on board).
    - Muted badge: `Placement actuellement impossible` (0 legal cells on board).
  - Dedicated `Acquérir` button (or `Remplacer` if reserve full).
- Bottom action bar: « `Passer l'acquisition` » button.

---

## 8. Internationalization Foundation ([D063](../../decisions.md#d063-game-internationalization))

Triumvirat supports French (`fr`) and English (`en`) via native Godot `TranslationServer`.

### 8.1 Key Mapping Table
| Translation Key | French Text (`fr`) | English Text (`en`) |
| :--- | :--- | :--- |
| `PHASE_ACQUISITION` | Phase d'acquisition | Acquisition Phase |
| `PHASE_ACTIONS` | Phase d'action | Action Phase |
| `ACQUISITION_TITLE` | Choisissez une tuile | Choose a Tile |
| `ACQUISITION_SKIP` | Passer l'acquisition | Skip Acquisition |
| `BTN_ACQUIRE` | Acquérir | Acquire |
| `BTN_REPLACE` | Remplacer | Replace |
| `BTN_CANCEL` | Annuler | Cancel |
| `RESERVE_TITLE` | Réserve ({count}/{capacity}) | Reserve ({count}/{capacity}) |
| `RESERVE_EMPTY_SLOT` | Emplacement vide | Empty Slot |
| `REPLACEMENT_TITLE` | Réserve pleine : choisir une tuile à remplacer | Reserve Full: Select Tile to Replace |
| `REPLACEMENT_CONFIRM` | Confirmer le remplacement | Confirm Replacement |
| `STATUS_COMPATIBLE` | Placement possible | Placement possible |
| `STATUS_INCOMPATIBLE` | Placement actuellement impossible | Placement currently impossible |
| `TILE_HOUSE_NAME` | Maison | House |
| `TILE_HOUSE_DESC` | Bâtiment de base produisant de l'or. | Basic building producing gold. |
| `TILE_STRAIGHT_ROAD_NAME` | Route droite | Straight Road |
| `TILE_STRAIGHT_ROAD_DESC` | Voie de communication est-ouest. | East-west communication corridor. |
| `TILE_ROAD_CURVE_NAME` | Virage | Road Curve |
| `TILE_ROAD_CURVE_DESC` | Virage reliant l'est et le sud. | Bend connecting east and south. |
| `TILE_ROAD_END_NAME` | Bout de route | Road End |
| `TILE_ROAD_END_DESC` | Terminaison de voie vers l'ouest. | Road termination towards the west. |
| `PROD_GOLD_PER_TURN` | +{amount} Or / tour | +{amount} Gold / turn |
| `PROD_ZERO_GOLD` | 0 Or / tour | 0 Gold / turn |
| `COST_FREE` | Gratuit | Free |
| `BTN_END_TURN` | Terminer le tour | End Turn |
| `BTN_QUIT_GAME` | Quitter le jeu | Quit Game |
| `BTN_RESTART` | Recommencer | Restart |
| `VICTORY_TITLE` | Victoire du Joueur {id} | Player {id} Victory |
