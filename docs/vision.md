# Product Vision

**Triumvirat** is an original competitive turn-based medieval tile-placement strategy game. Players compete on a shared territory to construct medieval realms, manage resources, and secure dominance through economic, military, or religious paths.

---

## 1. Confirmed Gameplay Principles

- **Shared Territorial Board**: Players share a common board and compete for territory on the same map.
- **Square Grid Geometry**: The game board is organized into square cells.
- **Starting Position & Expansion**: Each player begins from an initial starting position and expands their realm outward.
- **Placement Adjacency**: Any newly placed tile must connect to at least one existing tile owned by the player.
- **Tile Acquisition & Construction**: Players can acquire and place building tiles across their expanding territory.
- **Medieval Structure Archetypes**: Buildings represent classic medieval structures such as houses, farms, churches, barracks, markets, and castles.
- **Tri-Pillar Strategic Domains**: Buildings contribute to three strategic domains: Economic, Military, or Religious power.
- **Three Victory Paths**: Victory is achieved by reaching a predefined dominance threshold in one of the three strategic domains.
- **Edge Compatibility**: Placement validity is governed by tile edges; connections must be compatible with adjacent tiles.
- **Independent 4-Edge Definition**: Each square tile independently defines the characteristics of its four edges (North, East, South, West).

---

## 2. Confirmed Artistic Principles

- **Pure 2D Rendering**: Dedicated 2D engine rendering pipeline for crisp pixel presentation.
- **Top-Down Perspective**: Fixed top-down view ensuring unambiguous tactical readability.
- **Square Tile Format**: Consistent square tile layout optimized for grid alignment.
- **Detailed Medieval Pixel Art**: Cohesive, warm, slightly stylized medieval pixel art aesthetic.
- **Fully Illustrated Tiles**: Complete illustrations on each tile rather than abstract tokens or simplistic icons.
- **Visual Connection Coherence**: Visually compatible and seamless borders between neighboring compatible tiles (roads, rivers, terrain).
- **Predefined AI-Generated Artwork**: High-quality AI image generation serves as the primary asset creation method.
- **Automated Technical Asset Validation**: Programmatic verification (Python/Pillow) to ensure texture dimensions, alpha transparency, and grid alignment.
- **Procedural Visual Feedback**: Expressive, responsive visual feedback via Godot Tweens, CanvasItem shaders, and lightweight 2D particles.

---

## 3. Technology Baseline

- **Game Engine**: Godot 4.x
- **Programming Language**: Typed GDScript
- **Target Platform**: Windows Desktop (initial distribution target)
- **Source Control**: Git with GitHub repository
- **AI Development Assistance**: Dual interchangeable development agents (Codex and Gemini CLI) coordinated with ChatGPT Project and Project Owner (Franck).

---

## 4. Unresolved Design Topics

The following topics are intentionally left unresolved at this stage. In accordance with [Gameplay First](../WORKFLOW.md#41-gameplay-first) and the iterative lifecycle, they will be addressed one by one as they become relevant to specific upcoming iterations:

1. **Board Dimensions and Boundaries**: Grid size limits, fixed vs. dynamic board sizes, and map boundary behaviors.
2. **Player Count**: Exact minimum and maximum player counts (e.g., 2 players vs. 3–4 players).
3. **Available Game Modes**: Local pass-and-play, solo vs. AI, campaign, or skirmish modes.
4. **Starting Positions**: Fixed corners, symmetrical placements, or randomized spawn points.
5. **Starting Resources**: Initial gold, cards, or starting tile allocations.
6. **Actions per Turn**: Single placement per turn vs. action-point action economy.
7. **Tile Acquisition Mechanics**: Draft pool, random draw, fixed market, or direct purchase.
8. **Tile Inventory and Availability**: Public deck vs. private player hands vs. communal supply.
9. **Tile Rotation**: Whether players may rotate tiles before placement (and rotation constraints).
10. **Diagonal Adjacency Rules**: Whether corner-touching tiles provide connectivity or influence.
11. **Edge Categories and Compatibility**: Exact edge classification (roads, walls, rivers, terrain borders).
12. **Resource Generation Timing**: Upfront placement bonus vs. recurring start-of-turn yields.
13. **Victory Thresholds**: Numeric target values and sudden-death vs. end-of-round resolution.
14. **Building Catalog**: The complete roster of structures, their tiers, and functional properties.
15. **Building Synergies**: Exact mechanics for proximity bonuses and district combinations.
16. **Economy and Balancing**: Price scaling, upkeep costs, and inflation mechanisms.
17. **Blocked Turns and Endgame Conditions**: Rules when no valid placement moves are available.
18. **Opponent Artificial Intelligence**: AI heuristic design, difficulty levels, and decision scoring.
19. **Multiplayer Networking**: Online multiplayer architecture, synchronization model, and release scheduling.

> **Policy**: AI agents and contributors must **not** invent answers or impose assumptions on these unresolved questions without explicit owner arbitration and recorded approval in [docs/decisions.md](decisions.md).
