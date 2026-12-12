# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Environment Diagnostics Tooling (I00-P02)**: Created `tools/environment/doctor.ps1` for automated, portable environment inspection with default, detailed, and JSON output modes.
- **AI Tooling & Progressive Context Loading (I00-P02)**: Created `docs/technical/ai-tooling.md` establishing the 7-tier context loading model (L0–L6), Codebase Memory MCP usage policies, Context7 lookups, and Caveman evaluation.
- **Development Environment Guide (I00-P02)**: Created `docs/technical/development-environment.md` detailing required and optional tools, fresh Windows reproduction steps, and an inventory of selected external skills.
- **Context & Token Efficiency Rules (I00-P02)**: Updated `AGENTS.md` with explicit operational practices to prevent context bloat while preserving diagnostic rigor.
- **Project Governance & Workflow (I00-P01)**: Established canonical project workflow, role distributions, iteration lifecycle, and definition of done in `WORKFLOW.md`.
- **AI Agent Guidance (I00-P01)**: Created operational instructions and constraints for Codex and Gemini CLI in `AGENTS.md` and integrated Gemini CLI config in `GEMINI.md`.
- **Foundational Documentation (I00-P01)**:
  - `README.md`: Repository entry point and architecture overview.
  - `ROADMAP.md`: Multi-iteration development roadmap from prototype to stabilization.
  - `STATUS.md`: Operational project state tracking.
  - `docs/vision.md`: Product vision, confirmed mechanics, and unresolved design topics.
  - `docs/decisions.md`: Canonical register of approved architectural and design decisions (`D001`–`D020`).
  - `docs/art/art-direction.md`: Visual guidelines for medieval pixel art, resolution targets, and animation strategy.
  - `docs/art/asset-pipeline.md`: AI asset generation pipeline, technical validation rules, and iteration budget.
  - `docs/iterations/I00/`: Scope, backlog, acceptance criteria, and prompt records for iteration `I00`.
- **Git Configuration (I00-P01)**:
  - Configured `.gitignore` to track project-specific skills (`.agents/skills/triumvirat-*/`) while ignoring external skills and engine temporary files.
  - Initialized integration branch `develop`.

### Changed
- **Governance Alignment (I00-P02)**: Updated `docs/vision.md` to remove unapproved commitment postponing multiplayer until after version 1.0, preserving its status as an unresolved design and scheduling topic.
