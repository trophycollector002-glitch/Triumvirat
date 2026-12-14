# Iteration I04 — Scope & Objectives: Economy & Target Turn Lifecycle

## 1. Executive Summary

**Iteration I04** represents the fourth major gameplay milestone of **Triumvirat**, advancing the project from the free-acquisition baseline (`v0.3.0`) to a full strategic economy and target turn lifecycle milestone (`v0.4.0`).

In accordance with the [Gameplay First](../../WORKFLOW.md#41-gameplay-first) principle, this iteration transforms the economic engine and turn pacing:
1. Transitioning to the canonical three-phase turn lifecycle: **Draw Phase $\to$ Actions Phase $\to$ End-of-Turn Resolution & Victory Evaluation** ([D046](../../decisions.md#d046-target-turn-lifecycle), [D070](../../decisions.md#d070-free-drawing-and-paid-placement)).
2. Establishing a clean **free drawing and paid placement** economic model ([D070](../../decisions.md#d070-free-drawing-and-paid-placement), [D076](../../decisions.md#d076-drawing-independent-of-affordability), [D077](../../decisions.md#d077-configurable-base-construction-cost)).
3. Expanding the production catalog from four to **six tile definitions**, introducing the **Trading Post** (paid, road-conditional yield) and the **Bank** (paid, periodic compounding interest) ([D078](../../decisions.md#d078-i04-economic-catalog)).
4. Enabling **immediate production eligibility** for tiles constructed during the turn ([D047](../../decisions.md#d047-immediate-production-eligibility)).
5. Introducing **board tile inspection**, **visual condition indicators**, and **read-only income forecasting** in the HUD ([D091](../../decisions.md#d091-board-state-visualization-and-inspection), [D092](../../decisions.md#d092-sidebar-tile-inspection), [D096](../../decisions.md#d096-predicted-end-of-turn-production)).
6. Providing punchy **resource gain and spending animations** with bounded treasury interpolation ([D085](../../decisions.md#d085-production-pop-and-fade-out), [D086](../../decisions.md#d086-animated-end-of-turn-resolution), [D097](../../decisions.md#d097-construction-spending-feedback)).
7. Enabling selective pre-placement rotation for the three production roads, including a vertical Straight Road connection to the fixed Trading Post ([D102](../../decisions.md#d102-selective-pre-placement-rotation)–[D107](../../decisions.md#d107-draw-compatibility-across-orientations)).

---

## 2. Distinction of Scopes

### 2.1 Approved Target Game Design
Consolidates decisions [D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition) through [D101](../../decisions.md#d101-continue-when-territorially-blocked):
- **Six Physical Edge Types**: Grass, Farmland, Wall, Castle interior, Forest, and Road ([D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition)).
- **Merchant Structures & Tile Abilities**: Activatable tile abilities and specialized merchant drafting catalogs ([D040](../../decisions.md#d040-merchant-specialization), [D041](../../decisions.md#d041-tile-abilities), [D048](../../decisions.md#d048-ability-activation-delay), [D049](../../decisions.md#d049-ability-usage-frequency)).
- **Tri-Pillar Strategic Victory Paths**: Economic, Military, and Religious supremacy routes ([D007](../../decisions.md#d007-three-victory-paths)).
- **Provinces & Regional Rewards**: Partitioned regional control rewards and tile replacement contestation ([D038](../../decisions.md#d038-provinces), [D042](../../decisions.md#d042-province-rewards)).
- **Drafting Rarity & Synergies**: Five-tier tile rarity model with weighted draw probabilities ([D069](../../decisions.md#d069-tile-rarity)).
- **Single-Player AI Opponents**: Autonomous computer competitor ([D074](../../decisions.md#d074-complete-mvp-and-release-strategy)).
- **Passive Artifacts**: Camp-level persistent modifiers ([D071](../../decisions.md#d071-passive-artifacts)).
- **Meta-Progression & Campaign**: Match experience, unlock trees, and escalating campaign difficulty ([D072](../../decisions.md#d072-persistent-experience-and-unlocks), [D073](../../decisions.md#d073-progressive-campaign)).

### 2.2 Currently Implemented Baseline (`v0.3.0`)
Delivered and validated in Iteration `I03`:
- Two-player local hot-seat match on a 12 × 12 scrollable board authored for Full HD (1920 × 1080).
- Symmetrical starting Houses at `(0, 5)` and `(11, 5)`.
- Four-edge cardinal connectivity (Grass and Road) with strict multi-neighbor compatibility and mismatch indicators.
- Four production tile definitions: `House`, `Straight Road`, `Road Curve`, `Road End`.
- Standard drafting from 3 offers with conditional anti-blocking guarantee ([D039](../../decisions.md#d039-conditional-anti-blocking-guarantee)).
- 6-slot personal reserve grid (2 × 3) with occupancy counter.
- Voluntary full-reserve replacement modal with safe cancellation.
- Direct slot-based placement activation without redundant Build toggle button.
- Optional functional tile descriptions omitting redundant visual text ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)).
- Native French and English internationalization.
- Start-of-turn gold production (+1 gold/House/turn), 0 starting gold, victory threshold at 20 gold.

### 2.3 I04 Implementation Scope
Implemented specifically in Iteration `I04` ([D070](../../decisions.md#d070-free-drawing-and-paid-placement)–[D101](../../decisions.md#d101-continue-when-territorially-blocked)):
- **Target 3-Phase Turn Lifecycle**:
  1. *Draw Phase* (`Pioche`): Player chooses 1 tile from 3 offers, replaces a full-reserve entry, or skips.
  2. *Actions Phase* (`Actions`): Player inspects tiles, places 1 tile from reserve (consuming placement allowance and construction cost), or ends turn.
  3. *End-of-Turn Resolution* (`Résolution`): Automated, animated calculation of ordinary production, periodic cycles, interest compounding, and victory evaluation.
- **Free Drawing & Paid Construction**:
  - Drawing is always free; players can choose any accessible tile regardless of affordability ([D070](../../decisions.md#d070-free-drawing-and-paid-placement), [D076](../../decisions.md#d076-drawing-independent-of-affordability)).
  - Gold is deducted only upon confirming legal placement of a tile with nonzero `placement_cost` ([D077](../../decisions.md#d077-configurable-base-construction-cost)).
- **Removal of Anti-Blocking Guarantee**:
  - Standard drawing uses pure uniform random sampling without replacement from accessible definitions ([D099](../../decisions.md#d099-remove-anti-blocking-guarantee), superseding [D039](../../decisions.md#d039-conditional-anti-blocking-guarantee)).
- **Economic Catalog Expansion (6 Tile Definitions)** ([D078](../../decisions.md#d078-i04-economic-catalog)):
  - Reuses existing `House` (cost 0, +1 gold/turn) and 3 `Road` definitions (cost 0, 0 production).
  - Adds `Trading Post` (`trading_post`): Cost 4 gold; generates +3 gold/turn conditionally when its South road edge connects to an adjacent occupied road tile of any owner ([D088](../../decisions.md#d088-connectivity-independent-of-building-category), [D089](../../decisions.md#d089-definition-specific-production-conditions), [D090](../../decisions.md#d090-configurable-neighbor-ownership)).
  - Adds `Bank` (`bank`): Cost 8 gold; all 4 Grass edges; earns 5% compounding interest on treasury every 3 owner turns ([D079](../../decisions.md#d079-individual-periodic-production-cycles), [D080](../../decisions.md#d080-interest-calculation-base), [D081](../../decisions.md#d081-multiplicative-interest-and-placement-order)).
- **Two New Production Pixel-Art Assets**:
  - `trading_post.png` (128 × 128 PNG RGBA, centered 32px South road seam).
  - `bank.png` (128 × 128 PNG RGBA, all 4 Grass edges).
- **Seven Prebuilt Orientation Textures**: One additional Straight Road, three Road Curves and three Road Ends. All six catalog entries retain their base illustrations and sampling weights.
- **Match Parameters**:
  - Starting gold: 0 per player ([D075](../../decisions.md#d075-starting-gold)); no production before the first draw.
  - Economic victory threshold: 100 gold ([D084](../../decisions.md#d084-configurable-victory-threshold)).
- **Immediate Production Eligibility**:
  - Newly constructed tiles produce on the same turn during end-of-turn resolution ([D047](../../decisions.md#d047-immediate-production-eligibility)).
- **Deterministic Periodic & Compounding Interest Engine**:
  - Individual cycle tracking per instance; placement turn counts as turn 1 ([D079](../../decisions.md#d079-individual-periodic-production-cycles)).
  - Oldest-to-newest placement resolution order for compounding interest across multiple due Banks ([D081](../../decisions.md#d081-multiplicative-interest-and-placement-order)).
  - Integer half-up rounding (`(treasury * 5 + 50) / 100`) applied immediately to running balance ([D082](../../decisions.md#d082-integer-resources-and-rounding)).
- **Board State Legibility & Inspection**:
  - Conditionally inactive tiles (e.g. disconnected Trading Post) visually desaturated ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
  - Discrete square cycle indicators on periodic tiles (green for completed steps) ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
  - Clicking any board tile opens inspection details in the sidebar ([D091](../../decisions.md#d091-board-state-visualization-and-inspection), [D092](../../decisions.md#d092-sidebar-tile-inspection)).
- **Ergonomics & Visual Feedback**:
  - Unaffordable reserve tiles show red cost text and localized insufficient-gold notice without activating board highlights ([D087](../../decisions.md#d087-unaffordable-reserve-tile-consultation)).
  - Draw cards display construction cost and affordability notice ([D098](../../decisions.md#d098-construction-cost-in-draw-cards)).
  - Resource gain floating pops (`+1`, `+3`, `+5`) and spending pops (`-4`, `-8`) with fade-out animation ([D085](../../decisions.md#d085-production-pop-and-fade-out), [D097](../../decisions.md#d097-construction-spending-feedback)).
  - Read-only HUD treasury forecast (`Current / 100 (+Predicted)`) and progress bar extension ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
  - Input isolation during resolution: camera and inspection enabled; mutations and duplicate end-turn blocked ([D094](../../decisions.md#d094-read-only-interaction-during-resolution)).
  - Territorial blockage does not trigger defeat; blocked players continue drawing, reserving, and producing ([D101](../../decisions.md#d101-continue-when-territorially-blocked)).

---

## 3. Explicit Exclusions for I04

The following systems are strictly out of scope for I04:
- **No Activatable Tile Abilities**: Abilities remain planned for I05 ([D041](../../decisions.md#d041-tile-abilities)).
- **No Merchant Structures**: Dedicated market purchases remain planned for I05 ([D040](../../decisions.md#d040-merchant-specialization)).
- **No Military or Religious Resources / Pillars**: Economic victory only; tri-pillar deferred to I06 ([D007](../../decisions.md#d007-three-victory-paths)).
- **No Provinces or Regional Rewards**: Provinces deferred to I07 ([D038](../../decisions.md#d038-provinces), [D042](../../decisions.md#d042-province-rewards)).
- **No Opponent Tile Replacement or Demolition**: Board contestation deferred to I08.
- **No Rarity Weighting or Synergies**: Pure uniform random sampling in I04; rarity tiers deferred to I09 ([D069](../../decisions.md#d069-tile-rarity)).
- **No Single-Player AI Opponents**: Two-player local hot-seat only; AI deferred to I10.
- **No Passive Artifacts**: Deferred to I11 ([D071](../../decisions.md#d071-passive-artifacts)).
- **No Meta-Progression or Unlocks**: Match experience deferred to I12 ([D072](../../decisions.md#d072-persistent-experience-and-unlocks)).
- **No Campaign Mode**: Campaigns deferred to I13 ([D073](../../decisions.md#d073-progressive-campaign)).
- **No Global Road Network Pathfinding**: Road connection checks evaluate strictly direct contacting orthogonal neighbors ([D089](../../decisions.md#d089-definition-specific-production-conditions)).
- **No Voluntary Discarding Outside Full-Reserve Replacement**: Discarding allowed exclusively when replacing in a full reserve ([D100](../../decisions.md#d100-discard-only-through-full-reserve-replacement)).
