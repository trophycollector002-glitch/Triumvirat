# Iteration I03 — Technical Specification: Standard Tile Acquisition & Personal Reserve

## 1. Architectural Principles & Domain Authority

In accordance with [D008](../../decisions.md#d008-engine-and-language-baseline), [D009](../../decisions.md#d009-pure-2d-engine-architecture), and [D041](../../decisions.md#d041-tile-abilities):
- **Domain Authority**: All turn phases, proposal generation, personal reserve state, replacement eligibility, and placement rules are authoritatively managed within core `RefCounted` domain objects (`MatchController`, `PlayerState`, `PlacementValidator`).
- **Presentation Decoupling**: The presentation layer (`MatchScreen`, `AcquisitionModal`, `ConstructionPanel`) renders UI strictly from authoritative domain snapshots and submits explicit commands. The UI never mutates inventory or board state directly.
- **Deterministic Validation & RNG Injection**: The proposal generation algorithm uses an injectable `RandomNumberGenerator` instance on `MatchController`, enabling 100% deterministic unit and integration tests.
- **Single Path Validation**: The real-time acquisition compatibility indicator, anti-blocking checks, and action-phase placement all consume the same underlying `PlacementValidator` logic.

---

## 2. Domain Model Extensions

### 2.1 Turn Phases & Controller State (`src/core/match_controller.gd`)
`MatchController` extends its state machine with explicit turn phases:

```gdscript
enum TurnPhase {
    ACQUISITION,
    ACTIONS,
}

var _turn_phase: TurnPhase = TurnPhase.ACQUISITION
var _current_proposals: Array[StringName] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
```

### 2.2 Player State & Personal Reserve (`src/core/player_state.gd`)
`PlayerState` is extended with a slot-based personal reserve:
```gdscript
var reserve: Array[StringName] = [] # Ordered list of definition IDs (size <= reserve_capacity)

func get_reserve() -> Array[StringName]:
    return reserve.duplicate()

func get_reserve_count() -> int:
    return reserve.size()

func is_reserve_full(capacity: int) -> bool:
    return reserve.size() >= capacity

func add_to_reserve(definition_id: StringName, capacity: int) -> bool
func replace_reserve_slot(slot_index: int, new_definition_id: StringName) -> bool
func remove_from_reserve(slot_index: int) -> StringName
func clear_reserve() -> void
```
- A slot is considered **empty** if its index $\ge \text{reserve.size()}$.
- An occupied slot stores the `StringName` definition ID.
- Multiple slots can hold identical definition IDs independently.
- **Compaction Semantics**: When a tile is placed, `remove_from_reserve(slot_index)` removes the entry and shifts subsequent slots left. Each player has a `reserve_revision` that advances after every successful acquisition, replacement or removal, including replacement with the same definition. It is exposed on the detached player snapshot and through `get_reserve_revision(player_id)`. Placement selections store the reserve revision and turn token together. Any reserve mutation invalidates the selection, including compaction when adjacent definitions are identical. A restart changes the turn token and creates new reserves.

### 2.3 Match Configuration (`src/core/match_config.gd`)
`MatchConfig` adds the configurable reserve capacity:
```gdscript
var reserve_capacity: int = 6
var proposal_count: int = 3
```

---

## 3. Proposal Generation & Anti-Blocking Algorithm

### 3.1 Random Sampling Without Replacement
When a player's turn enters the `ACQUISITION` phase:
1. Query available definitions from `TileCatalog.get_all_definitions()`.
2. Evaluate the **Anti-Blocking Condition**:
   ```gdscript
   func has_placeable_tile_in_reserve(player_id: int) -> bool:
       var player: PlayerState = _players[player_id]
       var checked_definitions: Dictionary = {}
       for def_id: StringName in player.reserve:
           if checked_definitions.has(def_id):
               continue
           checked_definitions[def_id] = true
           if is_definition_placeable_on_board(player_id, def_id):
               return true
       return false
   ```
3. **Execution Logic**:
   - If `has_placeable_tile_in_reserve(player_id)` is `false`:
     - Collect all catalog definitions where `def.placement_cost <= player.gold` and `is_definition_placeable_on_board(player_id, def_id)` is `true` into `placeable_defs`. In I03, `placement_cost` is a temporary affordability proxy for the guarantee. All acquisitions and placements are free. I04 paid acquisition needs its own acquisition cost, distinct from placement cost.
     - If `placeable_defs.size() > 0`:
       - Uniformly select one guaranteed placeable definition from `placeable_defs`: $G \in \text{placeable\_defs}$ using `_rng`.
       - Select the remaining $N-1$ proposals uniformly without replacement from `all_catalog_defs \ {G}` using `_rng`.
       - Combine into a proposal list and **randomize the final order** via Fisher-Yates shuffle with `_rng` so that the guaranteed proposal is not systematically placed at index 0.
     - Else (no definition in catalog is placeable on board):
       - Sample $N$ proposals uniformly without replacement from `all_catalog_defs`.
   - If `has_placeable_tile_in_reserve(player_id)` is `true`:
     - Sample $N$ proposals uniformly without replacement from `all_catalog_defs`.
4. Store the resulting proposals in `_current_proposals`. Proposals remain stable and are never regenerated during UI redraws or modal cancellations.

### 3.2 Real-Time Compatibility Query
```gdscript
func is_definition_placeable_on_board(player_id: int, definition_id: StringName) -> bool:
    var def: TileDefinition = _catalog.get_definition(definition_id)
    if def == null or not def.is_valid_definition():
        return false
    # Temporary test player with allowance = 1 to evaluate topological legality
    var test_player := PlayerState.new(player_id, _players[player_id].color, _players[player_id].gold)
    test_player.placement_allowance = 1
    var board_size: Vector2i = _board.get_size()
    for y: int in range(board_size.y):
        for x: int in range(board_size.x):
            var coords := Vector2i(x, y)
            if not _board.is_cell_occupied(coords):
                var diag: PlacementDiagnostics = PlacementValidator.validate_placement(
                    _board, test_player, coords, def, _catalog)
                if diag.is_valid:
                    return true
    return false
```

---

## 4. Public Controller Commands & Lifecycle Safety

### 4.1 Acquisition Commands
1. **`resolve_acquisition_pick(player_id: int, expected_turn_id: int, proposal_index: int) -> bool`**:
   - Rejects if: `_notifying`, `_state != State.PLAYER_TURN`, `_turn_phase != TurnPhase.ACQUISITION`, `expected_turn_id != _turn_id`, `player_id != _active_player_id`, invalid `proposal_index`, or reserve is full (`reserve.size() >= _config.reserve_capacity`).
   - Appends `_current_proposals[proposal_index]` to `player.reserve`.
   - Clears `_current_proposals`.
   - Transitions `_turn_phase = TurnPhase.ACTIONS`.
   - Emits `state_changed`.
2. **`resolve_acquisition_replace(player_id: int, expected_turn_id: int, proposal_index: int, discard_slot_index: int) -> bool`**:
   - Rejects if: preconditions above fail, reserve is **not** full (`reserve.size() < _config.reserve_capacity`), or `discard_slot_index` is out of bounds (`discard_slot_index < 0` or `>= reserve.size()`).
   - Replaces `player.reserve[discard_slot_index] = _current_proposals[proposal_index]`.
   - Clears `_current_proposals`.
   - Transitions `_turn_phase = TurnPhase.ACTIONS`.
   - Emits `state_changed`.
3. **`resolve_acquisition_skip(player_id: int, expected_turn_id: int) -> bool`**:
   - Rejects if: `_notifying`, `_state != State.PLAYER_TURN`, `_turn_phase != TurnPhase.ACQUISITION`, `expected_turn_id != _turn_id`, `player_id != _active_player_id`.
   - Clears `_current_proposals`.
   - Transitions `_turn_phase = TurnPhase.ACTIONS`.
   - Emits `state_changed`.

### 4.2 Placement Commands from Reserve
```gdscript
func can_place_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i, slot_index: int, expected_revision: int, expected_definition_id: StringName = &"") -> bool
func get_placement_diagnostics_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i, slot_index: int, expected_revision: int, expected_definition_id: StringName = &"") -> PlacementDiagnostics
func try_place_from_reserve(player_id: int, expected_turn_id: int, coords: Vector2i, slot_index: int, expected_revision: int, expected_definition_id: StringName = &"") -> bool
```
- Gameplay diagnostics, eligibility and commands require an active match, the active player, the action phase, a current turn token and an owned definition. Reserve-slot queries and all placement commands also require the revision captured at selection time. The optional definition check is supplementary.
- `is_definition_placeable_on_board` remains a hypothetical topology check for drafting and ignores current inventory, phase and allowance.
- Rejects if: `slot_index < 0` or `slot_index >= player.reserve.size()` (empty slot).
- Executes placement:
  - Spawns `TileInstance` with `definition_id = player.reserve[slot_index]`.
  - Removes entry at `slot_index` through `PlayerState.remove_from_reserve(slot_index)`, which increments the revision.
  - Decrements `player.placement_allowance -= 1`.
  - Emits `state_changed`.

---

## 5. Presentation Layer & UI Components

### 5.1 Central Acquisition Modal (`src/scenes/match/acquisition_modal.tscn`)
- Root node: `ColorRect` overlay (full screen 1920 × 1080) with dark semi-transparent backdrop (`Color(0.06, 0.05, 0.04, 0.8)`).
- `mouse_filter = MOUSE_FILTER_STOP` to block board clicks.
- Child `PanelContainer` centered on screen:
  - The header shows the active player, acquisition title and reserve count.
  - The `HBoxContainer` presents the ordered proposal snapshot, including short and empty drafts.
  - `MatchScreen` initializes the modal and evaluates compatibility once per acquisition turn. Cancellation restores the same cards.
  - Action bar: `Passer l'acquisition` button.
- Each card uses the reusable `TileInformation` component, also used for the incoming replacement tile.
  - 128 × 128 `TextureRect` portrait.
  - Localized name (`name_key`).
  - Optional localized description (`description_key`): hidden with zero layout space when empty ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)).
  - `Label` production (`0 Or / tour` / `+1 Or / tour`).
  - `Label` cost (`Coût : Gratuit`).
  - Compatibility badge (`Placement possible` / `Placement actuellement impossible`).
  - `Button` action (`Acquérir` if reserve open; `Remplacer` if reserve full).

