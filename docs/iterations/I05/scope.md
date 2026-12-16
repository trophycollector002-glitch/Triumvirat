# Iteration I05 — Scope & Objectives: Tile Abilities & Merchants

## 1. Executive Summary

**Iteration I05** represents the fifth major gameplay milestone of **Triumvirat**, progressing from the economic foundation (`v0.4.0`) to a feature-complete milestone centered on **Tile Abilities & Merchants** (`v0.5.0`).

In accordance with the [Gameplay First](../../WORKFLOW.md#41-gameplay-first) principle, this iteration deepens strategic drafting and territorial development:
1. Introducing **three distinct merchant archetypes** with thematic, declarative catalogs: the **General Market**, the **Materials Merchant**, and the **Merchants Guild** ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs)).
2. Establishing a two-tier acquisition economy: **free standard turn-start drafting** alongside **paid on-demand merchant purchasing** with dedicated, configurable `purchase_price` values ([D109](../../decisions.md#d109-distinct-merchant-purchase-prices), [D123](../../decisions.md#d123-production-catalog-purchase-prices)).
3. Operationalizing the game's first **concrete activatable tile abilities**, gated by road connectivity and accessed seamlessly through the board inspection interface ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities), [D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)).
4. Enforcing an intuitive **per-instance turn cadence**: independent merchant purchase allowances (1 purchase per merchant per owner turn) and deterministic, stable turn-based offer renewal ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal), [D111](../../decisions.md#d111-merchant-purchase-allowance)).
5. Permitting **full-reserve replacement** during merchant transactions in the `ACTIONS` phase, preserving the strict 6-slot reserve discipline without deadlocking full inventories ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase)).
6. Providing immediate, high-clarity **board-level ability readiness feedback** via a permanent 3-state compact visual indicator (green, gray, amber) and dynamic tile desaturation for disconnected structures ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities), [D125](../../decisions.md#d125-permanent-compact-board-ability-indicator)).
7. Expanding the catalog from six to **nine fully illustrated production definitions**, accompanied by three new original 128 × 128 pixel-art assets ([D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation), [D127](../../decisions.md#d127-scope-limitation-for-iteration-i05)).

---

## 2. Distinction of Scopes

### 2.1 Approved Target Game Design
Consolidates long-term architectural decisions [D001](../../decisions.md#d001-project-identity) through [D128](../../decisions.md#d128-historical-decision-reconciliation-for-i05):
- **Six Physical Edge Types**: Grass, Farmland, Wall, Castle interior, Forest, and Road ([D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition)).
- **Tri-Pillar Strategic Victory Paths**: Economic, Military, and Religious supremacy routes ([D007](../../decisions.md#d007-three-victory-paths)).
- **Provinces & Regional Rewards**: Partitioned regional control rewards and tile replacement contestation ([D038](../../decisions.md#d038-provinces), [D042](../../decisions.md#d042-province-rewards)).
- **Drafting Rarity & Synergies**: Five-tier tile rarity model with weighted draw probabilities ([D069](../../decisions.md#d069-tile-rarity)).
- **Single-Player AI Opponents**: Autonomous computer competitor ([D074](../../decisions.md#d074-complete-mvp-and-release-strategy)).
- **Passive Artifacts**: Camp-level persistent modifiers ([D071](../../decisions.md#d071-passive-artifacts)).
- **Meta-Progression & Campaign**: Match experience, unlock trees, and escalating campaign difficulty ([D072](../../decisions.md#d072-persistent-experience-and-unlocks), [D073](../../decisions.md#d073-progressive-campaign)).

### 2.2 Currently Implemented Baseline (`v0.4.0`)
Delivered and validated in Iteration `I04`:
- Canonical three-phase turn lifecycle: `DRAW` $\to$ `ACTIONS` $\to$ `RESOLUTION` ([D046](../../decisions.md#d046-target-turn-lifecycle)).
- Free beginning-of-turn uniform draw without anti-blocking override ([D070](../../decisions.md#d070-free-drawing-and-paid-placement), [D099](../../decisions.md#d099-remove-anti-blocking-guarantee)).
- Paid tile placement deducting `placement_cost` atomically upon valid construction ([D077](../../decisions.md#d077-configurable-base-construction-cost)).
- Prioritized placement restriction feedback (insufficient gold, quota exhausted, orientation incompatible) without misleading ghost previews ([D108](../../decisions.md#d108-explicit-placement-restriction-feedback)).
- Selective pre-placement road rotation for `straight_road` (0°/90°), `road_curve`, and `road_end` (0°/90°/180°/270°) with dedicated orientation textures ([D102](../../decisions.md#d102-selective-pre-placement-rotation)–[D107](../../decisions.md#d107-draw-compatibility-across-orientations)).
- Six production tile definitions: `house`, `straight_road`, `road_curve`, `road_end`, `trading_post` (cost 4, +3 gold conditional on South road to any owner), `bank` (cost 8, 5% compounding interest every 3 owner turns).
- Grayscale luminance desaturation for disconnected Trading Posts, and 3-step cycle progress pips for Banks.
- Real-time HUD income forecast (`X / 100 or (+Y)`) with green progress bar extension ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
- Board tile inspection displaying ownership, production rules, condition status, and periodic progress.
- Floating gain (`+X`) and spending (`-X`) resource pops synchronized with progressive HUD treasury interpolation ([D085](../../decisions.md#d085-production-pop-and-fade-out), [D097](../../decisions.md#d097-construction-spending-feedback)).
- Read-only interaction during end-of-turn animated resolution ([D094](../../decisions.md#d094-read-only-interaction-during-resolution)).

### 2.3 I05 Implementation Scope
Implemented specifically in Iteration `I05` ([D109](../../decisions.md#d109-distinct-merchant-purchase-prices)–[D128](../../decisions.md#d128-historical-decision-reconciliation-for-i05)):
- **Three Merchant Archetypes & Declarative Catalogs** ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs)):
  1. *General Market* (`general_market` / Marché généraliste): Placement cost 4g; offers all 9 production definitions; edge topology Grass/Grass/Road/Grass.
  2. *Materials Merchant* (`materials_merchant` / Marchand de matériaux): Placement cost 3g; thematic infrastructure specialist offering the 3 road definitions (`straight_road`, `road_curve`, `road_end`); edge topology Road/Grass/Road/Grass.
  3. *Merchants Guild* (`merchants_guild` / Guilde des marchands): Placement cost 6g; economic specialist offering the 3 economic buildings (`house`, `trading_post`, `bank`); produces +2 gold/turn when road-connected; edge topology Grass/Road/Road/Road.
- **Two-Tier Economy & Dedicated Purchase Pricing** ([D109](../../decisions.md#d109-distinct-merchant-purchase-prices), [D123](../../decisions.md#d123-production-catalog-purchase-prices)):
  - Free standard turn-start drawing remains unchanged.
  - Purchasing from merchants costs integer gold: Roads 1g, House/Trading Post/Market/Materials 2g, Bank/Guild 3g.
  - Construction costs (`placement_cost`) remain unchanged from I04.
- **Road Connectivity Requirement for Commercial Abilities** ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities)–[D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge)):
  - Merchants can be placed without an active road connection.
  - Ability and Guild passive production remain inactive until at least one candidate road edge connects to a neighboring road tile of *any* owner (friendly or opposing).
  - Disconnected merchants use the established cached grayscale luminance desaturation.
- **Per-Instance Turn Cadence & Offer Lifecycle** ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal)–[D113](../../decisions.md#d113-immediate-availability-upon-construction)):
  - Each merchant instance tracks independent offers and a `purchase_allowance` of 1 per owner turn.
  - Offers are sampled uniformly without replacement from declared catalog at owner turn start, remaining strictly stable throughout the turn across modal consultation and cancellation.
  - Newly constructed merchants generate initial offers immediately upon placement and are usable during the placement turn if connected.
- **Full-Reserve Replacement in Actions Phase** ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase)):
  - Purchasing with a full reserve (6/6) triggers atomic slot replacement, extending D100 into the `ACTIONS` phase.
  - Standalone voluntary discard remains strictly prohibited.
- **Fixed Orientation for Merchants** ([D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation)):
  - All three merchants are fixed at 0°. No rotation controls or variant orientation textures.
- **Inspection-Driven UI & Commercial Modal** ([D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)):
  - Left-clicking an owned, connected merchant outside placement mode displays a « Consulter les offres » (« Consult Offers ») button in the inspection sidebar.
  - Opens a dedicated commercial modal displaying proposals, separate purchase and construction costs, and real-time geometric compatibility badges.
  - Explicit affordability restriction feedback when player gold is insufficient for the purchase price.
  - Opponent merchant inspection and resolution-phase inspection remain strictly read-only.
- **Board Ability Indicator** ([D125](../../decisions.md#d125-permanent-compact-board-ability-indicator)):
  - Permanent compact indicator on board tiles: Green (available/ready), Gray (used this turn), Amber (disconnected/inactive).
- **Three Original Pixel-Art Assets**:
  - `general_market.png`, `materials_merchant.png`, `merchants_guild.png` (128 × 128 RGBA, medieval aesthetic, centered 32px road contacts).

### 2.4 Explicit Exclusions for I05 ([D127](../../decisions.md#d127-scope-limitation-for-iteration-i05))
The following systems are intentionally deferred to future iterations:
- **No Extra Placement Allowance**: Merchant purchases grant tiles to reserve; placement allowance remains strictly 1 per turn.
- **No Reserve Expansion**: Reserve capacity remains locked at 6 slots.
- **No Extra Currencies or Yields**: Single resource currency (gold); military/religious pillars remain deferred to I06.
- **No Merchant Tile Rotation**: Merchants have fixed orientation 0°; rotation remains exclusive to road tiles.
- **No Tile Rarity or Drafting Weights**: Sampling from merchant catalogs is pure uniform random without replacement; rarity tiers remain deferred to I09.
- **No Meta-Progression or Unlocks**: Full 9-tile catalog is accessible from round 1.
- **No Paid Rerolls or Anti-Blocking Guarantees**: Merchant offers cannot be rerolled within a turn.

---

## 3. Success Criteria & Verification Strategy

Iteration I05 will be judged complete when:
1. **Domain Integrity**: All 9 definitions, purchase transactions, independent allowances, candidate edge connectivity, and full-reserve replacements pass strict unit test coverage with 0 regressions on I01–I04 mechanics.
2. **Deterministic Reproducibility**: Seeded matches generate identical, stable merchant offers and turn-start draws.
3. **Visual & UX Clarity**: Commercial modal clearly distinguishes purchase price from construction cost; board indicator unambiguously reflects readiness (green/gray/amber); disconnected merchants desaturate smoothly.
4. **Standalone Delivery**: A Windows standalone release candidate (`v0.5.0`) at `build/windows/Triumvirat.exe` passes unified validation (`validate.ps1 -RequireAll`) and the 30-frame smoke test with clean provenance.
5. **Product Owner Sign-Off**: The Product Owner successfully playtests a complete match on the standalone executable and approves all visual and functional deliverables.
