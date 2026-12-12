# AI Development Agent Instructions

Canonical operational instructions shared by Codex and Gemini CLI. Detailed procedures are defined in [WORKFLOW.md](WORKFLOW.md).

## 1. Source of Truth

- Explicit current instructions from the project owner (Franck) take precedence over repository documentation.
- Approved decisions in [docs/decisions.md](docs/decisions.md) and active iteration specifications govern game behavior.
- The active implementation prompt defines the assigned scope; prompts must not silently override approved decisions.
- Technical conventions govern implementation choices.
- [ROADMAP.md](ROADMAP.md) describes planned objectives (roadmap entries do not prove implementation).
- [STATUS.md](STATUS.md) describes current progress.
- Existing code describes actual implementation.
- Report genuine contradictions affecting assigned work immediately before acting.

## 2. Mandatory Development Behavior

- Read [STATUS.md](STATUS.md) and the assigned implementation prompt before starting work.
- Load only task-relevant specifications and documents.
- Respect the active iteration scope; never silently introduce unassigned gameplay mechanics.
- Inspect existing implementations before creating new ones; preserve existing user changes.
- Keep changes focused, surgical, and easily reviewable; avoid unrelated refactoring and unnecessary dependencies.
- Prefer typed GDScript and adhere to maintainable Godot 4 conventions.
- Keep gameplay rules decoupled and independent from rendering.
- Favor deterministic, testable game logic and use data-driven content definitions where justified.
- Preserve validated behavior and report unresolved gameplay questions.
- Strictly adhere to Gameplay First (playable progress over premature architecture) and Artistic Consistency.

## 3. Validation Behavior

- Run applicable focused tests during implementation and regression checks before completion.
- Validate visual changes whenever possible; report exact commands executed and actual results.
- Never claim unexecuted tests passed, never invent test evidence, and never claim owner or artistic approval.
- Clearly identify remaining manual checks required by the owner.

## 4. Documentation Behavior

- Update [STATUS.md](STATUS.md) after implementation and the active iteration backlog when applicable.
- Maintain affected canonical documentation without duplicating specifications.
- Keep historical decisions traceable; clearly distinguish approved, proposed, and implemented behavior.

## 5. Context and Token Efficiency

- Start with targeted searches and relevant Git diffs; avoid repository-wide exploration without justification.
- Load only task-relevant documentation; avoid repeatedly loading unchanged historical documents or unrelated prompts.
- Avoid duplicating specifications in completion reports; keep reports and [STATUS.md](STATUS.md) compact.
- Reuse existing scripts and validation tooling.
- Do not weaken validation or omit necessary technical analysis to reduce token usage.

## 6. Skills

- Project-specific skills use the `triumvirat-` prefix and are versioned in Git (`.agents/skills/triumvirat-*/`).
- External skills are installed separately and ignored by Git.
- Load skills strictly according to the assigned task; permanent project rules remain in this file.
- External skills must respect project architecture and approved decisions; reusable specialized procedures may become skills.

## 7. Completion Report

Provide a concise completion report in French containing:
1. Task identifier (e.g., `[I00-P01]`).
2. Implemented behavior.
3. Modified files.
4. Validation actually performed.
5. Known limitations.
6. Required owner checks.
7. Suggested next task.