### 5.2 Dedicated Replacement Modal (`src/scenes/match/replacement_modal.tscn`)
- Opened when clicking `Remplacer` on a proposal while reserve is full.
- Shows the candidate proposal card on the left.
- Shows existing reserve entries in a scrollable three-column grid. The default capacity forms two rows. A translated slot number distinguishes duplicates.
- Clicking a slot marks it as the discard target.
- Action buttons: « `Confirmer le remplacement` » (disabled until a slot is selected) and « `Annuler` ».
- Clicking « `Annuler` » closes the replacement modal and restores the `AcquisitionModal` with original proposals.

### 5.3 Construction Panel & Reserve Grid (`src/scenes/match/construction_panel.tscn`)
Implemented in I03-P04: the legacy open catalog and redundant Build toggle button are completely removed from production gameplay.
- **Header**: Occupancy counter « `Réserve (X/6)` » (`RESERVE_TITLE`) and phase indicator (`PHASE_ACTIONS` / `PHASE_ACQUISITION`).
- **Reserve Grid**: `GridContainer` (3 columns, 2 rows default, dynamically adapting to configured capacity).
  - Empty slot: muted style, disabled, displaying slot number and « `Vide` » / « `Empty` » (`RESERVE_SLOT_EMPTY`).
  - Occupied slot: 50 × 50 pixel-art thumbnail with nearest-neighbor filtering, distinct normal, hover, and selected border states.
