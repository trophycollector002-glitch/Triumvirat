# Project Roadmap

This document outlines the delivery roadmap for **Triumvirat**. In accordance with the [Gameplay First](WORKFLOW.md#41-gameplay-first) principle, every gameplay iteration produces a complete, playable release.

> **Note on Maturity**: Iterations beyond the active scope remain **provisional** and are subject to adjustment based on owner playtests. Graphical quality is maintained from early prototypes; iteration `I07` represents artistic enrichment and harmonization rather than an initial visual baseline. Iteration `I01` establishes the authoritative playable gameplay baseline (`v0.1.0`).

---

## Iteration Overview

| Identifier | Target Version | Focus | Player-Facing Playable Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| **I00** | — | Project Foundation | Technical foundation, tooling, CI, and validation (Technical exception) | **Completed** |
| **I01** | `v0.1.0` | First Playable Prototype | Complete simplified 2-player local match with single-tile placement, gold economy, and victory | **Completed** |
| **I02** | `v0.2.0` | Tile Connectivity | Strategic placement governed by 4-edge compatibility | *Provisional / Planned* |
| **I03** | `v0.3.0` | Economy | Gold management and building acquisition cycles | *Provisional* |
| **I04** | `v0.4.0` | Victory Paths | Three distinct victory routes: Economic, Military, Religious | *Provisional* |
| **I05** | `v0.5.0` | Building Synergies | Interactive bonuses between buildings and territorial clusters | *Provisional* |
| **I06** | `v0.6.0` | AI Opponent | Full solo match against a computer-controlled opponent | *Provisional* |
| **I07** | `v0.7.0` | Artistic Identity | Harmonized production pixel art, visual feedback, and polish | *Provisional* |
| **I08** | `v0.8.0` | Strategic Depth | Expanded building catalog and advanced strategic options | *Provisional* |
| **I09** | `v0.9.0` | User Experience | Menus, audio, configuration settings, and save/load systems | *Provisional* |
| **I10** | `v1.0.0` | Stabilization | Balance tuning, bug fixing, and distribution-ready packaging | *Provisional* |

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
- **Status**: **Completed** (Formally approved by Product Owner; Windows executable `v0.1.0` delivered; remote CI #49086279378 verified; first playable prototype baseline established).

### I02 — Tile Connectivity
- **Target Version**: `v0.2.0`
- **Objective**: Introduce tactical depth through edge constraints.
- **Expected Playable Result**: Placement validity governed by independently defined 4-edge compatibility, creating strategic board planning and territorial borders.
- **Status**: *Provisional / Planned* (Pending functional and technical specifications)

### I03 — Economy
- **Target Version**: `v0.3.0`
- **Objective**: Integrate resource acquisition and building costs.
- **Expected Playable Result**: Turn-based gold accumulation, purchase costs for buildings, and resource-driven placement decisions.
- **Status**: *Provisional / Planned*

### I04 — Victory Paths
- **Target Version**: `v0.4.0`
- **Objective**: Implement the core strategic tri-pillar victory model.
- **Expected Playable Result**: Dynamic tracking and triggering of Economic, Military, and Religious victory conditions.
- **Status**: *Provisional / Planned*

### I05 — Building Synergies
- **Target Version**: `v0.5.0`
- **Objective**: Reward thoughtful territorial layout.
- **Expected Playable Result**: Adjacency bonuses and systemic interactions between complementary medieval structures.
- **Status**: *Provisional / Planned*

### I06 — AI Opponent
- **Target Version**: `v0.6.0`
- **Objective**: Provide a complete single-player offline experience.
- **Expected Playable Result**: Playable match against an automated AI competitor executing valid placements and pursuing victory conditions.
- **Status**: *Provisional / Planned*

### I07 — Artistic Identity
- **Target Version**: `v0.7.0`
- **Objective**: Elevate and harmonize the game's medieval pixel-art aesthetic.
- **Expected Playable Result**: Cohesive illustrated tile catalog, fluid procedural animations (tweens/shaders), and rich visual feedback for all gameplay events.
- **Status**: *Provisional / Planned*

### I08 — Strategic Depth
- **Target Version**: `v0.8.0`
- **Objective**: Broaden tactical variety and player choices.
- **Expected Playable Result**: Expanded building roster, specialized terrain modifiers, and deeper placement strategies.
- **Status**: *Provisional / Planned*

### I09 — User Experience
- **Target Version**: `v0.9.0`
- **Objective**: Build out complete game shell and accessibility.
- **Expected Playable Result**: Title screen, settings menus (audio, display, input), game state persistence (save/load), and polished HUD.
- **Status**: *Provisional / Planned*

### I10 — Stabilization & Release
- **Target Version**: `v1.0.0`
- **Objective**: Final polish, balancing, and release readiness.
- **Expected Playable Result**: Balanced, bug-free, distribution-ready Windows release candidate.
- **Status**: *Provisional / Planned*
