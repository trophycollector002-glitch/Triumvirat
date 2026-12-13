# Project Workflow and Collaboration Agreement

This document establishes the canonical development and collaboration framework for **Triumvirat**, shared by the project owner (Franck), ChatGPT, Codex, and Gemini CLI. It enables any contributor or AI assistant to understand and follow project management practices autonomously.

---

## 1. Roles and Responsibilities

### Project Owner — Franck
- Owns the product vision and overall direction.
- Makes final gameplay, design, and artistic decisions.
- Arbitrates unresolved design questions.
- Performs hands-on playtesting and validates the player experience.
- Approves artistic direction and playable releases.

### ChatGPT Project
- Maintains global game design consistency.
- Facilitates design discussions and clarifies options.
- Prepares functional specifications, technical specifications, and proposed roadmaps.
- Prepares focused implementation prompts for development agents.
- Reviews repository changes, identifies inconsistencies, regressions, and prepares corrective prompts.
- Evaluates playtest feedback in coordination with the owner.

### Codex and Gemini CLI
- Implement assigned development prompts autonomously.
- Inspect existing codebase, architecture, and relevant specifications before altering code.
- Follow established repository engineering standards and maintain implementation status in [STATUS.md](STATUS.md).
- Execute applicable validation, automated checks, and document real results and limitations.
- Produce clean, reviewable, reproducible changes.
- **Interchangeability**: Both agents are strictly interchangeable. Any task started with one agent must be seamlessly resumable by the other using repository documentation and current implementation.

### GitHub
GitHub serves as the single persistent, authoritative source of truth for:
- Approved architectural and game design decisions ([docs/decisions.md](docs/decisions.md)).
- Functional and technical specifications.
- Implementation prompts.
- Source code, assets, and project-specific skills.
- Development status, validation records, and release history.

---

## 2. Iterative Development

- **Playable Increments**: Every gameplay iteration **must** produce a playable version. Iteration `I00` is the sole technical initialization exception.
- **Intermediate Steps**: An individual development prompt represents a coherent intermediate technical step within an iteration.
- **Preservation of Gameplay**: Each subsequent iteration must preserve previously validated gameplay unless an explicit, approved decision modifies it.
- **Iteration Attributes**: Every gameplay iteration must define:
  1. A clear player-facing objective.
  2. A strictly limited functional scope.
  3. Explicit exclusions.
  4. Measurable acceptance criteria.
  5. A playable end result.
  6. An owner playtest.
  7. An identified release version.
- **Provisional Scopes**: Future iteration scopes in [ROADMAP.md](ROADMAP.md) remain provisional until formally scheduled and approved.
- **Just-in-Time Specifications**: Avoid exhaustive upfront specifications. Specify mechanics only when they become relevant to the immediate next playable iteration.

---

## 3. Standard Iteration Lifecycle

1. **Define the playable objective**: Agree on the core player experience goal.
2. **Resolve necessary design decisions**: Address design questions one numbered question at a time.
3. **Record approved decisions**: Register outcomes in [docs/decisions.md](docs/decisions.md).
4. **Write focused specifications**: Detail functional and technical expectations.
5. **Define measurable acceptance criteria**: Formulate concrete validation checks.
6. **Prepare implementation prompts**: Structure prompts following standard naming conventions.
7. **Implement and validate**: Agent executes prompt, runs tests, and validates behavior.
8. **Commit and push for repository review**: Stage changes on `develop` for review.
9. **Review the implementation**: ChatGPT and owner inspect diffs and test logs.
10. **Correct identified issues**: Execute corrective prompts (`-FZZ`) if flaws are detected.
11. **Deliver Windows playtest executable**: Execute automated build pipeline to deliver updated standalone executable at `build/windows/Triumvirat.exe` (per D022).
12. **Perform owner playtesting**: Owner validates player experience directly using the standalone executable.
13. **Approve the iteration**: Formal owner sign-off.
14. **Prepare the release**: Official release packaging, tagging, and distribution preparation upon explicit owner approval.
15. **Adjust the roadmap**: Incorporate playtest feedback into upcoming iterations.

