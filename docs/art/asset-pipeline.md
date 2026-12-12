# Graphical Asset Pipeline

This document defines the graphical asset production workflow, automated verification standards, and iteration constraints for **Triumvirat**.

---

## 1. Core Principle

- **Primary Source**: Predefined AI-generated illustrations serve as the primary source of artistic content for game tiles and structures.
- **Processing Role**: Python and Pillow are designated for programmatic technical processing, automated validation, and deterministic corrections.
- **Procedural Artwork**: Runtime or procedurally generated building artwork is **not** the primary production method; procedural logic is reserved for visual feedback (tweens, shaders, particles).

---

## 2. Standard Production Workflow

1. **Define Asset Requirements**: Establish functional requirements, tile type, domain alignment (Economic/Military/Religious), and required edge connections.
2. **Select Approved Reference Assets**: Pick established anchor assets to maintain visual continuity and style matching.
3. **Prepare Image-Generation Prompt**: Craft prompt incorporating style anchors, perspective (top-down), resolution targets, and palette guidelines.
4. **Generate Original Illustration**: Produce candidate illustration via AI image generation.
5. **Normalize Asset**: Crop, downsample/resample to the 128x128 grid if needed, and format as 32-bit PNG.
6. **Execute Automated Technical Validation**: Run Python/Pillow verification scripts.
7. **Apply Deterministic Corrections**: Fix clean alpha borders, remove stray semi-transparent pixels, or align connection anchor points.
8. **AI-Assisted Visual Inspection**: Verify absence of hallucinations, blurriness, or perspective distortion.
9. **Evaluate in Representative Board Composition**: Test candidate tile adjacent to other tiles on a multi-tile test grid.
10. **Integrate Approved Asset into Godot**: Place asset in project directories, configure import settings (`Nearest` filter), and hook into game definitions.

---

## 3. Automated Technical Validation

Future automated Python/Pillow validation tooling will verify the following checklist:
- **File Format**: Standard PNG format.
- **Native Dimensions**: Exact `128 x 128` pixel dimensions (or approved multiples).
- **Pixel-Grid Consistency**: Sharp pixels aligned with grid units without anti-aliased interpolation blurring.
- **Alpha & Transparency**: Correct alpha channels, absence of unintended partial transparency or haloing around sprites.
- **Palette Consistency**: Harmonized contrast and luminance matching the project's medieval art direction.
- **Border Alignment & Edge Continuity**: Clean edge cutoffs that align with adjacent tiles.
- **Connection Anchors & Widths**: Standardized entry/exit points for pathways, roads, and waterways.
- **Artifact Detection**: Verification that no generation noise, stray single pixels, or watermark remnants exist.
- **Godot Import Settings**: `.import` preset verification (ensuring 2D pixel-art flags are set).

> **Safety Rule**: Never apply automatic destruction or irreversible pixel alterations when a correction cannot be determined deterministically. Always preserve the original raw generation asset in an archive folder.

---

## 4. Controlled Artistic Iteration

To prevent endless aesthetic polishing and protect project velocity:
- **Production Iteration Budget**:
  - `Step 1`: Initial generation.
  - `Step 2`: One targeted correction / regeneration pass for notable flaws.
  - `Step 3`: One final corrective touch-up pass if strictly necessary.
- **Backlog Deferral**: Minor subjective aesthetic improvements beyond this budget must be logged in the backlog rather than delaying active iterations.
- **Non-Negotiables**: Gameplay readability, clear tile identification, and unbroken edge connectivity must always be satisfied.
- **Batch Review**: Review and approve assets in batches on representative test boards rather than in isolation.

---

## 5. Illustrative Reference Kit

The following set serves as an initial conceptual reference collection to establish artistic anchors:
- `Grassland`: Base open terrain.
- `House`: Basic civilian / economic building.
- `Farm`: Food production / rural structure.
- `Market`: Commercial hub.
- `Church`: Religious focal structure.
- `Barracks`: Military recruiting center.
- `Castle`: Fortress / administrative center.
- `Road`: Linear transport connection tile.
- `River`: Waterway connection and boundary tile.
- `Forest`: Natural barrier / resource terrain.

> *Disclaimer: This reference list is purely illustrative for artistic calibration and does not constitute the approved gameplay catalog. No graphical assets are generated during task `I00-P01`.*
