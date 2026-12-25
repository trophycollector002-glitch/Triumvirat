# Project Roadmap

This document outlines the delivery roadmap for **Triumvirat**. In accordance with the [Gameplay First](WORKFLOW.md#41-gameplay-first) principle, every gameplay iteration produces a complete, playable release.

> **Note on Maturity**: Iterations beyond the active scope remain **provisional** and are subject to adjustment based on owner playtests. Graphical quality is maintained throughout development, with a dedicated high-end polish phase planned once core gameplay systems stabilize. Iterations `I01` through `I03` establish the authoritative playable gameplay baseline (`v0.1.0`, `v0.2.0`, `v0.3.0`).

---

## Iteration Overview

| Identifier | Target Version | Focus | Player-Facing Playable Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| **I00** | — | Project Foundation | Technical foundation, tooling, CI, and validation (Technical exception) | **Completed** |
| **I01** | `v0.1.0` | First Playable Prototype | Complete simplified 2-player local match with single-tile placement, gold economy, and victory | **Completed** |
| **I02** | `v0.2.0` | Tile Connectivity | Strategic placement governed by 4-edge compatibility, minimal road catalog, and edge mismatch feedback | **Completed** |
| **I03** | `v0.3.0` | Acquisition & Reserve | Turn-by-turn acquisition from 3 offers, personal reserve (6 tiles), discard replacement, direct placement | **Completed** |
| **I04** | `v0.4.0` | Economy & Turn Lifecycle | Target 3-phase turn lifecycle (Draw -> Actions -> End-of-turn production & victory), paid construction, Trading Post & Bank, selective road rotation | **Completed** |
| **I05** | `v0.5.0` | Abilities & Merchants | Activatable tile abilities, merchant structures, and specialized drafting catalogs | **Completed** |
| **I06** | `v0.6.0` | Tri-Pillar Victory Paths | Three distinct strategic victory routes: Economic, Military, and Religious | **Completed** |
| **I07** | `v0.7.0` | Provinces & Rewards | Twelve board provinces, majority control, regional resource rewards, and Strategic Province View | **Completed** |
| **I08** | `v0.8.0` | Territorial Confrontation | Opponent tile replacement, territorial contestation, and defense mechanics | *Planned / Next Milestone* |
| **I09** | `v0.9.0` | Synergies & Rarity | Five-tier tile rarity (Common to Legendary), weighted drafting probabilities, building synergies | *Provisional* |
| **I10** | `v0.10.0` | AI Opponents | Autonomous computer-controlled competitor for single-player matches | *Provisional* |
| **I11** | `v0.11.0` | Passive Artifacts | Camp-level passive artifacts modifying characteristics or rules (reserve capacity, starting gold, etc.) | *Provisional* |
| **I12** | `v0.12.0` | Experience & Unlocks | Match experience, persistent tile and artifact definition unlocks, progression tracking | *Provisional* |
| **I13** | `v0.13.0` | Campaign & Difficulty | Structured campaign mode facing progressively stronger opposing camps and escalating difficulty | *Provisional* |
| **I14+** | `v0.14.0+` | MVP Completion & Polish | Cross-cutting features, complete game shell (settings, menus), balance tuning, and release readiness | *Provisional* |
| **Final** | `v1.0.0` | Complete Polished MVP | Complete, balanced, and polished Minimum Viable Product of all target mechanics | *Target Milestone* |
| **Post-Release** | `v1.1.0+` | Content Expansions | Additional tile definitions, artifacts, campaigns, and advanced gameplay modes | *Future Vision* |

---

## Detailed Iteration Profiles

### I00 — Project Foundation
- **Target Version**: Initial pre-release baseline
- **Objective**: Establish the development environment, AI collaboration governance, tooling, testing harness, and export pipeline.
- **Expected Result**: Operational repository, automated validation harness, and verified Windows export pipeline. (Sole technical initialization exception; no playable gameplay match).
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable delivered; remote CI verified).

