# Triumvirat

**Triumvirat** is an original competitive turn-based medieval tile-placement strategy game. Players expand their territory on a shared square grid, construct buildings, manage resources, and compete along three distinct victory paths: economic, military, and religious.

## Current Status & Build Availability

- **Project Phase**: Prototype Development (`I01 — First Playable Prototype`).
- **Playable Build**: **Available**. Standalone Windows playtest executable delivered at `build/windows/Triumvirat.exe` (104.22 MB, Full HD 1920x1080, D022). Generated via `tools/build/build_windows.ps1`.

## Technology Baseline

- **Game Engine**: Godot 4.7.2-stable (GL Compatibility renderer)
- **Reference Resolution**: 1920 × 1080 (16:9 Full HD, D021)
- **Language**: Typed GDScript
- **Target Platform**: Windows Desktop (standalone x86_64 executable)
- **Version Control & Repository**: Git / GitHub

## Development & Collaboration Workflow

The project is developed collaboratively following an agile, gameplay-focused lifecycle:
- **Project Owner (Franck)**: Product vision, game design arbitration, playtesting, and release approvals.
- **ChatGPT Project**: System architecture, game design specifications, and implementation prompts.
- **Codex & Gemini CLI**: Interchangeable AI development agents implementing surgical prompts and executing verification.
- **Foundational Pillars**:
  - **Gameplay First**: Prioritize playable increments, observable progress, and simple, extensible design over speculative architecture.
  - **Artistic Consistency**: Cohesive medieval pixel-art aesthetic utilizing predefined AI-generated illustrations and automated asset validation.

## Essential Documentation

- **Collaboration & Process**:
  - [WORKFLOW.md](WORKFLOW.md) — Canonical development workflow, roles, Git rules, and definition of done.
  - [AGENTS.md](AGENTS.md) — Operational instructions and constraints for AI development agents.
  - [ROADMAP.md](ROADMAP.md) — Multi-iteration delivery plan from prototype to release.
  - [STATUS.md](STATUS.md) — Current sprint status, active tasks, and blockers.
  - [CHANGELOG.md](CHANGELOG.md) — Project modification history.
- **Vision, Architecture & Tooling**:
  - [docs/vision.md](docs/vision.md) — Confirmed game vision, core principles, and unresolved design topics.
  - [docs/decisions.md](docs/decisions.md) — Register of approved architectural and design decisions (D001–D032).
  - [docs/technical/validation.md](docs/technical/validation.md) — Unified validation suite (`validate.ps1`) and testing guide.
  - [docs/technical/build-and-export.md](docs/technical/build-and-export.md) — Windows build pipeline (`build_windows.ps1`) & export guide.
  - [docs/technical/ai-tooling.md](docs/technical/ai-tooling.md) — Progressive context loading & AI tooling integration.
  - [docs/technical/development-environment.md](docs/technical/development-environment.md) — Setup guide, diagnostic tooling & external skills.
- **Art Direction & Pipeline**:
  - [docs/art/art-direction.md](docs/art/art-direction.md) — Visual principles, pixel art standards, and animation strategy.
  - [docs/art/asset-pipeline.md](docs/art/asset-pipeline.md) — Asset generation, validation pipeline, and iteration budget.
- **Current Iteration**:
  - [docs/iterations/I01/scope.md](docs/iterations/I01/scope.md) — First playable prototype scope and objectives.
  - [docs/iterations/I01/functional-specification.md](docs/iterations/I01/functional-specification.md) — Gameplay rules, lifecycle, and interaction model.
  - [docs/iterations/I01/technical-specification.md](docs/iterations/I01/technical-specification.md) — Component architecture and decoupling design.
  - [docs/iterations/I01/backlog.md](docs/iterations/I01/backlog.md) — Active I01 backlog.
  - [docs/iterations/I01/acceptance.md](docs/iterations/I01/acceptance.md) — Acceptance criteria for I01.

## Repository Organization

```text
├── export_presets.cfg       # Version-controlled Godot export configuration
├── project.godot            # Root Godot 4.7 project configuration
├── src/                     # Source code (core logic, scenes, UI, data)
├── assets/                  # Artwork, fonts, UI, audio assets
├── tests/                   # Headless GDScript and asset unit test suites
├── tools/                   # Automation scripts (build, validation, environment, assets)
├── docs/                    # Architecture, technical guides, iteration docs
├── AGENTS.md                # AI agent instructions
├── README.md                # Repository entry point
├── STATUS.md                # Operational status
└── WORKFLOW.md              # Collaboration framework
```