- **Selected Slot Details**: Reuses the `TileInformation` component within the sidebar card.
  - Displays localized title, 128 × 128 illustration, description (explaining edge topology), production, and free acquisition cost.
  - When no slot is selected: displays a localized empty-selection guidance state (`RESERVE_NO_SELECTION` and `RESERVE_NO_SELECTION_HINT`).
- **Direct Placement Activation (D067)**:
  - Clicking an occupied slot immediately activates placement mode if `placement_allowance > 0`.
  - Global green legal-cell highlights and ghost preview are displayed on the board.
  - Clicking another occupied slot switches the candidate immediately.
  - Right-click or `Escape` cancels placement mode and clears the selection.
- **Allowance Exhaustion Consultation (D066)**:
  - When `placement_allowance == 0`, occupied slots remain selectable in the sidebar for inspection.
  - No placement mode is activated on the board; no legal highlights or previews are rendered.
  - A localized consultation guidance message is displayed in the help area (`PLACEMENT_CONSULTATION_HELP`).
- **Action Area**: Explicit « `Terminer le tour` » (`BTN_END_TURN`) and « `Quitter le jeu` » (`BTN_QUIT_GAME`) buttons with placement feedback label. Double-click protection prevents accidental turn completion.

---

## 6. Native Godot Localization Architecture

### 6.1 Localization Implementation
- Format: RFC 4180 CSV translation file at `res://src/i18n/translations.csv`.
- The UTF-8 header is `keys,fr,en`.
- Compiled by Godot into `translations.fr.translation` and `translations.en.translation`.
- Configured in `project.godot`:
  ```ini
  [internationalization]
  locale/translations=PackedStringArray("res://src/i18n/translations.fr.translation", "res://src/i18n/translations.en.translation")
  locale/translations.editor=PackedStringArray()
  locale/fallback="en"
  ```
- Runtime usage: GDScript calls `tr("KEY")` or `tr("KEY").format({"param": value})`. Controls with text set in `.tscn` automatically translate via `tr()`.
- The editor feature override prevents translation loads before a first import has generated the resources. The `GameLocale` autoload registers the imported translations when the project runs with the editor binary. The Windows template uses the ordinary configured translation list. The autoload sets French once at startup and formatted labels update on translation change.