---

## 4. Foundational Principles

### 4.1 Gameplay First
- **Playable Gameplay Increments**: Prioritize playable functionality, observable improvements, and playable gameplay slices above all else. Every gameplay iteration produces a complete, playable release.
- **Strategic Depth Before Visual Polish**: Establish meaningful strategic depth, core mechanics, and robust interactions before embarking on major visual or ergonomic refinement cycles.
- **Coherent Prototype Assets**: Maintain coherent, sufficiently polished prototype assets throughout development (e.g. validated medieval pixel art tiles) without excessive artistic rework.
- **Immediate Usability Corrections**: Correct usability and ergonomic issues immediately when they hinder or prevent effective gameplay testing (e.g. fullscreen viewport obstruction, edge scrolling access, quit actions).
- **Defer Nonessential Polish**: Defer nonessential aesthetic, micro-animation, and ergonomic refinements to keep momentum on core gameplay mechanics.
- **Avoid Premature Interface Polish**: Avoid repeatedly redesigning and polishing interfaces that are likely to evolve significantly with upcoming gameplay systems.
- **Dedicated High-End Polish Phase**: Plan a dedicated high-end polish phase once core gameplay systems, content variety, and major interaction paradigms are sufficiently mature and stabilized.
- **Long-Term AAA Ambition**: Preserve the long-term ambition of AAA-level visual and experiential polish while sequencing development pragmatically.
- **Uncompromised Engineering Quality**: Gameplay First does not justify reducing engineering quality, automated test coverage, deterministic logic, or gameplay readability.
- **Decoupled Architecture**: Decouple gameplay logic from visual rendering so assets and UI can evolve without impacting underlying domain rules.
- **Pragmatic Simplicity**: Avoid excessive technical preparation, premature optimization, and speculative architecture. Keep early implementations simple, modular, and extensible.
- **Backlog Traceability**: Record nonessential enhancements, secondary ideas, and aesthetic polish in the backlog rather than blocking current gameplay progress.

### 4.2 Artistic Consistency
- Maintain a recognizable, coherent, and polished medieval pixel-art style from early prototypes.
- Predefined AI-generated illustrations serve as the primary source of tile graphics.
- Reuse approved graphical references to guarantee visual cohesion across assets.
- Validate assets in representative board compositions before final integration.
- Automate deterministic technical checks and corrections where practical (Python/Pillow).
- Limit excessive artistic iteration cycles; record aesthetic polish in the backlog.
- Preserve readability and gameplay clarity under all camera zoom levels.
- Temporary technical placeholders are acceptable during implementation; playable releases must use coherent illustrated assets for primary elements.

---

## 5. Development Conventions

### 5.1 Prompt Naming Conventions
Prompts follow structured identifiers:
- `IXX-PYY`: Implementation task (e.g., `I01-P01`).
- `IXX-PYY-FZZ`: Corrective implementation fix (e.g., `I01-P01-F01`).
- `IXX-ARTYY`: Art production and asset processing task (e.g., `I01-ART01`).
- `IXX-VALYY`: Verification, test suite, and validation task (e.g., `I00-VAL01`).
- `IXX-RELYY`: Release packaging and build preparation (e.g., `I01-REL01`).

Each prompt must specify: Objective, Required Context, Scope, Exclusions, Expected Behavior, Constraints, Acceptance Criteria, Validation Requirements, and Expected Deliverables.

### 5.2 Git Conventions & Versioning
- **Branch Strategy**:
  - `master`: Stable, approved playable milestone releases only. Merges from `develop` require explicit Product Owner authorization.
  - `develop`: Primary integration branch for ongoing iteration implementation and routine task integration.
  - `feature/*`: Optional temporary branches for experimental or isolated investigations.
