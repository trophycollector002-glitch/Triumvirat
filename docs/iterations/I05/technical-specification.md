# Iteration I05 — Technical Specification: Tile Abilities & Merchants

## 1. Architectural Overview & Component Structure

Iteration I05 extends the decoupled domain, data-driven catalog, and presentation architecture of **Triumvirat** (`v0.5.0`), operationalizing activatable tile abilities and merchant transactions.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              MatchController                                │
│  - Phase tracking: DRAW -> ACTIONS -> RESOLUTION                            │
│  - Deterministic RNG sequencing: Draw proposals -> Merchant offer renewal   │
│  - Atomic merchant purchase & full-reserve replacement transactions         │
│  - Stale command & generation rejection                                     │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                  ┌────────────────────┴────────────────────┐
                  ▼                                         ▼
┌───────────────────────────────────┐     ┌───────────────────────────────────┐
│           BoardState              │     │            PlayerState            │
│  - 12x12 Grid of TileInstances    │     │  - Treasury (gold)                │
│  - Instance ability state:        │     │  - Placement allowance            │
│    * purchase_allowance (0/1)     │     │  - Personal reserve (6 slots)     │
│    * merchant_offers Array        │     │  - Reserve revision token         │
│  - Multi-edge neighbor connectivity│    └───────────────────────────────────┘
└───────────────────────────────────┘                       │
                  │                                         │
                  └────────────────────┬────────────────────┘
                                       │ State snapshots & events
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                               MatchScreen                                   │
│  - Viewport coordination & modal input gating                               │
│  - Merchant modal & replacement orchestration                               │
│  - Spending feedback & progressive treasury countdown dispatch              │
└──────────┬───────────────────────────┬───────────────────────────┬──────────┘
           ▼                           ▼                           ▼
┌─────────────────────┐     ┌─────────────────────┐     ┌─────────────────────┐
│    MerchantModal    │     │      BoardView      │     │  ConstructionPanel  │
│  - 3 dynamic cards  │     │  - 3-state ability  │     │  - Merchant status  │
│  - Purchase prices  │     │    indicators       │     │  - Consult offers   │
│  - Full reserve     │     │  - Desaturation     │     │    action button    │
│    slot replacement │     │  - Floating pops    │     │  - Read-only inspect│
└─────────────────────┘     └─────────────────────┘     └─────────────────────┘
```

---

## 2. Domain Models & Data Structures

### 2.1 TileDefinition Extensions (`src/data/tile_definition.gd`)
Tile definitions are enhanced with declarative metadata for merchant pricing, categorization, and multi-edge connectivity:

```gdscript
# Merchant Economy (D109, D123)
@export var purchase_price: int = 0  # Gold cost to purchase from merchant (1 to 3)

# Merchant Ability & Catalog Metadata (D114)
@export var is_merchant: bool = false
@export var merchant_catalog_ids: Array[StringName] = []  # Declarative catalog definition IDs

# Generalized Multi-Edge Road Connection (D119)
@export var road_connection_edges: Array[int] = []  # Candidate edge directions for activation
```

#### Multi-Edge Compatibility Rule
To preserve backwards compatibility with `trading_post` (which uses `road_connection_edge: int = Direction.SOUTH`), definitions with empty `road_connection_edges` fall back to `[road_connection_edge]`.

### 2.2 TileInstance Extensions (`src/core/tile_instance.gd`)
Each placed tile instance tracks its local ability state:

```gdscript
var purchase_allowance: int = 0
var merchant_offers: Array[StringName] = []

func copy() -> TileInstance:
    var dup := TileInstance.new(_definition_id, _owner_id, _grid_coords, orientation)
    dup.placement_sequence = placement_sequence
    dup.periodic_cycle_progress = periodic_cycle_progress
    dup.purchase_allowance = purchase_allowance
    dup.merchant_offers = merchant_offers.duplicate()
    return dup
```

### 2.3 TileCatalog Extensions (`src/data/tile_catalog.gd`)
Constants and preloads are expanded to nine definitions:
```gdscript
const GENERAL_MARKET_ID: StringName = &"general_market"
const MATERIALS_MERCHANT_ID: StringName = &"materials_merchant"
const MERCHANTS_GUILD_ID: StringName = &"merchants_guild"

