# I06 — Tri-Pillar Victory Paths: Backlog

### I06-P01: Specifications
- **Scope**: Consolidate decisions D129-D142, outline iteration scope, functional specification, technical specification, backlog, and acceptance criteria.
- **Deliverables**: Canonical documentation suite for I06.
- **Status**: Completed.

### I06-P02: Multi-resource Domain Engine
- **Scope**: Implement independent resource tracking (Gold, Military, Faith), configurable thresholds, typed multi-resource construction costs and production fields, atomic deduction logic, resource-aware forecasting, and simultaneous multi-path victory evaluation. Register the `barracks` and `church` data definitions (placeholder assets).
- **Deliverables**: Hardened domain logic, comprehensive unit tests for mixed-resource mechanics.
- **Status**: Planned.

### I06-P03: Production Artwork
- **Scope**: Generate, normalize, and integrate the `barracks` and `church` 128x128 pixel-art assets along with UI icons for Gold, Military, and Faith. Ensure seamless grass boundary compatibility.
- **Deliverables**: Validated visual assets mapped to `src/data/tiles/` configurations and confirmed by `validate_assets.py`.
- **Status**: Planned.

### I06-P04: Resource Presentation and Feedback
- **Scope**: Update the HUD to track three resources per player using the new icons. Update `TileInformation` and all drafting/merchant modals to correctly display required resources. Generalize `ResourcePop` to utilize resource-specific colors and icons for spending and production.
- **Deliverables**: Fully localized, real-time updated tri-pillar interface components and visual feedback logic.
- **Status**: Planned.

### I06-P05: Victory Presentation and Playable Integration
- **Scope**: Connect domain victory states (all 7 combinations) to a personalized `VictoryModal`. Ensure smooth transition sequences from End-of-Turn resolution. Provide a complete playable match executable verifying all 11 definitions.
- **Deliverables**: Custom victory presentation, standalone executable, integration tests.
- **Status**: Planned.

### I06-VAL01: Iteration Validation
- **Scope**: Execute full unified regression testing, verify all 36 acceptance criteria, and perform Product Owner visual and gameplay manual reviews.
- **Deliverables**: Quality assurance sign-off, visual evidence logs.
- **Status**: Planned.

### I06-REL01: Release Closure
- **Scope**: Finalize documentation, update `STATUS.md`, `ROADMAP.md`, `CHANGELOG.md`, create `v0.6.0` release notes, tag, and export the official binary.
- **Deliverables**: v0.6.0 archived release executable.
- **Status**: Planned.
