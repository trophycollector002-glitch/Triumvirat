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

### I02 road tile preparation

The Product Owner supplied `straight_road.png`, `road_curve.png` and `road_end.png` as 1254 × 1254 RGB PNGs. The AI generation tool is unspecified. The byte-identical originals are kept in `assets/raw/`.

1. Reduce to 128 × 128 using Lanczos. It reduces aliasing when shrinking the supplied fine, soft-grained detail. This is size normalization of the supplied art.
2. Align the authored road bands by bicubic remapping. The straight road keeps its horizontal axis, the curve's south exit shifts to the center, and the Road End adjustment tapers before the authored camp on the turning area.
3. Isolate the contiguous road artwork and feather it onto the approved grassland. Use a strip sampled from Straight Road to match material at all contacts, blending it into the first eight pixels of depth. Each border contact is exactly pixels 48–79, and the rest of the border uses the corresponding approved grass pixels.
4. Save opaque RGBA PNGs. Godot review uses nearest filtering. The interior gravel has slight tonal variation, with a warmer end around the authored camp.

Regenerate the production tiles and previews from the repository root.

```powershell
python tools/assets/prepare_i02_roads.py
python tools/assets/create_board_preview.py --roads-dir assets/tiles --output-dir build/previews/i02-p03
```

The ignored `build/previews/i02-p03/` folder contains `road_board_12x12_100.png` and `road_board_12x12_50.png`, `road_detail_100.png` and `road_detail_50.png`, and the enlarged `road_contacts_300.png`. The separate `src/scenes/review/asset_review.tscn` scene shows the production textures at native size, including a neutral empty cell south of the curve. Visual inspection found continuous occupied road joins. This technical and visual review leaves artwork approval to the Product Owner.

### I04 economic tile preparation

The Product Owner supplied the AI-generated `assets/raw/bank.png` and `assets/raw/trading_post.png` as 1254 × 1254 RGB PNGs. The generation tool is unspecified. The original bytes are preserved in those paths.

1. Normalize the illustrations with the I02 Lanczos reduction and save opaque 128 × 128 RGBA textures under `assets/tiles/`.
2. Blend the Bank's four edges and the Trading Post's North, East and West edges into the approved grassland. The blend covers the outer 12 pixels with exact grassland pixels at the boundary. The Bank keeps its authored building and interior terrain.
3. Gradually widen and center the Trading Post approach below the entrance using a local bicubic mesh. Apply the I02 eight-pixel feather using the approved Straight Road West profile at South x=48–79 and approved grass outside that span. The building keeps its supplied orientation.
4. Reference the dedicated textures from the Bank and Trading Post definitions. Use Godot's lossless 2D import without mipmaps and the existing nearest filtering.

Regenerate the textures and review compositions from the repository root.

```powershell
python tools/assets/prepare_i04_economic_tiles.py
python tools/assets/create_board_preview.py --economic-dir assets/tiles --output-dir build/previews/i04-p04
powershell -NoProfile -ExecutionPolicy Bypass -File tools/validation/validate.ps1 -RequireAll
```

In the ignored `build/previews/i04-p04/` directory, `economic_board_{100,200}.png` shows Banks alongside Houses and one another, both buildings in context, and an empty cell south of the Trading Post. `technical_road_connection_{100,200}.png` and `technical_road_seam_{100,200}.png` show the join with a Straight Road texture rotated 90° counterclockwise. These historical I04-P04 images used a rotated reference before I04-P04B integrated the dedicated vertical road texture.

The Godot scene `src/scenes/review/asset_review.tscn` displays the production board composition at native tile size. Python tests check that the economic PNGs are opaque RGBA and that the five previously approved production PNGs match their I04-P03 SHA-256 digests. Godot tests check dedicated texture references, size, opacity, and exact grass and road contact pixels. Product Owner visual approval remains pending.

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

### I04 selective road rotations

