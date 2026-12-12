# AI Tooling, Context Efficiency and Progressive Loading

This document establishes the operational principles, context loading hierarchy, and tool integration policies for AI development agents (Codex and Gemini CLI) working on **Triumvirat**.

---

## 1. Progressive Context Loading Strategy

To ensure high engineering rigor while maintaining token efficiency, development sessions must follow a progressive 7-tier context loading model (**L0** to **L6**). Agents should never load unnecessary documents upfront.

| Level | Tier Name | Content / Scope | When to Load |
| :--- | :--- | :--- | :--- |
| **L0** | Permanent Instructions | [AGENTS.md](../../AGENTS.md) and engine conventions | Loaded automatically at session start |
| **L1** | Current Task | [STATUS.md](../../STATUS.md) and the assigned prompt (`IXX-PYY.md`) | Loaded at start of any task |
| **L2** | Relevant Requirements | Only specifications and approved decisions directly affecting task | Loaded as needed from `docs/decisions.md` or specs |
| **L3** | Discovery | Targeted searches, Git diffs, symbols, and dependency graphs | Before modifying code, to map impact |
| **L4** | Implementation | Exact source files, scenes, and associated test files | During active implementation |
| **L5** | External References | Focused version-specific documentation queries (Context7 / Engine docs) | When encountering unfamiliar APIs or deprecations |
| **L6** | Expanded Investigation | Broader exploration across modules | Justified by unexpected errors, regressions, or high complexity |

> **Correctness Rule**: Agents have full autonomy to expand context from L0 through L6 whenever necessary to preserve correctness and avoid speculative changes. Artificial token limits must never prevent proper technical investigation or thorough validation.

---

## 2. Codebase Memory MCP Integration

The upstream project [Codebase Memory MCP](https://github.com/DeusData/codebase-memory-mcp) provides persistent knowledge graph indexing and code intelligence (symbol discovery, call tracing, blast radius detection).

### Operational Policy
1. **Optimization, Not a Hard Dependency**: The repository must remain completely buildable, testable, and maintainable without Codebase Memory MCP.
2. **Direct Access for Small Tasks**: For targeted edits in known files, prefer direct file reads over multi-hop graph queries.
3. **Symbol Discovery First**: When exploring unfamiliar subsystems, retrieve targeted symbol signatures (`search_graph`, `get_code_snippet`) before loading entire multi-hundred-line files.
4. **Authoritative Source Verification**: Treat graph responses as structural indices; always verify critical semantics against authoritative source code files.
5. **Dynamic Godot References**: Be aware that Godot connects nodes via string paths (`$Node`, `get_node()`), signal strings, and `.tscn` resource links. Cross-reference scene hierarchies when inspecting GDScript logic.
6. **Graceful Fallback**: If the graph is unavailable or stale, fall back immediately to Git diffs, standard grep searches, and file listings.
7. **GDScript Support**: Codebase Memory MCP v0.10.8+ includes native Tree-sitter GDScript parsing support. Meaningful GDScript indexing begins when actual game logic scripts are introduced in iteration `I01`.

---

## 3. Context7 Technical Documentation Lookup

The upstream tool [Context7](https://github.com/upstash/context7) allows retrieval of up-to-date, version-specific external documentation.

### Permitted Use Cases
- Inspecting unfamiliar Godot 4.x APIs or syntax changes relative to older versions.
- Resolving Python Pillow image-manipulation method parameters.
- Investigating engine deprecations, breaking changes, or obscure engine error messages.
- Verifying external library integration protocols.

### Prohibited Use Cases
- Querying internal game rules, design decisions, or project-specific architecture.
- Routine repository navigation or trivial programming queries.
- Re-querying previously verified and stable API behavior.

### Security and Privacy Rules
- **Never Transmit Private Content**: Do not send internal code snippets, credentials, machine paths, or proprietary design text to external documentation endpoints.
- **Generic Queries Only**: Use minimal public class names and API identifiers (e.g., `Godot 4 TileMapLayer set_cell`, `PIL Image.alpha_composite`).
- **Official Documentation Priority**: Prefer local or official engine docs if Context7 results appear ambiguous or outdated.

---

## 4. Caveman Evaluation and Concise Communication

The upstream project [Caveman](https://github.com/JuliusBrussee/caveman) explores token-saving compression for AI developer dialogues.

### Architectural Evaluation
Caveman comprises two distinct components:
1. **Prompt / Skill Compression**: Guidance that encourages direct, high-signal, non-conversational communication.
2. **Local HTTP/MITM Proxy**: A system-level intercepting proxy that rewrites LLM network traffic.

### Adoption Decisions
- **No System Proxy**: We do **not** install, activate, or support system proxies, network monkey-patching, or altered routing.
- **No Default Compression**: Aggressive textual truncation (e.g. pidgin English or removing syntax) is strictly rejected because it damages technical precision.
- **Concise Reporting Principles Adopted**: High-signal, direct reporting rules are adopted directly into [AGENTS.md](../../AGENTS.md).
- **Mandatory Precision**: Full technical accuracy must be preserved in:
  - Source code and identifiers.
  - Architecture decisions and specifications.
  - Error diagnostics and stack traces.
  - Test evidence and regression analysis.
  - Acceptance criteria and completion reports.

---

## 5. Token Efficiency Rules

Agents must observe the following permanent practices:
- **Targeted Reads**: Read specific line ranges (`start_line`, `end_line`) or targeted files rather than bulk dumps.
- **Incremental Review via Git Diffs**: Use `git diff` to inspect changes rather than re-reading entire modified files.
- **Surgical Definitions**: Look up specific classes or functions before loading entire modules.
- **No Speculative Repository Dumps**: Avoid scanning whole subtrees unless diagnosing architectural regressions.
- **Compact Reports**: Present concise tables and key bullet points in completion reports; do not duplicate entire prompt instructions or specifications.
- **Failures Preserve Detail**: When an error or test failure occurs, retain full error diagnostics, stack traces, and exit codes to enable rapid diagnosis.
- **Reusable Validation Scripts**: Write deterministic validation scripts (`doctor.ps1`, headless test runners) rather than repeatedly generating ad-hoc validation commands.
- **No Quality Sacrifices**: Never reduce test coverage, omit tests, or skip validation steps under the guise of token conservation.

---

## 6. Lightweight Efficiency Measurement

When tracking token and execution metrics across tasks, use the following lightweight dimensions:
- **Input / Output / Cached Tokens**: Context consumption per task.
- **Tool Call Count**: Number of actions required to achieve completion.
- **Files Inspected & Modified**: Scope of codebase footprint.
- **Execution Time & Iterations**: Number of corrective cycles (`-FZZ`) needed to achieve passing acceptance criteria.
- **Regression Count**: Zero-regression target on previously validated gameplay.

> *Note: Metrics are collected from standard agent logs when available. No invasive telemetry platforms or burdensome manual tracking overhead will be introduced.*
