# I06 — Tri-Pillar Victory Paths: Backlog

### I06-P01: Specifications
- **Scope**: Consolidate decisions D129-D142, outline iteration scope, functional specification, technical specification, backlog, and acceptance criteria.
- **Deliverables**: Canonical documentation suite for I06.
- **Status**: Completed.

### I06-P02: Multi-resource Domain Engine
- **Scope**: Implement independent resource tracking (Gold, Military, Faith), configurable thresholds, typed multi-resource construction costs and production fields, atomic deduction logic, resource-aware forecasting, and simultaneous multi-path victory evaluation. Register the `barracks` and `church` data definitions (placeholder assets).
- **Deliverables**: Hardened domain logic, comprehensive unit tests for mixed-resource mechanics.
- **Status**: Implemented (in review).

### I06-P03: Production Artwork
- **Scope**: Normalize and integrate the five illustrations supplied by the Product Owner, with canonical grass boundaries on both buildings.
- **Deliverables**: Opaque 128 × 128 Barracks and Church tiles, transparent 32 × 32 Gold, Military, and Faith icons, deterministic Pillow preparation, and review images in `build/previews/i06-p03/`. See the [artwork pipeline](../../art/asset-pipeline.md#i06-building-and-resource-artwork).
- **Status**: Implemented and locally validated. Product Owner visual review pending.
- **Temporary D022 exception**: Preserve the permanent and archived v0.5.0 executable through P03 because the transitional UI still animates non-gold production as gold. Retain the stable build for play until P04 provides coherent multi-resource presentation.

### I06-P04: Resource Presentation and Feedback
- **Scope**: Update the HUD to track three resources per player using the new icons. Update `TileInformation` and all drafting/merchant modals to correctly display required resources. Generalize `ResourcePop` to utilize resource-specific colors and icons for spending and production.
- **Deliverables**: Fully localized, real-time updated tri-pillar interface components and visual feedback logic.
- **Mandatory transition correction**: Route non-gold production events to their own resource animations and counters. Verify that Barracks production appears as military and Church production appears as faith, including a resolution where all three resources are produced.
- **P02 test follow-up**: Compare forecasts and real resolution across all three resources together, including changes after construction, merchant purchases and connectivity, due bank interest, and repeated forecast calls that leave RNG and periodic counters unchanged.
- **Status**: Implemented (in review).

### I06-P05: Victory Presentation and Playable Integration
- **Scope**: Connect domain victory states (all 7 combinations) to a personalized `VictoryModal`. Ensure smooth transition sequences from End-of-Turn resolution. Provide a complete playable match executable verifying all 11 definitions.
- **Deliverables**: Custom victory presentation, standalone executable, integration tests.
- **P02 test follow-up**: Exercise victory paths with resources actually earned in ordered production records, including threshold overshoot and a later pillar reached in the same resolution. Cover simultaneous military or faith victory with economic victory reached through final bank interest, action rejection after victory, and restart after a completed victory. Verify both 2-gold merchant purchases and reserve replacement with independent military and faith balances, play through each individual victory path, and cover all 11 definitions across the integration suite.
- **Status**: Planned.

### I06-VAL01: Iteration Validation
- **Scope**: Execute full unified regression testing, verify all 25 acceptance criteria, and perform Product Owner visual and gameplay manual reviews.
- **Deliverables**: Quality assurance sign-off, visual evidence logs.
- **Status**: Planned.

### I06-REL01: Release Closure
- **Scope**: Finalize documentation, update `STATUS.md`, `ROADMAP.md`, `CHANGELOG.md`, create `v0.6.0` release notes, tag, and export the official binary.
- **Deliverables**: v0.6.0 archived release executable.
- **Status**: Planned.