### I01 — First Playable Prototype
- **Target Version**: `v0.1.0`
- **Objective**: Deliver the first end-to-end playable prototype with fundamental territorial placement, start-of-turn resource production, and economic victory.
- **Expected Playable Result**: A complete, self-contained 2-player local hot-seat match on a 12 × 12 scrollable board featuring contiguous orthogonal House (`Maison`) placement, turn-by-turn gold accumulation (+1 gold/House/turn), economic victory at 20 gold, and clean match restart.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.1.0` delivered; remote CI #49086279378 and release CI #49089579268 verified; first playable prototype baseline established).

### I02 — Tile Connectivity
- **Target Version**: `v0.2.0`
- **Objective**: Introduce tactical depth through four-edge compatibility rules ([D006](docs/decisions.md#d006-four-edge-tile-connectivity-model), [D033](docs/decisions.md#d033-physical-tile-edges-and-tile-composition)–[D036](docs/decisions.md#d036-compatibility-with-all-neighbors), [D050](docs/decisions.md#d050-i02-edge-types)–[D053](docs/decisions.md#d053-edge-incompatibility-feedback)).
- **Expected Playable Result**: Placement validity governed by strict cardinal edge matching (Grass and Road) across all occupied neighbors, with four selectable tile definitions (House and three roads), visible contacting edge mismatch highlights, and zero-resource road economics.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.2.0` delivered; remote CI verified; four-edge connectivity and four-tile catalog baseline established).

