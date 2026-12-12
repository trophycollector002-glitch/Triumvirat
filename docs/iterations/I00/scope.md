# Iteration I00 — Scope: Project Foundation

## Objective

Establish the minimum viable development environment, governance rules, collaboration protocols, validation tooling, and delivery foundations for iterative AI-assisted Godot development.

---

## Strategic Context

Iteration `I00` is the sole **technical initialization exception** to the [Gameplay First](../../../WORKFLOW.md#41-gameplay-first) rule requiring every iteration to yield a playable match. Subsequent iterations (beginning with `I01`) will deliver end-to-end playable gameplay slices.

---

## Key Deliverables

1. **Governance & AI Workflow**:
   - Establish permanent collaboration framework across Project Owner (Franck), ChatGPT, Codex, and Gemini CLI.
   - Define canonical operational instructions in [AGENTS.md](../../../AGENTS.md) and [WORKFLOW.md](../../../WORKFLOW.md).
   - Configure Git branching (`master` / `develop`) and project-specific skills ignore rules.

2. **Tooling & Dependency Inventory**:
   - Inventory required tools (Godot 4.x, Python, Pillow, etc.) and skills.
   - Configure versioned project skills (`triumvirat-*`) and external skill boundaries.

3. **Godot Project Initialization**:
   - Initialize minimal Godot 4.x project configuration, project settings, and rendering baseline.
   - Set up clean folder structure separating gameplay logic, presentation, and data definitions.

4. **Automated Testing & Validation Harness**:
   - Establish headless testing infrastructure for GDScript logic.
   - Implement basic verification scripts for code standards and asset checks.

5. **Windows Export & Delivery Foundations**:
   - Configure Windows desktop export preset and automated export validation.
   - Validate continuous delivery pipeline readiness.

6. **Foundation Validation (VAL01)**:
   - Comprehensive verification of the entire development loop before gameplay development commences in `I01`.

---

## Exclusions for Iteration I00

- No gameplay rules or board mechanics implementation.
- No player interaction or turn management.
- No final art assets generation or sound integration.
- No multiplayer or networking code.
