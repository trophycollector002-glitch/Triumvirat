# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Project Governance & Workflow**: Established canonical project workflow, role distributions, iteration lifecycle, and definition of done in `WORKFLOW.md`.
- **AI Agent Guidance**: Created operational instructions and constraints for Codex and Gemini CLI in `AGENTS.md` and integrated Gemini CLI config in `GEMINI.md`.
- **Foundational Documentation**:
  - `README.md`: Repository entry point and architecture overview.
  - `ROADMAP.md`: Multi-iteration development roadmap from prototype to stabilization.
  - `STATUS.md`: Operational project state tracking.
  - `docs/vision.md`: Product vision, confirmed mechanics, and unresolved design topics.
  - `docs/decisions.md`: Canonical register of approved architectural and design decisions (`D001`–`D020`).
  - `docs/art/art-direction.md`: Visual guidelines for medieval pixel art, resolution targets, and animation strategy.
  - `docs/art/asset-pipeline.md`: AI asset generation pipeline, technical validation rules, and iteration budget.
  - `docs/iterations/I00/`: Scope, backlog, acceptance criteria, and prompt record for iteration `I00`.
- **Git Configuration**:
  - Configured `.gitignore` to track project-specific skills (`.agents/skills/triumvirat-*/`) while ignoring external skills and engine temporary files.
  - Initialized integration branch `develop`.