- **Commit Messages**: Meaningful, task-referenced messages (e.g. `[I01-P02] Implement adjacent tile placement`, `[I01-REL01] Finalize first playable prototype and establish release versioning`).
- **Semantic Versioning**: Formatted as `vMAJOR.MINOR.PATCH`:
  - **Minor increments (`v0.X.0`)**: Significant gameplay iterations during prototype and alpha development (e.g. `v0.1.0` for I01, `v0.2.0` for I02).
  - **Patch increments (`v0.X.Y`)**: Corrective releases, post-milestone hotfixes, or stabilization patches.
  - **Annotated Git Tags**: Approved milestone versions receive signed or annotated Git tags (`git tag -a vX.Y.Z -m "..."`). Published version tags are permanent and immutable.
  - **Milestone-Level Granularity**: Version tags mark approved iteration releases only; individual intermediate implementation tasks (`IXX-PYY`) do not receive Git tags.
- **Safety**: Never rewrite history, force push, or publish releases without explicit Product Owner approval.

### 5.3 Repeatable Release Process
At the conclusion of each gameplay iteration:
1. **Validation & Documentation**: Finalize acceptance criteria, backlog, changelog, status, and roadmap.
2. **Product Owner Authorization**: Obtain explicit Product Owner approval before modifying protected or remote repository state (committing closure, merging to master, pushing tags, updating metadata).
3. **Closure Commit & CI**: Commit and push closure documentation to `develop`. Verify remote CI workflow success.
4. **Branch Synchronization**: Inspect the relationship between `develop` and `master`. Perform a clean fast-forward merge of `develop` into `master` (or report if branches diverged).
5. **Clean Standalone Build**: Rebuild the canonical Windows executable (`tools/build/build_windows.ps1`) from the clean release revision to generate an executable and manifest recording `working_tree_dirty = false` matching the release commit.
6. **Annotated Tagging**: Create the annotated version tag (e.g. `git tag -a v0.1.0 -m "Triumvirat v0.1.0 — First Playable Prototype"`) targeting the validated release commit.
7. **Remote Push**: Push the updated branches (`master`, `develop`) and version tags to GitHub.
8. **GitHub Release Notes**: Prepare draft release notes (pre-release status during prototype phases) without unauthorized automatic publishing.

### 5.4 Language Conventions
- **Discussions with Owner**: French.
- **Technical Documentation & Specifications**: English.
- **Implementation Prompts**: English.
- **Source Code, Comments, and Identifiers**: English.
- **In-Game / Player-Facing Text**: French initially; maintain clean string separation for future localization.

---

## 6. Definition of Done

### Lifecycle States
Tasks and iterations progress through distinct, non-equivalent states:
1. `Planned`
2. `In progress`
3. `Implemented`
4. `Automatically validated`
5. `Pending repository review`
6. `Reviewed`
7. `Pending owner playtest`
8. `Approved`
9. `Released`

### Gameplay Iteration Completion Criteria
A standard gameplay iteration is considered Done when:
- Approved functionality is fully implemented.
- All defined acceptance criteria are met.
- Applicable automated tests and regression checks pass.
- Existing gameplay remains functional without regressions.
- A complete match can be played from start to finish.
- Relevant documentation ([STATUS.md](STATUS.md), [CHANGELOG.md](CHANGELOG.md)) is updated.
- A functional standalone Windows playtest executable is generated at `build/windows/Triumvirat.exe` before owner playtesting (per D022).
- Repository review is completed.
- Owner playtesting is completed and owner approval is formally recorded.

### Iteration I00 Technical Exception
Iteration `I00` (Project Foundation) is the sole technical exception: it establishes development tooling, governance, Godot project setup, testing foundations, and CI/build pipelines. It does not require a complete playable gameplay match, but still requires delivering a standalone Windows playtest executable at `build/windows/Triumvirat.exe` (per D022).