### I03 — Standard Acquisition & Personal Reserve
- **Target Version**: `v0.3.0`
- **Objective**: Introduce tile drafting and inventory management ([D037](docs/decisions.md#d037-tile-acquisition-and-merchants), [D044](docs/decisions.md#d044-extensible-reserve-capacity), [D045](docs/decisions.md#d045-full-reserve-replacement), [D054](docs/decisions.md#d054-empty-initial-reserve)–[D068](docs/decisions.md#d068-optional-functional-tile-descriptions)).
- **Expected Playable Result**: Three distinct tile offers per turn with real-time compatibility badges, personal tile reserve (capacity 6, 2 × 3 grid), voluntary discard replacement modal, direct slot-based placement activation, optional functional descriptions, and native FR/EN localization.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.3.0` delivered; remote CI [#49136650100](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49136650100) verified; 55/55 acceptance criteria verified; standalone playtest approved).

### I04 — Economy & Target Turn Lifecycle
- **Target Version**: `v0.4.0`
- **Objective**: Transition to the target 3-phase turn lifecycle (Draw -> Actions -> End-of-turn production & victory check), implement free drawing and paid construction, and introduce conditional and periodic production tiles ([D046](docs/decisions.md#d046-target-turn-lifecycle), [D047](docs/decisions.md#d047-immediate-production-eligibility), [D070](docs/decisions.md#d070-free-drawing-and-paid-placement)–[D101](docs/decisions.md#d101-continue-when-territorially-blocked)).
- **Expected Playable Result**: Free uniform tile drawing (without anti-blocking guarantee), paid tile placement with atomic treasury deduction, 6-tile production catalog (adding Trading Post and Bank), conditional road-connected production, periodic 3-turn compounding interest with half-up rounding, animated end-of-turn production sequence, treasury forecast in HUD (`X / 100 (+Y)`), board tile inspection, and victory threshold at 100 gold.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.4.0` delivered; remote CI [#49650086018](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49650086018) verified; 55/55 acceptance criteria verified; standalone playtest approved).

### I05 — Tile Abilities & Merchants
- **Target Version**: `v0.5.0`
- **Objective**: Integrate activatable abilities and specialized merchant drafting ([D040](docs/decisions.md#d040-merchant-specialization), [D041](docs/decisions.md#d041-tile-abilities), [D048](docs/decisions.md#d048-ability-activation-delay), [D049](docs/decisions.md#d049-ability-usage-frequency), [D109](docs/decisions.md#d109-distinct-merchant-purchase-prices)–[D128](docs/decisions.md#d128-historical-decision-reconciliation-for-i05)).
- **Expected Playable Result**: Three merchant structures (General Market, Materials Merchant, Merchants Guild) with thematic drafting catalogs, dedicated purchase pricing, road-connected activation, independent per-instance allowances, full-reserve replacement in actions phase, board ability indicators, and connected Guild passive revenue (+2 gold).
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.5.0` delivered; remote CI #50650087455 verified; 36/36 acceptance criteria verified; standalone playtest approved).

### I06 — Tri-Pillar Victory Paths
- **Target Version**: `v0.6.0`
- **Objective**: Implement the full strategic tri-pillar victory model ([D007](docs/decisions.md#d007-three-victory-paths), [D129](docs/decisions.md#d129-three-accumulated-and-spendable-resources)–[D143](docs/decisions.md#d143-adaptive-production-presentation)).
- **Expected Playable Result**: Dynamic tracking and triggering of three distinct victory routes: Economic, Military, and Religious supremacy across all seven possible combinations, an 11-definition production catalog with Barracks and Church, multi-resource HUD with independent thresholds and real-time forecasts, multi-resource construction and affordability diagnostics, adaptive overlapping production cascade (D143), and composable thematic victory modal.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.6.0` delivered; 25/25 acceptance criteria verified; standalone playtest approved; tri-pillar victory baseline established).

### I07 — Provinces & Regional Rewards
- **Target Version**: `v0.7.0`
- **Objective**: Partition board into twelve provinces with territorial majority control, regional rewards, strategic view mode, and animated activation ([D038](docs/decisions.md#d038-provinces), [D042](docs/decisions.md#d042-province-rewards), [D144](docs/decisions.md#d144-irregular-grid-partitioning)–[D161](docs/decisions.md#d161-historical-decision-reconciliation-for-i07)).
- **Expected Playable Result**: Canonical 12-province reference map across the 12 × 12 board, absolute-majority control ($\lfloor \text{size} / 2 \rfloor + 1$), full-occupation activation, recurring Gold, Military, and Faith rewards, mixed-resource territories, bank interest compounding, Strategic Province View (`V`) with landmark preservation, fixed screen-space hover card with segmented occupation bar, non-blocking cascading tile-lift activation animation, and recurring territorial production pulses.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.7.0` delivered; 39/39 acceptance criteria verified; standalone playtest approved; provincial baseline established).

### I08 — Territorial Confrontation
- **Target Version**: `v0.8.0`
- **Objective**: Enable direct territorial contestation, military attacks, religious conversions, and tile replacement ([D038](docs/decisions.md#d038-provinces)).
- **Expected Playable Result**: Tactical replacement of opponent tiles, disruption of opponent production lines, and defensive counter-mechanics.
- **Status**: *Planned / Next Milestone*

### I09 — Synergies & Rarity
- **Target Version**: `v0.9.0`
- **Objective**: Deepen gameplay through building synergies, progressive drafting rarity, and catalog diversity.
- **Expected Playable Result**: Five-tier tile rarity model (Common, Uncommon, Rare, Epic, Legendary) with configurable draw probabilities ([D069](docs/decisions.md#d069-tile-rarity)), adjacency bonuses between complementary buildings, and expanded catalog definitions.
- **Status**: *Provisional / Planned*

### I10 — AI Opponents
- **Target Version**: `v0.10.0`
- **Objective**: Deliver single-player gameplay against an autonomous computer-controlled competitor.
- **Expected Playable Result**: Heuristic/tree-based AI opponent capable of drafting, managing reserves, placing tiles according to territorial strategy, and competing across all active victory paths.
- **Status**: *Provisional / Planned*

### I11 — Passive Artifacts
- **Target Version**: `v0.11.0`
- **Objective**: Introduce passive artifacts providing camp-wide persistent enhancements ([D071](docs/decisions.md#d071-passive-artifacts)).
- **Expected Playable Result**: Artifact selection and equipping interface, passive modifiers to reserve capacity, starting gold, economic yield, and tactical allowances.
- **Status**: *Provisional / Planned*

### I12 — Experience & Unlocks
- **Target Version**: `v0.12.0`
- **Objective**: Implement match experience accumulation and persistent progression ([D072](docs/decisions.md#d072-persistent-experience-and-unlocks)).
- **Expected Playable Result**: Post-match experience calculation, level progression, persistent unlock tree for tile definitions and artifacts, and progression profiles.
- **Status**: *Provisional / Planned*

### I13 — Campaign & Difficulty
- **Target Version**: `v0.13.0`
- **Objective**: Deliver structured narrative and battle campaigns facing escalating challenge ([D073](docs/decisions.md#d073-progressive-campaign)).
- **Expected Playable Result**: Campaign map/stage selector, tailored opposing camp setups, progressive difficulty curves, and custom match objectives.
- **Status**: *Provisional / Planned*

### I14+ — MVP Completion & Polish
- **Target Version**: `v0.14.0+`
- **Objective**: Unify all systems, complete game shell, polish audio/visuals, and perform competitive balance tuning ([D074](docs/decisions.md#d074-complete-mvp-and-release-strategy)).
- **Expected Playable Result**: Complete game menus, audio soundscapes, advanced visual animations, accessibility settings, and distribution-ready packaging.
- **Status**: *Provisional / Planned*

### Final — Complete Polished MVP
- **Target Version**: `v1.0.0`
- **Objective**: Deliver the complete, balanced, and polished commercial-quality MVP release.
- **Status**: *Target Release*

### Post-Release — Content Expansions
- **Target Version**: `v1.1.0+`
- **Objective**: Ongoing live content drops including new tile definitions, specialized artifacts, campaign chapters, and community features.
- **Status**: *Future Vision*