const _GENERAL_MARKET := preload("res://src/data/tiles/general_market.tres")
const _MATERIALS_MERCHANT := preload("res://src/data/tiles/materials_merchant.tres")
const _MERCHANTS_GUILD := preload("res://src/data/tiles/merchants_guild.tres")
```

---

## 3. MatchController Lifecycle & API Contracts

### 3.1 Deterministic Start-of-Turn RNG Sequencing
To maintain exact match reproducibility across seeded simulations ([D015](../../decisions.md#d015-gameplay-first-principle)):
1. **Standard Turn Draw**: At the transition to `TurnPhase.DRAW`, 3 proposals are sampled from accessible catalog definitions using the match RNG.
2. **Merchant Offer Renewal**: The controller iterates through all placed tiles owned by the active player sorted deterministically in ascending `placement_sequence` order. For each tile where `def.is_merchant`:
   - `tile.purchase_allowance = 1`
   - `tile.merchant_offers = _sample_merchant_offers(tile)`
3. **Modal Isolation**: Opening, inspecting, or closing merchant modals does not consume RNG.
4. **Placement RNG Purity**: Ordinary non-merchant tile placement never consumes RNG. Successful construction of a new merchant instance is the explicit exception, as it immediately samples that merchant's initial offers upon placement. Rejected placement or purchase commands consume zero RNG.

### 3.2 Public MatchController API Contracts

```gdscript
## Returns detached list of current offers for the merchant at coords.
func get_merchant_offers(coords: Vector2i) -> Array[StringName]

## Returns remaining purchase allowance for the merchant instance (0 or 1).
func get_merchant_purchase_allowance(coords: Vector2i) -> int

## Returns whether a specific merchant offer can currently be purchased.
func can_purchase_from_merchant(coords: Vector2i, definition_id: StringName) -> bool

## Atomically purchases definition_id from the merchant at coords.
## If replace_index in [0, 5], replaces that reserve slot (full reserve mode).
func try_purchase_from_merchant(
    coords: Vector2i,
    definition_id: StringName,
    match_generation: int,
    turn_id: int,
    reserve_revision: int,
    replace_index: int = -1
) -> bool
```

### 3.3 Transaction Validation & Invariants
`try_purchase_from_merchant` validates the following conditions before executing mutations:
1. **Phase Check**: Match state is `TurnPhase.ACTIONS`.
2. **Generation & Revision Tokens**: Current `match_generation`, `turn_id`, and active player's `reserve_revision` match supplied arguments.
3. **Instance Validity**: An occupied tile exists at `coords`, owned by the active player, with `def.is_merchant == true`.
4. **Road Activation**: `ProductionService.is_tile_condition_met(board, coords, catalog) == true`.
5. **Allowance**: `tile.purchase_allowance > 0`.
6. **Offer Validity**: `definition_id` is present in `tile.merchant_offers`.
7. **Solvency**: `player.gold >= target_def.purchase_price`.
8. **Inventory Space**:
   - If `player.reserve.size() < reserve_capacity`: `replace_index` must be `-1`. Tile appended to reserve.
   - If `player.reserve.size() >= reserve_capacity`: `replace_index` must be within `[0, reserve_capacity - 1]`. Selected slot overwritten.

If all checks pass:
- `player.gold -= target_def.purchase_price`
- `tile.purchase_allowance = 0`
- `player.reserve` updated and `reserve_revision` incremented
- Signal `merchant_purchase_completed(player_id, coords, definition_id, price)` emitted
- Returns `true`. Otherwise, returns `false` with zero state mutation.

---

## 4. Production & Connectivity Engine (`ProductionService`)

### 4.1 Multi-Edge Road Evaluation
`ProductionService.is_road_connected` is generalized to iterate over all candidate edges in `def.road_connection_edges` (or `[def.road_connection_edge]`):

```gdscript
static func is_road_connected(
    board: BoardState,
    tile: TileInstance,
    def: TileDefinition,
    catalog: TileCatalog
) -> bool:
    if board == null or tile == null or def == null or catalog == null:
        return false
    if not def.requires_road_connection:
        return true

    var candidate_edges: Array[int] = def.road_connection_edges
    if candidate_edges.is_empty():
        candidate_edges = [def.road_connection_edge]

    for base_edge: int in candidate_edges:
        var direction: int = posmod(base_edge + tile.orientation, TileDefinition.DIRECTIONS.size())
        var offset: Vector2i = TileDefinition.get_direction_offset(direction)
        var neighbor_coords: Vector2i = tile.grid_coords + offset
        if not board.is_within_bounds(neighbor_coords):
            continue
        var neighbor_tile: TileInstance = board.get_tile(neighbor_coords)
        if neighbor_tile == null:
            continue

        # Check neighbor ownership condition (D090, D117: ANY owner permitted)
        if def.road_connection_ownership == TileDefinition.OwnershipMode.OWN and neighbor_tile.owner_id != tile.owner_id:
            continue
        if def.road_connection_ownership == TileDefinition.OwnershipMode.OPPONENT and neighbor_tile.owner_id == tile.owner_id:
            continue

        # Check contacting edges
        if def.get_edge(direction, tile.orientation) != TileDefinition.EDGE_ROAD:
            continue
        var neighbor_def: TileDefinition = catalog.get_definition(neighbor_tile.definition_id)
        if neighbor_def == null or not neighbor_def.is_valid_definition():
            continue
        var opposite_dir: int = TileDefinition.get_opposite_direction(direction)
        if neighbor_def.get_edge(opposite_dir, neighbor_tile.orientation) == TileDefinition.EDGE_ROAD:
            return true  # At least one valid road connection found (D119)

    return false
