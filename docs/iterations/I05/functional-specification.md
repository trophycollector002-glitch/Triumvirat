# Iteration I05 — Functional Specification: Tile Abilities & Merchants

## 1. Overview & Core Gameplay Rules

**Iteration I05** delivers the concrete implementation of **Tile Abilities and Merchants** for **Triumvirat** (`v0.5.0`), consolidating approved decisions [D109](../../decisions.md#d109-distinct-merchant-purchase-prices) through [D128](../../decisions.md#d128-historical-decision-reconciliation-for-i05) and operationalizing foundational decisions [D037](../../decisions.md#d037-tile-acquisition-and-merchants), [D040](../../decisions.md#d040-merchant-specialization), [D041](../../decisions.md#d041-tile-abilities), [D048](../../decisions.md#d048-ability-activation-delay), and [D049](../../decisions.md#d049-ability-usage-frequency).

### Core Principles
1. **Two-Tier Acquisition Economy**: Tile acquisition is divided into two distinct channels:
   - *Standard Turn Draw*: Mandatory, completely free drafting at the beginning of each turn ([D070](../../decisions.md#d070-free-drawing-and-paid-placement), [D076](../../decisions.md#d076-drawing-independent-of-affordability)).
   - *Commercial Merchant Purchase*: Optional, on-demand drafting during the `ACTIONS` phase from placed merchant structures, costing explicit integer gold (`purchase_price`) ([D109](../../decisions.md#d109-distinct-merchant-purchase-prices), [D123](../../decisions.md#d123-production-catalog-purchase-prices)).
2. **Three Thematic Merchant Archetypes**: Players can construct the **General Market** (full catalog), the **Materials Merchant** (roads specialist), and the **Merchants Guild** (economic structures specialist) ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs)).
3. **Road-Connected Activation**: Merchants can be constructed on any legally compatible cell, but their commercial abilities and passive production remain inactive until at least one candidate road edge connects to a neighboring road tile of *any* player ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities), [D117](../../decisions.md#d117-owner-independent-connection-and-exclusive-owner-usage), [D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge)). Disconnected merchants appear visually desaturated.
4. **Independent Per-Instance Turn Cadence**: Each placed merchant instance tracks its own independent offers and permits exactly one successful purchase per owner turn (`purchase_allowance = 1`) ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal), [D111](../../decisions.md#d111-merchant-purchase-allowance)). Offers are sampled deterministically at owner turn start and remain stable across consultations and cancellations.
5. **Immediate Availability**: Newly placed merchants generate initial offers immediately upon construction and are usable during the placement turn if road-connected ([D113](../../decisions.md#d113-immediate-availability-upon-construction)). Constructing a merchant consumes the normal placement allowance; purchasing from a merchant does not consume or alter placement allowance.
6. **Full-Reserve Replacement in Actions Phase**: Purchasing a tile with a full reserve (6/6) triggers atomic slot replacement ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase), extending [D100](../../decisions.md#d100-discard-only-through-full-reserve-replacement)). Standalone trashing or voluntary discard remains prohibited.
7. **Inspection-Driven Interaction**: Commercial purchasing is initiated by left-clicking an owned, connected merchant on the board outside placement mode and clicking « Consulter les offres » (« Consult Offers ») in the inspection sidebar ([D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)).
8. **Permanent Visual Readiness**: Placed merchants feature a compact 3-state ability indicator: **Green** (ready/available), **Gray** (already used this turn), and **Amber** (disconnected/inactive) ([D125](../../decisions.md#d125-permanent-compact-board-ability-indicator)).

---

## 2. Nine-Definition Production Catalog

Iteration I05 expands the production catalog to exactly nine tile definitions ([D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation), [D123](../../decisions.md#d123-production-catalog-purchase-prices), [D127](../../decisions.md#d127-scope-limitation-for-iteration-i05)). All definitions are accessible via standard free draw and follow strict 4-edge compatibility.

| Identifier | Name (FR / EN) | Edges (N, E, S, W) | Orientations | Construction Cost | Purchase Price | Ordinary Yield | Special / Ability Mechanics |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **`house`** | Maison / House | Grass, Grass, Grass, Grass | 0° | 0g | 2g | +1g / turn | Unconditional base dwelling. |
| **`straight_road`** | Route droite / Straight Road | Road, Grass, Road, Grass | 0°, 90° | 0g | 1g | 0g | Rotatable infrastructure conduit. |
| **`road_curve`** | Virage / Road Curve | Road, Road, Grass, Grass | 0°, 90°, 180°, 270° | 0g | 1g | 0g | Rotatable corner conduit. |
| **`road_end`** | Cul-de-sac / Road End | Road, Grass, Grass, Grass | 0°, 90°, 180°, 270° | 0g | 1g | 0g | Rotatable terminal road node. |
| **`trading_post`** | Comptoir commercial / Trading Post | Grass, Grass, Road, Grass | 0° | 4g | 2g | +3g / turn (cond.) | Produces +3g if South edge connects to any player's road. Desaturated if disconnected. |
| **`bank`** | Banque / Bank | Grass, Grass, Grass, Grass | 0° | 8g | 3g | 0g | Accrues 5% compounding interest on treasury every 3 owner turns. |
| **`general_market`** | Marché généraliste / General Market | Grass, Grass, Road, Grass | 0° | 4g | 2g | 0g | Offers up to 3 tiles from all 9 catalog definitions. Requires South road connection. |
| **`materials_merchant`** | Marchand de matériaux / Materials Merchant | Road, Grass, Road, Grass | 0° | 3g | 2g | 0g | Thematic infrastructure specialist. Offers all 3 road definitions. Requires North or South road connection. |
| **`merchants_guild`** | Guilde des marchands / Merchants Guild | Grass, Road, Road, Road | 0° | 6g | 3g | +2g / turn (cond.) | Offers all 3 economic buildings (House, Post, Bank). Produces +2g when connected. Requires East, South, or West road connection. |

---

## 3. Detailed Merchant Archetypes

### 3.1 General Market (`general_market`)
- **Flavor & Identity**: A bustling open-air market trading in all types of goods, structures, and workforce.
- **Physical Topology**: North = Grass, East = Grass, South = Road, West = Grass. Fixed orientation 0° ([D118](../../decisions.md#d118-fixed-merchant-edge-topologies), [D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation)).
- **Construction Cost**: 4 gold ([D122](../../decisions.md#d122-merchant-construction-costs)).
- **Purchase Price**: 2 gold (when purchased from another General Market) ([D123](../../decisions.md#d123-production-catalog-purchase-prices)).
- **Passive Production**: 0 gold ([D121](../../decisions.md#d121-decoupled-passive-production-and-commercial-abilities)).
- **Activation Requirement**: South road edge connected to an adjacent road tile of any owner ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities)–[D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge)).
- **Commercial Catalog**: All 9 definitions in the production catalog. Samples 3 distinct definitions uniformly without replacement each owner turn ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs), [D126](../../decisions.md#d126-uniform-random-offer-sampling-without-replacement)).

### 3.2 Materials Merchant (`materials_merchant`)
- **Flavor & Identity**: Master masons and civil roadbuilders supplying essential transport materials.
- **Physical Topology**: North = Road, East = Grass, South = Road, West = Grass. Fixed orientation 0° ([D118](../../decisions.md#d118-fixed-merchant-edge-topologies), [D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation)).
- **Construction Cost**: 3 gold ([D122](../../decisions.md#d122-merchant-construction-costs)).
- **Purchase Price**: 2 gold ([D123](../../decisions.md#d123-production-catalog-purchase-prices)).
- **Passive Production**: 0 gold ([D121](../../decisions.md#d121-decoupled-passive-production-and-commercial-abilities)).
- **Activation Requirement**: At least one candidate road edge (North or South) connected to an adjacent road tile of any owner ([D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge)).
- **Commercial Catalog**: Exactly the 3 road definitions: `straight_road`, `road_curve`, `road_end`. Since the catalog has 3 entries, it offers all 3 roads every owner turn without duplicates ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs), [D126](../../decisions.md#d126-uniform-random-offer-sampling-without-replacement)).

### 3.3 Merchants Guild (`merchants_guild`)
- **Flavor & Identity**: An influential guildhall commanding premier civic architecture and financial networks.
- **Physical Topology**: North = Grass, East = Road, South = Road, West = Road. Fixed orientation 0° ([D118](../../decisions.md#d118-fixed-merchant-edge-topologies), [D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation)).
- **Construction Cost**: 6 gold ([D122](../../decisions.md#d122-merchant-construction-costs)).
- **Purchase Price**: 3 gold ([D123](../../decisions.md#d123-production-catalog-purchase-prices)).
- **Passive Production**: +2 ordinary gold per owner turn when road-connected; 0 gold when disconnected ([D121](../../decisions.md#d121-decoupled-passive-production-and-commercial-abilities)). Passive income is integrated into the HUD income forecast (`(+Y)`).
- **Activation Requirement**: At least one candidate road edge (East, South, or West) connected to an adjacent road tile of any owner ([D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge)).
- **Commercial Catalog**: Exactly the 3 economic structures: `house`, `trading_post`, `bank`. Offers all 3 definitions every owner turn without duplicates ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs), [D126](../../decisions.md#d126-uniform-random-offer-sampling-without-replacement)).

---

## 4. Turn Lifecycle & Merchant Execution Flow

```
[Start of Owner Turn]
       │
       ▼
┌────────────────────────────────────────────────────────┐
│ Phase 1: Draw Phase (Pioche)                           │
│  - Standard free draw: 3 distinct uniform offers       │
│  - Drawn from all 9 accessible catalog definitions     │
│  - Free selection, full-reserve replacement, or skip   │
└────────────────────────────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────────────────────┐
│ Phase 2: Actions Phase (Actions)                       │
│  - Construct tile from reserve (costs placement quota  │
│    and placement_cost gold)                            │
│  - Rotate rotatable road tiles                         │
│  - Inspect board tiles:                                │
│      * Friendly merchant: view status & offers         │
│      * Purchase from merchant (costs purchase_price,   │
│        consumes merchant allowance, reserve replacement│
│        if full, NO placement quota used)               │
│      * Opponent merchant: read-only inspection         │
│  - Explicit "Terminer le tour" button                  │
└────────────────────────────────────────────────────────┘
       │
       ▼
┌────────────────────────────────────────────────────────┐
│ Phase 3: End-of-Turn Resolution (Résolution)           │
│  - Automated calculation:                              │
│      1. Ordinary production (Houses, connected Posts,  │
│         connected Guilds +2g)                          │
│      2. Periodic interest (Banks 5% compounding)       │
│  - Animated pops (+gold) and HUD counter interpolation │
│  - Economic victory evaluation (>= 100 gold)           │
│  - Merchant ability activation strictly blocked        │
└────────────────────────────────────────────────────────┘
```

### 4.1 Merchant Offer Lifecycle & Cadence
1. **Turn Start Generation**: At the start of a player's turn, the engine iterates over all merchant instances owned by the active player sorted in ascending `placement_sequence` order. For each merchant:
   - Its `purchase_allowance` is reset to `1` ([D111](../../decisions.md#d111-merchant-purchase-allowance)).
   - Its active offers are refreshed by sampling up to 3 distinct definitions from its catalog using deterministic uniform random sampling ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal), [D126](../../decisions.md#d126-uniform-random-offer-sampling-without-replacement)).
2. **Offer Stability & RNG Invariance**: Offers remain unchanged throughout the entire owner turn. Opening the merchant modal, closing it, inspecting other cells, or placing ordinary non-merchant tiles does not consume RNG or alter existing merchant offers. Ordinary tile placement never consumes RNG; successful construction of a new merchant is the explicit exception because it samples that instance's initial offers immediately upon placement.
3. **Opponent Turn Invariance**: When the opposing player takes their turn, the inactive player's merchants remain unmodified: their offers are not regenerated, their allowances do not reset, and their abilities cannot be triggered.
4. **Immediate Availability on Construction**: If a player constructs a merchant during their `ACTIONS` phase, the new instance immediately samples its initial offers from its catalog and sets its `purchase_allowance = 1` ([D113](../../decisions.md#d113-immediate-availability-upon-construction)). If its road connection condition is satisfied, it is immediately usable during that same turn. Construction consumes normal placement quota; the subsequent merchant purchase adds to reserve only and consumes zero placement quota.

### 4.2 Commercial Purchase Transaction Workflow
1. **Inspection Activation**: Active player left-clicks an owned, connected merchant on the board while outside placement mode.
2. **Sidebar Consultation**: The inspection panel displays the merchant's identity, ownership, road status, description, and purchase readiness. A prominent button labeled « Consulter les offres » (« Consult Offers ») is displayed if `purchase_allowance > 0`.
3. **Commercial Modal**: Clicking the button opens the commercial modal displaying up to 3 cards:
   - Card displays tile illustration, localized name, purchase price badge (`X or` / `X Gold`), construction cost (`Coût de pose: Y or`), and real-time geometric compatibility badge.
   - If player's current gold is less than `purchase_price`, the card's purchase button is disabled, displaying localized insufficient gold feedback (e.g. `Or insuffisant` / `Need X more gold`).
4. **Purchase Execution**:
   - Merchant purchases add a tile definition to the personal reserve or replace an existing reserve slot; they never directly place a tile onto the board and never consume placement allowance.
   - *Reserve Not Full ($< 6$ slots)*: Clicking « Acheter » (« Purchase ») on an affordable offer immediately and atomically:
     - Deducts `purchase_price` from active player's treasury.
     - Adds the purchased tile definition to the player's personal reserve in the first empty slot.
     - Decrements the merchant instance's `purchase_allowance` to 0.
     - Emits purchase feedback: spawns floating `-purchase_price` pop over the merchant cell, triggers HUD progressive treasury countdown, and updates board indicator to Gray.
     - Closes the modal and returns to normal `ACTIONS` phase.
   - *Reserve Full ($6/6$ slots)*: Clicking « Acheter » transitions the modal to the full-reserve replacement screen ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase)):
     - Displays the 6 currently reserved tiles with individual « Remplacer » (« Replace ») buttons.
     - Player selects which slot to overwrite.
     - Confirming replacement atomically deducts `purchase_price`, overwrites the chosen slot, sets `purchase_allowance = 0`, and discards the old tile with no compensation.
     - Canceling replacement returns to the merchant offer view without deducting gold or consuming allowance.

---

## 5. Road Connectivity & Activation Rules

### 5.1 Multi-Edge Candidate Evaluation ([D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge))
- Unlike the Trading Post (which requires strictly its South edge to connect), merchants can possess multiple road edges:
  - `general_market`: South edge (index 2).
  - `materials_merchant`: North (0) and South (2) edges.
  - `merchants_guild`: East (1), South (2), and West (3) edges.
- **Activation Formula**: A merchant is active if and only if **at least one** of its configured road edges has an orthogonally adjacent occupied cell containing a tile with a contacting road edge:
  $$\text{IsActive}(m) = \exists \, d \in \text{CandidateEdges}(m) \text{ such that } \text{NeighborEdge}(m, d) == \text{ROAD} \text{ and } \text{NeighborTile} \ne \text{null}$$
- **Owner Independence** ([D117](../../decisions.md#d117-owner-independent-connection-and-exclusive-owner-usage)): The neighboring road tile may belong to Player 1 or Player 2.

### 5.2 Dynamic State Transitions
- **Disconnected Placement**: If constructed adjacent only to grass or empty boundaries, the merchant is placed successfully. Its board texture is desaturated via luminance grayscale shader, its board indicator displays **Amber**, and attempting to inspect offers shows `Marchand non raccordé au réseau routier` (`Merchant disconnected from road network`).
- **Connection Recovery**: Placing a compatible road adjacent to an inactive merchant immediately recovers full texture saturation, switches its board indicator to **Green** (if unused), and enables the « Consulter les offres » button.

---

## 6. User Interface & Bilingual Presentation

### 6.1 Board Tile Ability Indicator ([D125](../../decisions.md#d125-permanent-compact-board-ability-indicator))
Every merchant on the board displays a compact, non-intrusive status indicator pip (e.g. 10 × 10 px) placed at a consistent sub-anchor (e.g. bottom-right corner of the tile, distinct from the top-left player color banner):
- **Green** (`#44D244`): Commercial ability available and ready for use this owner turn.
- **Gray** (`#888888`): Commercial ability already successfully used during the current owner turn (`purchase_allowance == 0`).
- **Amber** (`#E5A024`): Commercial ability inactive due to lack of an active road connection.

### 6.2 Bilingual Terminology Reference Table

| Concept / UI Key | French Text (`fr`) | English Text (`en`) |
| :--- | :--- | :--- |
| **`MERCHANT_CONSULT_OFFERS`** | Consulter les offres | Consult Offers |
| **`MERCHANT_MODAL_TITLE`** | Échoppe commerciale | Merchant Shop |
| **`MERCHANT_PURCHASE_ACTION`** | Acheter | Purchase |
| **`MERCHANT_PURCHASE_COST`** | Prix d'achat: %d or | Purchase Price: %d Gold |
| **`MERCHANT_CONSTRUCTION_COST`** | Coût de pose: %d or | Construction Cost: %d Gold |
| **`MERCHANT_FREE_CONSTRUCTION`** | Coût de pose: Gratuit | Construction Cost: Free |
| **`MERCHANT_STATUS_READY`** | Disponible (1 achat restant) | Available (1 purchase left) |
| **`MERCHANT_STATUS_USED`** | Déjà utilisé ce tour | Already used this turn |
| **`MERCHANT_STATUS_DISCONNECTED`**| Inactif (non raccordé à une route) | Inactive (not connected to a road) |
| **`MERCHANT_GENERAL_MARKET`** | Marché généraliste | General Market |
| **`MERCHANT_MATERIALS`** | Marchand de matériaux | Materials Merchant |
| **`MERCHANT_GUILD`** | Guilde des marchands | Merchants Guild |
| **`RESTRICTION_INSUFFICIENT_PURCHASE_GOLD`**| Or insuffisant pour acheter (il vous manque %d or). | Not enough gold to purchase (need %d more gold). |
| **`RESTRICTION_MERCHANT_ALREADY_USED`** | Ce marchand a déjà commercé durant ce tour. | This merchant has already traded this turn. |
| **`RESTRICTION_MERCHANT_DISCONNECTED`** | Ce marchand doit être raccordé à une route pour commercer. | This merchant must be connected to a road to trade. |

---

## 7. Scope Boundaries & Invariants

1. **Transactional Atomic Invariant**: A failed or canceled purchase transaction leaves player gold, personal reserve, merchant offers, purchase allowances, placement quotas, board tiles, and RNG state completely unmodified.
2. **Read-Only Purity Invariant**: Consulting merchant offers, opening the modal, closing the modal, or inspecting tiles never consumes RNG, never deducts gold, and never mutates match state.
3. **Turn Resolution Isolation Invariant**: During the animated `RESOLUTION` phase, all merchant interactions are disabled. Left-clicking tiles performs read-only inspection.
4. **No Double-Spending Invariant**: A single merchant structure cannot be activated more than once in the same owner turn, regardless of how many road connections it possesses.
