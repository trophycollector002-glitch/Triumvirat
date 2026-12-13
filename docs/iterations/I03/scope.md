# Iteration I03 — Scope & Objectives: Standard Tile Acquisition & Personal Reserve

## 1. Executive Summary

**Iteration I03** represents the third gameplay increment of **Triumvirat**, advancing the project from the open-catalog prototype (`v0.2.0`) to a controlled tactical drafting and inventory management milestone (`v0.3.0`).

In accordance with the [Gameplay First](../../WORKFLOW.md#41-gameplay-first) principle, this iteration introduces the first formal acquisition system: turn-by-turn selection from three distinct tile proposals, a persistent 6-slot personal reserve, voluntary replacement when the reserve is full, direct placement from reserve slots, and a conditional anti-blocking guarantee to ensure fair and fluid play.

---

## 2. Distinction of Scopes

To maintain engineering discipline and prevent feature creep, development distinguishes four clear boundaries:

### 2.1 Approved Target Game Design
Consolidates decisions [D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition) through [D067](../../decisions.md#d067-immediate-placement-activation):
- **Six Physical Edge Types**: Grass, Farmland, Wall, Castle interior, Forest, and Road ([D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition)).
- **Paid Acquisition & Merchant Drafting**: Standard proposals with varying gold costs, progressive catalog unlocks, and specialized merchant markets ([D037](../../decisions.md#d037-tile-acquisition-and-merchants), [D040](../../decisions.md#d040-merchant-specialization)).
- **Target Turn Lifecycle**: Three-phase turn (1. Acquisition $\to$ 2. Actions $\to$ 3. End-of-turn production & victory evaluation) ([D046](../../decisions.md#d046-target-turn-lifecycle), [D047](../../decisions.md#d047-immediate-production-eligibility)).
- **Tile Abilities**: Activatable effects, purchase abilities, and tactical modifiers ([D041](../../decisions.md#d041-tile-abilities), [D048](../../decisions.md#d048-ability-activation-delay), [D049](../../decisions.md#d049-ability-usage-frequency)).
- **Provinces & Contestation**: Board provinces with regional resource rewards and opponent tile replacement ([D038](../../decisions.md#d038-provinces), [D042](../../decisions.md#d042-province-rewards)).
- **Tri-Pillar Victory**: Economic, Military, and Religious paths ([D007](../../decisions.md#d007-three-victory-paths)).

### 2.2 Currently Implemented Baseline (`v0.2.0`)
Delivered and validated in Iteration `I02`:
- Two-player local hot-seat match on a 12 × 12 scrollable board.
- Symmetrical starting Houses at `(0, 5)` (Player 1) and `(11, 5)` (Player 2).
- Four-edge cardinal connectivity (Grass and Road) with strict multi-neighbor compatibility.
- Four declarative tile definitions: `House` (`Maison`), `Straight Road` (`Route droite`), `Road Curve` (`Virage`), and `Road End` (`Bout de route`).
- Red boundary mismatch feedback on contacting edges and global green placement highlights.
- Start-of-turn gold production (+1 gold per House; Roads produce 0 gold).
- Economic victory threshold at 20 gold.
- Native borderless fullscreen startup, vertical edge scrolling, and clean quit actions.

### 2.3 I03 Implementation Scope
Implemented specifically in Iteration `I03` ([D054](../../decisions.md#d054-empty-initial-reserve)–[D067](../../decisions.md#d067-immediate-placement-activation)):
- **Turn-by-Turn Standard Acquisition**: Three distinct proposals per turn generated via uniform sampling without replacement from the accessible catalog ([D055](../../decisions.md#d055-distinct-acquisition-proposals), [D056](../../decisions.md#d056-full-proposal-renewal), [D057](../../decisions.md#d057-uniform-acquisition-probabilities)).
- **Conditional Anti-Blocking Guarantee**: When a player has no placeable tile in reserve, at least one legally placeable and affordable proposal is guaranteed if one exists in the accessible catalog ([D039](../../decisions.md#d039-conditional-anti-blocking-guarantee)).
- **Optional Acquisition & Explicit Resolution**: The active player must acquire one tile, replace one tile (if full), or explicitly skip acquisition before entering the action phase ([D058](../../decisions.md#d058-optional-acquisition-with-explicit-resolution)).
- **Slot-Based Personal Reserve**: Independent personal reserve per player with configurable capacity (default 6 slots displayed as 2 rows of 3) ([D059](../../decisions.md#d059-fixed-reserve-slots)). Both players start with an empty reserve ([D054](../../decisions.md#d054-empty-initial-reserve)).
- **Dedicated Replacement Workflow**: Atomic, voluntary replacement modal when acquiring with a full reserve; cancelable without rerolling proposals ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal)).
- **Direct Placement from Reserve**: Selecting an occupied reserve slot immediately activates placement mode if placement allowance remains; successful placement atomically removes the specific reserve slot instance ([D067](../../decisions.md#d067-immediate-placement-activation)). Removal of the former unlimited catalog selection and redundant Build button.
- **Reserve Consultation**: Reserve slots remain selectable to inspect details after allowance is consumed without allowing illegal placements ([D066](../../decisions.md#d066-reserve-consultation-after-placement)).
- **Authoritative Placement Compatibility Indicator**: Each proposal card displays real-time compatibility (`Placement possible` vs `Placement actuellement impossible`) consuming domain placement rules ([D065](../../decisions.md#d065-current-placement-compatibility-indicator)).
- **Complete Card Information**: Proposals and reserve details display complete gameplay information directly (name, illustration, production, cost, compatibility) without tooltips ([D061](../../decisions.md#d061-complete-and-concise-tile-information)). Dedicated acquisition buttons prevent accidental clicks ([D062](../../decisions.md#d062-individual-acquisition-buttons)).
- **Modal Input Isolation**: Central acquisition modal blocks board and turn actions until resolved ([D060](../../decisions.md#d060-modal-acquisition-interface)).
- **Game Internationalization Foundation**: Multi-language support (French `fr` and English `en`) using native Godot `TranslationServer`, stable English code identifiers, translatable keys, and localized tile strings ([D063](../../decisions.md#d063-game-internationalization)).
- **Temporary I03 Turn Lifecycle**: Preserves start-of-turn gold collection and victory evaluation before acquisition; newly placed tiles produce on the subsequent turn.

---

## 3. Explicit Exclusions for I03

The following mechanics and systems are strictly out of scope for I03:
- **No New Graphical Assets**: Reuses the four existing 128 × 128 pixel-art tiles (`house.png`, `straight_road.png`, `road_curve.png`, `road_end.png`).
- **No New Tile Definitions**: Exactly the four existing definitions are used.
- **No Paid Tile Acquisitions**: All tile proposals are free (cost: 0 gold) in I03.
- **No Weighted Probabilities or Rarity Tiers**: Uniform random sampling only ([D057](../../decisions.md#d057-uniform-acquisition-probabilities)).
- **No Merchant Tiles**: No secondary markets or specialized drafting catalogs ([D040](../../decisions.md#d040-merchant-specialization)).
- **No Tile Abilities**: No activatable effects or passive placement modifiers ([D041](../../decisions.md#d041-tile-abilities)).
- **No Additional Placement Allowances**: Placement allowance remains strictly 1 per turn ([D043](../../decisions.md#d043-extensible-placement-allowance)).
- **No Military or Religious Resources**: Single resource remains Gold ([D029](../../decisions.md#d029-initial-resource-economy-and-victory)).
- **No End-of-Turn Production**: Production remains at start of turn (deferred to I04 per [D046](../../decisions.md#d046-target-turn-lifecycle)).
- **No Provinces or Territorial Rewards**: Provinces remain deferred to I07 ([D038](../../decisions.md#d038-provinces), [D042](../../decisions.md#d042-province-rewards)).
- **No Opponent Tile Replacement**: Tile replacement on the board remains deferred to I08.
- **No AI Opponents or Network Play**: Local hot-seat two-player only.
- **No Cross-Match Persistent Progression**: No deckbuilding unlock meta-game.
- **No Full Settings Menu**: Runtime language selector and audio/display preferences are deferred to I09.
- **No Drag-and-Drop or Manual Slot Reordering**: Direct click-to-select and click-to-place only.