```

### 4.2 Merchants Guild Yield & Forecasting
- In `calculate_turn_production` and `forecast_turn_production`, `merchants_guild` defines `base_gold_production = 2` and `requires_road_connection = true`.
- When road-connected, it earns +2 ordinary gold, resolving chronologically with other ordinary producers (Houses, connected Trading Posts).
- When disconnected, it produces 0 gold.
- Forecasting reflects this yield in real-time in the HUD (`X / 100 (+Y)`).

---

## 5. UI & Presentation Components

### 5.1 MerchantModal (`src/scenes/match/merchant_modal.tscn`)
- Extends the card presentation established in `AcquisitionModal`.
- Header: Localized title (« Échoppe commerciale » / « Merchant Shop ») with merchant identity and close button.
- Offer Container: 3 `TileInformation` proposal cards displaying:
  - Illustration & localized name.
  - Dedicated Purchase Price badge (`Prix d'achat: X or`).
  - Construction Cost label (`Coût de pose: Y or` or `Gratuit`).
  - Real-time compatibility badge.
  - Action button: « Acheter » (« Purchase ») or disabled with red insufficient-gold alert.
- Replacement Container: 6 reserve slot cards with individual « Remplacer » buttons and a « Retour aux offres » (« Back to Offers ») button.

### 5.2 BoardView Ability Indicator (`src/scenes/match/board_view.gd`)
- Each cell containing an active or inactive merchant renders an ability indicator pip at offset `(96, 96)` within the 128 × 128 cell:
  - `Color(0.27, 0.82, 0.27)` (Green) if `is_connected and purchase_allowance > 0`.
  - `Color(0.53, 0.53, 0.53)` (Gray) if `is_connected and purchase_allowance == 0`.
  - `Color(0.90, 0.63, 0.14)` (Amber) if `not is_connected`.
- Inactive merchants reuse the established grayscale luminance shader.

### 5.3 ConstructionPanel & TileInformation Updates
- When inspecting an owned merchant:
  - Displays commercial ability description and allowance status.
  - Displays « Consulter les offres » button.
  - Button is disabled with explanatory text if `purchase_allowance == 0` or if disconnected.
- When inspecting opposing merchant or during `TurnPhase.RESOLUTION`:
  - Read-only inspection; action buttons hidden.

---

## 6. Testing & Validation Strategy

The test suite will be expanded in `tests/` to verify:
1. **Catalog Integrity**: All 9 definitions valid, non-negative costs and purchase prices, valid edge topologies, and expected catalog memberships.
2. **Multi-Edge Connectivity**: Correct activation of `materials_merchant` (North or South) and `merchants_guild` (East, South, or West) from any player's road, and isolation when only grass contacts.
3. **Turn Cadence & Allowance**: Independent allowances per merchant instance; exactly 1 purchase per turn; allowance resets on owner turn start; no reset on opponent turn.
4. **Offer Stability & Purity**: Seeded RNG produces deterministic offers; consulting/closing modals consumes zero RNG; offers unchanged across turn actions.
5. **Atomic Purchase & Replacement**: Correct treasury deduction; successful append to reserve or replacement of full reserve; safe rollback on cancellation or insufficient funds.
6. **Immediate Construction Usability**: Newly placed merchant immediately generates offers and can be used on round of placement.
7. **Production & Forecasting**: Guild +2g correctly calculated in forecast and end-of-turn resolution when connected, and omitted when disconnected.
8. **Regression Immunity**: 100% pass on all existing I01–I04 tests (100 GDScript tests, 3,081 assertions).
