# Art Direction

This document establishes the artistic identity, visual principles, and rendering baseline for **Triumvirat**.

---

## 1. General Visual Identity

**Triumvirat** employs an original, cohesive medieval pixel-art style. The intended visual experience is:
- **Warm & Natural**: Earthy tones, organic terrains, and welcoming medieval landscapes.
- **Readable & Stylized**: Distinct silhouettes and structures designed specifically for tabletop-like tactical clarity.
- **Progressive Realm Building**: As players place tiles, the shared board organically evolves into an attractive, interconnected medieval landscape.

---

## 2. Core Visual Principles

- **Pure 2D Rendering**: Engine pipeline is native 2D without 3D camera distortions.
- **Top-Down Perspective**: Fixed orthographic top-down viewpoint ensuring zero perspective parallax.
- **Square Tile Composition**: Strict square geometry for all grid tiles.
- **Detailed yet Readable Pixel Art**: High density of thematic detail while maintaining immediate identification of structures.
- **Recognizable Medieval Buildings**: Architecturally distinct silhouettes for houses, churches, barracks, castles, and markets.
- **Harmonized Colors & Consistent Lighting**: Unified light direction (e.g., top-left illumination) and harmonious color temperatures across all assets.
- **Consistent Proportions & Scale**: Buildings, pathways, rivers, and trees observe consistent relative proportions across all tiles.
- **Clear Terrain Identification**: Grassland, forest, water, and road elements must be unambiguous at a glance.
- **Readable Ownership Indicators**: Territory ownership (borders, banners, or tints) must remain sharp and easily distinguishable between players.
- **Visually Compatible Tile Connections**: Adjoining roads, rivers, and landscape borders must align cleanly across neighboring tiles.
- **Silhouette Clarity at Gameplay Zoom**: Core elements must remain readable both when zoomed in for detail and zoomed out for strategic planning.
- **Controlled Visual Noise**: Avoid high-frequency micro-textures or excessive contrast that hinders tactical evaluation.

---

## 3. Technical Baseline

Initial production targets (subject to validation on representative board mockups):
- **Logical Design Resolution (D021)**: `1920 x 1080` pixels (16:9 aspect ratio). Authoritative reference coordinate system for all board cameras, gameplay compositions, menus, and HUD layouts.
- **Native Tile Resolution**: `128 x 128` pixels per tile (independent of logical display resolution).
- **Asset Format**: 32-bit PNG with clean alpha channels.
- **Texture Filtering**: Nearest-Neighbor (`Filter: Nearest`) to preserve sharp, crisp pixel edges.
- **Scaling & Aspect Ratio**: `canvas_items` stretch mode with `keep` aspect-ratio retention, allowing clean scaling on higher/lower displays.
- **Standardized Connection Anchors**: Defined entry/exit coordinates along the four tile edges for roads, rivers, and paths.
- **Controlled Edge Dimensions**: Standardized border margins and connection widths to ensure seamless tile-to-tile alignment.
- **Consistent Visual Scale**: Unified pixel density across all tile illustrations.
- **Shared Palette References**: Harmonized color families used across all generation prompts.

> *Note: Exact palette hex tables and precise pixel connection widths will be determined and locked during representative board validation.*

---

## 4. Animation Strategy

Animations must remain lightweight, expressive, responsive, and tactile without obstructing quick gameplay decisions:
- **Preferred Techniques**:
  - Godot `Tween` sequences for scaling, bouncing, and movement.
  - `CanvasItem` shaders for outline glows, placement flashes, and ownership highlights.
  - Lightweight 2D GPU particle emitters for subtle atmospheric or victory effects.
  - Limited frame-by-frame sprite animations reserved for special building activations.
- **Key Gameplay Feedback Events**:
  - Tile selection & hover state.
  - Placement preview & ghost rendering.
  - Valid vs. invalid placement feedback (e.g., subtle green pulse vs. red rejection shake).
  - Tile placement confirmation (tactile drop/settle tween).
  - Resource yield feedback (floating indicators or subtle glow).
  - Territory expansion border transitions.
  - Building activation & district synergies.
  - Victory milestone announcements.

---

## 5. Artistic Priorities

When trade-offs or artistic decisions arise, adhere strictly to the following priority hierarchy:
1. **Gameplay Readability**: Tactical state, valid placements, and ownership must always be obvious.
2. **Tile-to-Tile Visual Consistency**: Adjacent tiles must visually belong to the same world and connect cleanly.
3. **Recognizable Buildings**: Player must instantly identify building types and their strategic domain.
4. **Cohesive Medieval Identity**: Believable, evocative medieval atmosphere.
5. **Decorative Detail**: Environmental flavor, props, and ambient flourishes.
6. **Secondary Animation and Polish**: Decorative particle effects and cosmetic flourishes.
