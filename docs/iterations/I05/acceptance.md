# Iteration I05 — Acceptance Criteria: Tile Abilities & Merchants

This document establishes the authoritative, measurable acceptance criteria for Iteration `I05` (`v0.5.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

As of `I05-P03`, **19 of 36 criteria are verified** (domain layer and production tile assets completed and verified by 111 GDScript tests, 3,431 assertions, and 19 Python tests; UI modal views, commercial transactions, and board indicator pips pending P04/P05).

---

## 1. Catalog, Topologies & Assets

- [x] **AC-CAT-01 (Nine-Definition Production Catalog)**: The production catalog registers exactly 9 valid definitions: `house`, `straight_road`, `road_curve`, `road_end`, `trading_post`, `bank`, `general_market`, `materials_merchant`, and `merchants_guild` ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs), [D127](../../decisions.md#d127-scope-limitation-for-iteration-i05)).
- [x] **AC-CAT-02 (Merchant Fixed Topologies and Orientation)**: The three merchants adhere to canonical N/E/S/W edge orders (`general_market`: Grass/Grass/Road/Grass, `materials_merchant`: Road/Grass/Road/Grass, `merchants_guild`: Grass/Road/Road/Road), have fixed orientation 0°, and authorize no rotation ([D118](../../decisions.md#d118-fixed-merchant-edge-topologies), [D120](../../decisions.md#d120-fixed-orientation-for-merchants-no-rotation)).
- [x] **AC-CAT-03 (Three Production-Quality Tile Assets)**: `general_market.png`, `materials_merchant.png`, and `merchants_guild.png` adhere to 128 × 128 pixel-art standards, centered 32px road contacts, match medieval art direction, and pass Python asset validation ([D011](../../decisions.md#d011-medieval-pixel-art), [D014](../../decisions.md#d014-technical-asset-tooling)).

---

## 2. Pricing & Economic Invariants

- [x] **AC-ECON-01 (Authoritative Purchase & Construction Prices)**: Each definition configures its approved integer `purchase_price` (Roads 1g; House, Trading Post, General Market, Materials Merchant 2g; Bank, Merchants Guild 3g) and preserves its approved `placement_cost` (House and Roads 0g; Materials Merchant 3g; Trading Post and General Market 4g; Merchants Guild 6g; Bank 8g) ([D122](../../decisions.md#d122-merchant-construction-costs), [D123](../../decisions.md#d123-production-catalog-purchase-prices)).
- [x] **AC-ECON-02 (Free Standard Turn Draw Preserved)**: Standard turn-start drawing remains completely free, regardless of player gold balance or the presence of merchant tiles ([D070](../../decisions.md#d070-free-drawing-and-paid-placement), [D109](../../decisions.md#d109-distinct-merchant-purchase-prices)).
- [ ] **AC-ECON-03 (Separate Purchase and Construction Costs Displayed)**: Merchant proposal cards distinctly show the purchase price badge (`Prix d'achat: X or`) and construction cost label (`Coût de pose: Y or`), preventing player confusion between drafting fees and placement spending ([D109](../../decisions.md#d109-distinct-merchant-purchase-prices), [D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)).
- [ ] **AC-ECON-04 (Affordability Gating & Missing Gold Restrictions)**: If a player's treasury is strictly less than an offer's `purchase_price`, the purchase button is disabled with explicit localized text indicating the missing amount ([D108](../../decisions.md#d108-explicit-placement-restriction-feedback), [D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)).

---

## 3. Merchant Connectivity & Activation

- [x] **AC-CONN-01 (Multi-Edge Candidate Road Activation)**: Connecting *at least one* candidate road edge of a merchant to an orthogonally adjacent road edge satisfies its activation condition; multiple connections grant no additional bonus ([D119](../../decisions.md#d119-activation-via-any-candidate-connected-road-edge)).
- [x] **AC-CONN-02 (Owner-Independent Road Connection)**: An adjacent road tile satisfies the merchant's connection condition regardless of whether it belongs to the active player or the opponent ([D117](../../decisions.md#d117-owner-independent-connection-and-exclusive-owner-usage)).
- [ ] **AC-CONN-03 (Visual Desaturation for Disconnected Merchants)**: A merchant lacking a valid road connection renders in desaturated grayscale on the board, disables its commercial ability button, and shows an inactive status message in the sidebar ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities)).
- [ ] **AC-CONN-04 (Immediate Connection Recovery and Saturation)**: Placing a road tile adjacent to a previously disconnected merchant immediately restores full texture saturation, switches its board indicator to green, and enables commercial ability usage in the same turn ([D116](../../decisions.md#d116-road-connection-requirement-for-commercial-abilities)).

---

## 4. Offer Generation, Sampling & Stability

- [x] **AC-DRAFT-01 (Uniform Random Sampling from Declared Catalog)**: Merchant offers are sampled uniformly without replacement from their declared catalog definitions (`merchant_catalog_ids`) up to a maximum of 3 distinct offers, independent of player gold, placement allowance, or board compatibility ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs), [D126](../../decisions.md#d126-uniform-random-offer-sampling-without-replacement)).
- [x] **AC-DRAFT-02 (Specialized 3-Tile Catalogs Offer All Options)**: The Materials Merchant offers all 3 roads, and the Merchants Guild offers House, Trading Post, and Bank, every owner turn without duplicates ([D114](../../decisions.md#d114-three-merchant-archetypes-and-declarative-catalogs), [D126](../../decisions.md#d126-uniform-random-offer-sampling-without-replacement)).
- [x] **AC-DRAFT-03 (Deterministic Start-of-Turn Offer Renewal Sequence)**: Seeded matches generate identical, deterministic merchant offers renewed strictly at owner turn start, executing after the standard turn draw ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal)).
- [ ] **AC-DRAFT-04 (Offer Stability Across Consultations and Cancellations)**: Opening, inspecting, or closing a merchant modal consumes zero RNG and leaves the merchant's generated offers strictly unchanged throughout that owner turn (domain RNG stability verified; modal UI pending P04) ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal)).
- [x] **AC-DRAFT-05 (Opponent Turn Invariance)**: An opponent's turn never regenerates, alters, or consumes an inactive player's merchant offers or purchase allowances ([D110](../../decisions.md#d110-per-instance-turn-based-offer-renewal)).

---

## 5. Purchase Transactions & Reserve Management

- [ ] **AC-TX-01 (Atomic Purchase into Free Reserve Slot)**: Purchasing an affordable offer with an available reserve slot ($< 6$) atomically deducts `purchase_price`, adds the tile to reserve, decrements the merchant instance's `purchase_allowance` to 0, and updates the board indicator to gray (domain atomic purchase verified; board indicator pip pending P04) ([D109](../../decisions.md#d109-distinct-merchant-purchase-prices), [D111](../../decisions.md#d111-merchant-purchase-allowance)).
- [ ] **AC-TX-02 (Full-Reserve Atomic Replacement in Actions Phase)**: Purchasing an affordable offer with a full reserve (6/6) opens the replacement view; confirming replacement atomically deducts `purchase_price`, replaces the chosen slot, sets `purchase_allowance = 0`, and discards the old tile with zero compensation (domain atomic replacement verified; replacement UI view pending P04) ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase)).
- [ ] **AC-TX-03 (Cancellation & Rollback Safety)**: Canceling a full-reserve replacement or closing the merchant modal without purchasing leaves treasury, reserve contents, reserve revision, merchant offers, and allowances completely unmodified (domain zero mutation on cancel/rejection verified; modal cancellation UI pending P04) ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase)).
- [x] **AC-TX-04 (Purchase Allowance Independence & Cadence)**: Each merchant instance allows exactly 1 purchase per owner turn; purchasing from one merchant leaves other owned merchants' allowances unaffected; purchasing consumes 0 placement allowance ([D111](../../decisions.md#d111-merchant-purchase-allowance), [D113](../../decisions.md#d113-immediate-availability-upon-construction)).
- [x] **AC-TX-05 (Immediate Usability on Construction Turn)**: A newly constructed merchant immediately generates offers upon placement and can be used to purchase a tile in the same turn, provided its road connection is satisfied ([D113](../../decisions.md#d113-immediate-availability-upon-construction)).
- [x] **AC-TX-06 (Stale Command & Re-Entrance Protection)**: Duplicate purchase clicks, outdated `reserve_revision` tokens, commands with mismatched `turn_id` / `match_generation`, or synchronous re-entrant gameplay mutations during notifications are rejected with zero state mutation ([D112](../../decisions.md#d112-full-reserve-replacement-during-merchant-purchase)).

---

## 6. Production & Turn Lifecycle

- [x] **AC-TURN-01 (Connected Merchants Guild +2 Gold Yield)**: A road-connected Merchants Guild produces +2 ordinary gold during Step 1 of end-of-turn resolution, resolving chronologically with other ordinary producers ([D121](../../decisions.md#d121-decoupled-passive-production-and-commercial-abilities)).
- [x] **AC-TURN-02 (Disconnected Merchants Guild Zero Yield)**: A disconnected Merchants Guild produces 0 gold during end-of-turn resolution ([D121](../../decisions.md#d121-decoupled-passive-production-and-commercial-abilities)).
- [ ] **AC-TURN-03 (Real-Time HUD Income Forecast Integration)**: The HUD forecast (`(+Y)`) dynamically includes +2 gold when a Merchants Guild is connected, and immediately removes it if the Guild is disconnected ([D096](../../decisions.md#d096-predicted-end-of-turn-production), [D121](../../decisions.md#d121-decoupled-passive-production-and-commercial-abilities)).
- [x] **AC-TURN-04 (Owner-Turn and Phase Gating)**: Merchant commercial abilities are strictly locked during opponent turns, during the `DRAW` phase, and during the animated `RESOLUTION` phase ([D094](../../decisions.md#d094-read-only-interaction-during-resolution), [D117](../../decisions.md#d117-owner-independent-connection-and-exclusive-owner-usage)).

---

## 7. UI, Inspection & Feedback

- [ ] **AC-UI-01 (Board Tile Inspection & Consult Offers Button)**: Left-clicking an owned, connected merchant outside placement mode displays its status and an enabled « `Consulter les offres` » button in the inspection panel ([D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)).
- [ ] **AC-UI-02 (Three-State Permanent Board Ability Indicator)**: Every placed merchant renders a permanent status pip on the board: Green (connected and ready), Gray (used this turn), or Amber (disconnected) ([D125](../../decisions.md#d125-permanent-compact-board-ability-indicator)).
- [ ] **AC-UI-03 (Commercial Purchase Spending Feedback)**: Successfully purchasing a tile displays a floating negative integer pop (`-purchase_price`) above the merchant cell, synchronized with progressive HUD treasury countdown ([D097](../../decisions.md#d097-construction-spending-feedback)).
- [ ] **AC-UI-04 (Read-Only Opponent Inspection)**: Left-clicking an opponent-owned merchant displays its identity and ownership in the sidebar, but completely hides commercial action buttons ([D117](../../decisions.md#d117-owner-independent-connection-and-exclusive-owner-usage), [D124](../../decisions.md#d124-merchant-inspection-and-commercial-modal-flow)).
- [ ] **AC-UI-05 (Full French and English Localization)**: All merchant UI headers, modal text, action buttons, inspection statuses, and error messages dynamically adapt to the active locale without missing keys ([D063](../../decisions.md#d063-game-internationalization)).

---

## 8. Verification, Pipeline & Provenance

- [x] **AC-PIPE-01 (Unified Automated Validation Suite)**: `tools/validation/validate.ps1 -RequireAll` passes completely with exit code 0 across GDScript tests, Python asset checks, smoke tests, and Git hygiene ([D014](../../decisions.md#d014-technical-asset-tooling)).
- [x] **AC-PIPE-02 (Preservation of All I01–I04 Regressions)**: All existing 100 GDScript tests (3,081 assertions) for road rotation, Bank interest, Trading Post connectivity, placement restrictions, and turn lifecycle continue to pass with zero regressions.
- [ ] **AC-PIPE-03 (Standalone Windows Executable v0.5.0)**: `tools/build/build_windows.ps1` produces a standalone Windows executable at `build/windows/Triumvirat.exe` with verified provenance manifest recording version `0.5.0` ([D022](../../decisions.md#d022-permanent-playtest-executable)).
- [ ] **AC-PIPE-04 (Complete End-to-End User-Driven Playthrough)**: A complete two-player match is playable from draw through paid merchant purchases, full-reserve replacement, road connections, economic victory, restart, and clean quit via the standalone executable.
- [ ] **AC-PIPE-05 (Product Owner Sign-Off)**: The Product Owner performs a hands-on playtest on the standalone executable and formally approves milestone closure.