Run `py tools/assets/prepare_i04_road_rotations.py` from the repository root. The script writes seven opaque 128 × 128 RGBA variants and `build/previews/i04-p04b/road-orientations.png`. The contact sheet displays the ten road orientations at native size, plus a representative network connecting the Trading Post to the vertical Straight Road.

The Pillow pipeline isolates road pixels from the approved composites, transforms the foreground, and composites it on the original grass orientation. Road End keeps its tents, fire, crates and clearing in their original perspective while the approach is recomposed from the existing gravel. The I02 contact feather restores the road profile at pixels 48–79 and matches the exact grass pixels at all other border positions. Automated checks compare regenerated pixels, contacts and untouched approved source hashes. Product Owner visual approval is pending.

The same preview directory contains Full HD Godot captures of the invalid horizontal approach (`match-00-horizontal-fr.png`), its 90° valid preview (`match-90-vertical-fr.png` and `match-90-vertical-en.png`), and the completed connection (`match-connected-en.png`).

### I06 building and resource artwork

The Product Owner supplied all five AI-generated PNGs at 1254 × 1254 in `assets/raw/`. The original bytes are preserved. The generation tool is unspecified.

| Source in `assets/raw/` | Source format | Production path | Normalization |
| --- | --- | --- | --- |
| `barracks.png` | RGB, opaque | `assets/tiles/barracks.png` | Lanczos reduction to 120 px, centered on canonical Grass. A local feathered mask retains the building, training yard, and immediate ground. |
| `church.png` | RGB, opaque | `assets/tiles/church.png` | Lanczos reduction to 104 px, centered on canonical Grass. The reduced scale leaves room around the cross and paving. A local feathered mask retains the building and approach. |
| `gold.png` | RGBA, alpha 0–255 | `assets/icons/resources/gold.png` | Clear alpha below 16, crop to the silhouette, reduce with BOX to 28 × 25, and center on a transparent canvas. |
| `military.png` | RGBA, alpha 0–255 | `assets/icons/resources/military.png` | Same alpha cleanup and crop, with a centered 28 × 28 crossed-sword silhouette. |
| `faith.png` | RGBA, alpha 0–255 | `assets/icons/resources/faith.png` | Same alpha cleanup and crop, with a centered 25 × 28 cross silhouette. |

Both building textures are opaque 128 × 128 RGBA. The existing I05 outer grass feather makes the four cardinal borders pixel-identical to their corresponding Grass borders. The icon canvases are 32 × 32 RGBA with a 2 px minimum transparent margin. The Godot imports use lossless texture compression with mipmaps disabled and inherit nearest-neighbor filtering from the project. The current Windows preset excludes `assets/raw/`, `src/scenes/review/` and `build/`.

```powershell
python tools/assets/prepare_i06_assets.py
python tools/assets/create_i06_previews.py
powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -RequireAll
```

In `build/previews/i06-p03/`, the building sheets show each tile at native resolution and 4×, with separate Grass surrounds and a mixed board with House and Bank. `resource_icons_100.png` and `resource_icons_400.png` show all three icons with counters on light and dark backgrounds, at 16, 24, and 32 px, plus a grayscale row. `godot_asset_review.png` shows the existing Godot review scene rendered at 1920 × 1080. The comparison found continuous grass joins and distinct sword and cross silhouettes. Internal details are naturally reduced at 16 px. Product Owner visual approval remains pending.

The gate uses the `tile` profile for fully opaque 128 × 128 RGBA assets and the `resource-icon` profile for 32 × 32 RGBA assets with a transparent background and visible foreground. The preparation script verifies the canonical border and icon padding, and the Godot suite verifies catalog texture bindings, exact border pixels, and icon loading. Local validation passed all seven steps (149 GDScript tests, 4,039 assertions, 24 Python tests). A second preparation reproduced the five output PNGs byte-for-byte. The local `before-sha256.csv`, `after-sha256.csv`, and `generated-sha256.csv` record the original, preserved, and newly generated bytes.
