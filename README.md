# Triumvirat

**Triumvirat** is an original competitive turn-based medieval tile-placement strategy game. Players expand their territory on a shared square grid, construct buildings, manage resources, and compete along three distinct victory paths: economic, military, and religious.

## Current Status & Build Availability

- **Project Phase**: Initialization (`I00 — Project Foundation`).
- **Playable Build**: **None currently available**. The project is in active initial setup; gameplay mechanics and playable executables will be introduced in subsequent iterations starting with `I01`.

## Technology Baseline

- **Game Engine**: Godot 4.x
- **Language**: Typed GDScript
- **Target Platform**: Windows Desktop (initial release target)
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
  - [docs/decisions.md](docs/decisions.md) — Register of approved architectural and design decisions.
  - [docs/technical/ai-tooling.md](docs/technical/ai-tooling.md) — Progressive context loading & AI tooling integration.
  - [docs/technical/development-environment.md](docs/technical/development-environment.md) — Setup guide, diagnostic tooling & external skills.
- **Art Direction & Pipeline**:
  - [docs/art/art-direction.md](docs/art/art-direction.md) — Visual principles, pixel art standards, and animation strategy.
  - [docs/art/asset-pipeline.md](docs/art/asset-pipeline.md) — Asset generation, validation pipeline, and iteration budget.
- **Current Iteration**:
  - [docs/iterations/I00/scope.md](docs/iterations/I00/scope.md) — Foundation iteration objectives.
  - [docs/iterations/I00/backlog.md](docs/iterations/I00/backlog.md) — Active foundation backlog.
  - [docs/iterations/I00/acceptance.md](docs/iterations/I00/acceptance.md) — Acceptance criteria for I00.

## Repository Organization

```text
├── .agents/skills/          # Project and agent skills
├── docs/
│   ├── art/                 # Art direction and asset processing pipelines
│   ├── iterations/          # Iteration scopes, backlogs, acceptance, and prompts
│   └── technical/           # AI tooling, environment setup, and diagnostics
├── tools/
│   └── environment/         # Environment diagnostic doctor script (doctor.ps1)
├── AGENTS.md                # AI agent instructions
├── CHANGELOG.md             # Version history
├── GEMINI.md                # Gemini CLI integration config
├── README.md                # Repository entry point
├── ROADMAP.md               # Development roadmap
├── STATUS.md                # Current operational status
└── WORKFLOW.md              # Canonical collaboration workflow
```
