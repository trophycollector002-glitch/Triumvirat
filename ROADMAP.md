# Project Roadmap

This document outlines the delivery roadmap for **Triumvirat**. In accordance with the [Gameplay First](WORKFLOW.md#41-gameplay-first) principle, every gameplay iteration produces a complete, playable release.

> **Note on Maturity**: Iterations beyond the active scope remain **provisional** and are subject to adjustment based on owner playtests. Graphical quality is maintained throughout development, with a dedicated high-end polish phase planned once core gameplay systems stabilize. Iterations `I01` and `I02` establish the authoritative playable gameplay baseline (`v0.1.0`, `v0.2.0`).

---

## Iteration Overview

| Identifier | Target Version | Focus | Player-Facing Playable Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| **I00** | — | Project Foundation | Technical foundation, tooling, CI, and validation (Technical exception) | **Completed** |
| **I01** | `v0.1.0` | First Playable Prototype | Complete simplified 2-player local match with single-tile placement, gold economy, and victory | **Completed** |
| **I02** | `v0.2.0` | Tile Connectivity | Strategic placement governed by 4-edge compatibility, minimal road catalog, and edge mismatch feedback | **Completed** |
| **I03** | `v0.3.0` | Acquisition & Reserve | Turn-by-turn acquisition from 3 offers, personal reserve (6 tiles), and anti-blocking guarantee | *Planned* |
| **I04** | `v0.4.0` | Economy & Turn Lifecycle | Target 3-phase turn lifecycle (Acquisition -> Actions -> End-of-turn production & victory evaluation) | *Provisional* |
| **I05** | `v0.5.0` | Abilities & Merchants | Activatable tile abilities, merchant structures, and specialized drafting catalogs | *Provisional* |
| **I06** | `v0.6.0` | Tri-Pillar Victory Paths | Three distinct strategic victory routes: Economic, Military, and Religious | *Provisional* |
| **I07** | `v0.7.0` | Provinces & Rewards | Board provinces, majority control, and regional resource rewards | *Provisional* |
| **I08** | `v0.8.0` | Territorial Confrontation | Opponent tile replacement, territorial contestation, and defense mechanics | *Provisional* |
| **I09+** | `v0.9.0` | Synergies, AI & Systems | Building synergies, solo match against AI opponent, expanded catalog, and persistent progression | *Provisional* |
| **I10** | `v1.0.0` | High-End Polish & Release | Dedicated high-end visual, audio, and ergonomic polish, balance tuning, and distribution readiness | *Provisional* |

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
- **Objective**: Introduce tile drafting and inventory management ([D037](docs/decisions.md#d037-tile-acquisition-and-merchants), [D039](docs/decisions.md#d039-conditional-anti-blocking-guarantee), [D044](docs/decisions.md#d044-extensible-reserve-capacity), [D045](docs/decisions.md#d045-full-reserve-replacement), [D054](docs/decisions.md#d054-empty-initial-reserve)–[D068](docs/decisions.md#d068-optional-functional-tile-descriptions)).
- **Expected Playable Result**: Three distinct tile offers per turn with real-time compatibility badges, personal tile reserve (capacity 6, 2 × 3 grid), voluntary discard replacement modal, direct slot-based placement activation, optional functional descriptions, and native FR/EN localization.
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.3.0` delivered; 54/55 acceptance criteria verified; standalone playtest approved).

### I04 — Economy & Target Turn Lifecycle
- **Target Version**: `v0.4.0`
- **Objective**: Transition to the target 3-phase turn lifecycle and dynamic building costs ([D046](docs/decisions.md#d046-target-turn-lifecycle), [D047](docs/decisions.md#d047-immediate-production-eligibility)).
- **Expected Playable Result**: Acquisition phase -> Actions phase -> End-of-turn production & victory check; newly placed tiles produce immediately on the same turn.
- **Status**: *Planned* (Next planned iteration)

### I05 — Tile Abilities & Merchants
- **Target Version**: `v0.5.0`
- **Objective**: Integrate activatable abilities and specialized merchant drafting ([D040](docs/decisions.md#d040-merchant-specialization), [D041](docs/decisions.md#d041-tile-abilities), [D048](docs/decisions.md#d048-ability-activation-delay), [D049](docs/decisions.md#d049-ability-usage-frequency)).
- **Expected Playable Result**: Tiles with special tactical abilities (e.g. purchasing extra tiles), and merchant structures offering thematic drafts.
- **Status**: *Provisional / Planned*

### I06 — Tri-Pillar Victory Paths
- **Target Version**: `v0.6.0`
- **Objective**: Implement the full strategic tri-pillar victory model ([D007](docs/decisions.md#d007-three-victory-paths)).
- **Expected Playable Result**: Dynamic tracking and triggering of three distinct victory routes: Economic, Military, and Religious supremacy.
- **Status**: *Provisional / Planned*

### I07 — Provinces & Regional Rewards
- **Target Version**: `v0.7.0`
- **Objective**: Partition board into provinces with territorial control rewards ([D038](docs/decisions.md#d038-provinces), [D042](docs/decisions.md#d042-province-rewards)).
- **Expected Playable Result**: Regional province boundaries, majority control evaluation, and province rewards across gold, military, and faith.
- **Status**: *Provisional / Planned*

### I08 — Territorial Confrontation
- **Target Version**: `v0.8.0`
- **Objective**: Enable direct territorial contestation and tile replacement ([D038](docs/decisions.md#d038-provinces)).
- **Expected Playable Result**: Tactical replacement of opponent tiles, disruption of opponent production lines, and defensive counter-mechanics.
- **Status**: *Provisional / Planned*

### I09+ — Synergies, AI Opponent & Expanded Systems
- **Target Version**: `v0.9.0`
- **Objective**: Deepen gameplay through building synergies, progressive drafting rarity, and single-player capability.
- **Expected Playable Result**: Five-tier tile rarity model (Common to Legendary) with configurable draw probabilities ([D069](docs/decisions.md#d069-tile-rarity)), adjacency bonuses between complementary buildings, single-player match against autonomous AI competitor, expanded catalog, and persistent progression.
- **Status**: *Provisional / Planned*

### I10 — Dedicated High-End Polish & Release
- **Target Version**: `v1.0.0`
- **Objective**: Final AAA-level sensory, audio, and ergonomic polish phase.
- **Expected Playable Result**: Fluid procedural animations, rich soundscapes, complete game shell (settings, menus), balance tuning, and distribution-ready packaging.
- **Status**: *Provisional / Planned*
