# Iteration I04 — Acceptance Criteria: Economy & Target Turn Lifecycle

This document establishes the authoritative, measurable acceptance criteria for Iteration `I04` (`v0.4.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

As of `I04-REL01`, **55 of 55 criteria are approved**.

- Completed in `I04-P02`: `AC-DRAW-01`, `AC-DRAW-02`, `AC-DRAW-03`, `AC-DRAW-04`, `AC-DRAW-05`, `AC-DRAW-06`, `AC-ECON-01`, `AC-ECON-02`, `AC-ECON-04`, `AC-ECON-05`, `AC-TURN-01`, `AC-TURN-02`, `AC-TURN-07`, `AC-TURN-08`, `AC-PIPE-01`, `AC-PIPE-05`.
- Completed in `I04-P03`: `AC-TURN-03`, `AC-TILE-01`, `AC-TILE-02`, `AC-TILE-03`, `AC-TILE-04`, `AC-TILE-05`, `AC-TILE-06`, `AC-TILE-07`, `AC-TILE-08`, `AC-UI-04`.
- Completed in `I04-P04`: `AC-PIPE-02`.
- Completed in `I04-P04B`: `AC-ROT-01` through `AC-ROT-10`.
- Completed in `I04-P05`: `AC-ECON-03`, `AC-UI-01`, `AC-UI-02`, `AC-UI-03`, `AC-UI-05`, `AC-UI-06`, `AC-UI-07`, `AC-UI-08`, `AC-I18N-01`, `AC-I18N-02`, `AC-I18N-03`.
- Completed in `I04-P06`: `AC-ECON-06`, `AC-TURN-04`, `AC-TURN-05`, `AC-TURN-06`, `AC-PIPE-03`, `AC-PIPE-04`.
- Completed in `I04-REL01`: `AC-PIPE-06` (Product Owner approval on December 15, 2026. P06 commit: `7ca74f8d2af8c9b05da98e9ebbbd475b5fe8d689`. Remote CI: `49647776038`).

The strict validation pipeline exited 0 with 100 GDScript tests, 3,081 assertions, and 15 Python tests. `test_complete_animated_economy_match_through_player_input` covers the production catalog through draw, replacement, construction, disconnection and reconnection, Bank interest, animated victory, restart, and quit. Its seeded configuration sets the victory threshold to 20 gold. The timeline regression exercises more than 75 gain records and a large credited interest amount within the default 1.45-second limit.

The standalone Windows v0.4.0 export passed its staging smoke test and was promoted to `build/windows/Triumvirat.exe`. The adjacent manifest records task `I04-P06`, branch `develop`, and SHA-256 `38C1C3B4CCADD5774AD9293EDE0543EE704191623622890D49EAD04B7AA79ED6`. A separate OS-input playthrough used the default 100-gold threshold. It replaced a tile in the full reserve, paid for a Trading Post and a Bank, connected the Trading Post with a rotated Straight Road, then reached 101 gold at round 16. The restart reopened the initial draw at 0 gold for both players. The Quit button closed the process with code 0. The archived v0.3.0 executable and manifest retained their SHA-256 hashes.

The Full HD FR/EN captures and the 60 FPS recording under `build/previews/i04-p06/` show spending, ordinary production, rounded interest, progressive treasury and progress bar, board inspection during resolution, victory, and the two P05-F01 messages. Remote P06 CI and the Product Owner's hands-on playtest are pending.

---

## 1. Drawing Phase & Randomness

- [x] **AC-DRAW-01 (Free Tile Drawing)**: Drawing any proposed tile from the central modal consumes strictly 0 gold, regardless of the tile's construction cost or the player's current treasury balance ([D070](../../decisions.md#d070-free-drawing-and-paid-placement)).
- [x] **AC-DRAW-02 (Drawing Independent of Affordability)**: Unaffordable tiles (`placement_cost > current_gold`) remain fully selectable during the draw phase ([D076](../../decisions.md#d076-drawing-independent-of-affordability)).
- [x] **AC-DRAW-03 (Removal of Anti-Blocking Guarantee)**: Tile drawing uses pure uniform random sampling without replacement from accessible catalog definitions, with no override based on board geometry, reserve contents, or affordability ([D099](../../decisions.md#d099-remove-anti-blocking-guarantee)).
- [x] **AC-DRAW-04 (Distinct Offers)**: All three proposals offered in a draw phase represent distinct tile definitions whenever the accessible catalog contains at least 3 definitions ([D055](../../decisions.md#d055-distinct-acquisition-proposals)).
- [x] **AC-DRAW-05 (Full Reserve Replacement)**: Drawing with a full reserve (6/6) opens the dedicated replacement modal; selecting a slot and confirming replaces only that slot without financial compensation or loss ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal), [D100](../../decisions.md#d100-discard-only-through-full-reserve-replacement)).
- [x] **AC-DRAW-06 (Explicit Skip)**: Clicking « `Passer la pioche` » resolves the draw phase without adding a tile to the reserve or consuming placement allowance ([D058](../../decisions.md#d058-optional-acquisition-with-explicit-resolution), [D070](../../decisions.md#d070-free-drawing-and-paid-placement)).

---

## 2. Paid Construction & Placement Economics

- [x] **AC-ECON-01 (Starting Gold)**: Both players begin the match with exactly 0 gold ([D075](../../decisions.md#d075-starting-gold)).
- [x] **AC-ECON-02 (No Initial Production)**: No resource collection occurs prior to the first player's initial draw phase ([D075](../../decisions.md#d075-starting-gold)).
- [x] **AC-ECON-03 (Affordability Gating on Placement Mode)**: Selecting an unaffordable reserve tile displays its cost in red and localized insufficient-gold feedback without activating placement mode, legal-cell highlights, or ghost previews on the board ([D087](../../decisions.md#d087-unaffordable-reserve-tile-consultation), [D108](../../decisions.md#d108-explicit-placement-restriction-feedback)).
- [x] **AC-ECON-04 (Atomic Construction Payment)**: Confirming placement of a tile with cost $C$ on a legal cell places the tile, removes the specific instance from reserve, decrements placement allowance by 1, and deducts exactly $C$ gold from the player's treasury atomically ([D077](../../decisions.md#d077-configurable-base-construction-cost)).
- [x] **AC-ECON-05 (Free Construction Cost Zero)**: Confirming placement of a tile with cost 0 (House, Roads) deducts 0 gold and generates no spending feedback pop.
- [x] **AC-ECON-06 (Construction Spending Feedback)**: Confirming placement of a paid tile (Trading Post, Bank) displays a floating negative integer pop (`-4`, `-8`) that rises and fades out above the placed cell, with progressive treasury deduction in the HUD ([D097](../../decisions.md#d097-construction-spending-feedback)).

---

## 3. Turn Lifecycle & Production Resolution

- [x] **AC-TURN-01 (Three-Phase Sequence)**: A turn progresses strictly in order: `DRAW` $\to$ `ACTIONS` $\to$ `RESOLUTION` ([D046](../../decisions.md#d046-target-turn-lifecycle)).
- [x] **AC-TURN-02 (Immediate Production Eligibility)**: Tiles constructed during turn $T$ participate in Step 1 and Step 2 of end-of-turn resolution on turn $T$ ([D047](../../decisions.md#d047-immediate-production-eligibility)).
- [x] **AC-TURN-03 (Resolution Ordering by Category)**: End-of-turn resolution executes ordinary production first (oldest to newest), then interest on the running treasury (oldest to newest), then victory evaluation ([D080](../../decisions.md#d080-interest-calculation-base), [D093](../../decisions.md#d093-chronological-resolution-by-category)).
- [x] **AC-TURN-04 (Production Pop Animation)**: Each tile generating positive resources displays a floating positive integer pop (`+1`, `+3`, etc.) that rises and fades out above the tile ([D085](../../decisions.md#d085-production-pop-and-fade-out)). Inactive tiles display no pops.
- [x] **AC-TURN-05 (Progressive Treasury Interpolation)**: The HUD treasury balance counts up progressively during resolution, accelerating for large sums ([D086](../../decisions.md#d086-animated-end-of-turn-resolution)).
- [x] **AC-TURN-06 (Read-Only Input During Resolution)**: During resolution presentation, camera movement and tile inspection remain active, while gameplay commands and duplicate end-turn clicks are strictly blocked ([D094](../../decisions.md#d094-read-only-interaction-during-resolution)).
- [x] **AC-TURN-07 (Economic Victory Evaluation)**: Victory is evaluated at the end of resolution against the 100 gold threshold ([D084](../../decisions.md#d084-configurable-victory-threshold)). Reaching $\ge 100$ gold triggers the victory modal immediately after presentation.
- [x] **AC-TURN-08 (No Defeat on Territorial Blockage)**: Inability to place additional tiles does not end the match; blocked players continue drawing, reserving, and producing ([D101](../../decisions.md#d101-continue-when-territorially-blocked)).

---

## 4. Conditional & Periodic Tile Mechanics

- [x] **AC-TILE-01 (Six Production Definitions)**: Catalog contains exactly House, Straight Road, Road Curve, Road End, Trading Post, and Bank with configured costs and stats ([D078](../../decisions.md#d078-i04-economic-catalog)).
- [x] **AC-TILE-02 (Trading Post Connected Yield)**: A placed Trading Post produces +3 gold if its South road edge directly connects to an adjacent occupied road edge belonging to ANY owner ([D089](../../decisions.md#d089-definition-specific-production-conditions), [D090](../../decisions.md#d090-configurable-neighbor-ownership)).
  - The genuine I04-P04B regression draws and pays for the actual Trading Post, then draws and places the actual Straight Road at 90° directly to its south. The post contributes +3 ordinary gold at the next owner resolution.
- [x] **AC-TILE-03 (Trading Post Disconnected Inactivity)**: A placed Trading Post produces 0 gold when its South road edge faces grass, empty space, or a non-road edge ([D089](../../decisions.md#d089-definition-specific-production-conditions)).
- [x] **AC-TILE-04 (Bank Cycle Progression)**: A placed Bank advances its cycle by 1 on its placement turn and by 1 on each subsequent owner resolution phase ([D079](../../decisions.md#d079-individual-periodic-production-cycles)).
- [x] **AC-TILE-05 (Bank Cycle Owner Isolation)**: A Bank's cycle does not advance during the opponent's turn ([D079](../../decisions.md#d079-individual-periodic-production-cycles)).
- [x] **AC-TILE-06 (Bank Interest on Due Turn)**: On cycle step 3, a Bank earns 5% interest on the running treasury, adds the rounded gain, and resets its cycle counter to 0 ([D079](../../decisions.md#d079-individual-periodic-production-cycles), [D080](../../decisions.md#d080-interest-calculation-base)).
- [x] **AC-TILE-07 (Multiplicative Compounding Order)**: Multiple due Banks resolve in chronological placement order, each calculating interest from the updated running treasury resulting from preceding Banks ([D081](../../decisions.md#d081-multiplicative-interest-and-placement-order)).
- [x] **AC-TILE-08 (Half-Up Integer Rounding)**: Interest rounds half-up: 35 gold $\times$ 5% = 1.75 $\to$ +2 gold; 10 gold $\times$ 5% = 0.50 $\to$ +1 gold; 9 gold $\times$ 5% = 0.45 $\to$ 0 gold ([D082](../../decisions.md#d082-integer-resources-and-rounding)).

---

## 5. User Interface, Forecasting & Visualization

- [x] **AC-UI-01 (Draw Card Construction Cost)**: Draw proposal cards display `Coût : X or` or `Coût : Gratuit`, colored red if unaffordable ([D098](../../decisions.md#d098-construction-cost-in-draw-cards)).
- [x] **AC-UI-02 (HUD Predicted Income Display)**: Top HUD displays predicted end-of-turn gold income as `Current / 100 (+Predicted)` ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
- [x] **AC-UI-03 (HUD Progress Bar Extension)**: Victory progress bar renders a distinct semi-transparent extension indicating predicted income ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
- [x] **AC-UI-04 (Forecasting Equality & Immutability)**: Income forecast strictly equals the actual gain resolved at end-of-turn and causes zero mutation to match or RNG state ([D096](../../decisions.md#d096-predicted-end-of-turn-production)).
- [x] **AC-UI-05 (Trading Post Visual Inactivity)**: Disconnected Trading Posts appear visually desaturated on the board while retaining full ownership badge saturation ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
- [x] **AC-UI-06 (Trading Post Dynamic Saturation Recovery)**: Connecting an adjacent road to a previously disconnected Trading Post immediately restores normal saturation ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
- [x] **AC-UI-07 (Bank Cycle Pip Indicators)**: Placed Banks render discrete square pips (0/3 to 3/3 green) matching their current cycle progress ([D091](../../decisions.md#d091-board-state-visualization-and-inspection)).
- [x] **AC-UI-08 (Board Tile Sidebar Inspection)**: Clicking any placed board tile when not in placement mode displays its details, owner, condition status, and cycle in the sidebar card ([D092](../../decisions.md#d092-sidebar-tile-inspection)).

---

## 6. Internationalization

- [x] **AC-I18N-01 (Draw Terminology Localized)**: Draw phase uses « `Pioche` », « `Choisir` », and « `Passer la pioche` » in French (English: « `Draw` », « `Choose` », « `Skip Draw` ») ([D070](../../decisions.md#d070-free-drawing-and-paid-placement)).
- [x] **AC-I18N-02 (Trading Post & Bank Metadata Localized)**: Names and concise functional descriptions translate dynamically in French and English ([D063](../../decisions.md#d063-game-internationalization), [D068](../../decisions.md#d068-optional-functional-tile-descriptions)).
- [x] **AC-I18N-03 (Fallback & Integrity)**: Default locale is French (`fr`) with English (`en`) fallback; no untranslated keys appear in HUD, cards, or inspection panels.

---

## 7. Pipeline, Regression & Playable Delivery

- [x] **AC-PIPE-01 (Unified Automated Validation)**: `tools/validation/validate.ps1 -RequireAll` passes completely with exit code 0.
- [x] **AC-PIPE-02 (Two Production Tile Assets)**: `trading_post.png` and `bank.png` adhere to 128 × 128 pixel-art standards, 32px road seam geometry, and pass Python asset validation. Godot tests verify texture references, loading, opacity and exact contact pixels. Product Owner approved.
- [x] **AC-PIPE-03 (Standalone Windows Executable v0.4.0)**: `tools/build/build_windows.ps1` produces a standalone executable at `build/windows/Triumvirat.exe` with verified provenance manifest recording version `0.4.0`.
- [x] **AC-PIPE-04 (Complete User-Driven Playable Match)**: A complete two-player match is playable from draw through paid construction, interest resolution, victory, restart, and quit via the standalone executable.
- [x] **AC-PIPE-05 (Regression Protection)**: All I01–I03 connectivity, camera, ownership, and reserve behaviors remain fully validated.
- [x] **AC-PIPE-06 (Product Owner Sign-Off)**: Product Owner performs hands-on playtest on the standalone executable and approves milestone closure.
## 8. Selective Pre-Placement Rotation

- [x] **AC-ROT-01 (Authorized Orientations)**: All six definitions match the approved N/E/S/W mapping and authorize only their listed orientations. Cycling wraps in both directions. Each authorized orientation resolves to a dedicated texture.
- [x] **AC-ROT-02 (Atomic Placement)**: Requested and stored orientations affect all cardinal contacts. Unauthorized or incompatible placements leave board, gold, allowance and reserve revision intact. Successful placements store the chosen orientation and sequence.
- [x] **AC-ROT-03 (Draw Compatibility)**: A 90°-only fit is reported as compatible at zero treasury and allowance during draw. The six-definition draw remains uniform without replacement.
- [x] **AC-ROT-04 (Current Preview)**: Changing orientation immediately updates the sidebar texture, ghost, eligible cells and red contact lines for that orientation.
- [x] **AC-ROT-05 (Controls and Input Isolation)**: Rotate using the sidebar arrows, R / Shift+R, or wheel over the board. Fixed tiles and draw cards hide the controls. Sidebar wheel, modal input and keyboard echo do not rotate a tile.
- [x] **AC-ROT-06 (Temporary Selection)**: Rotation has no construction cost or allowance effect. Right-click and Escape cancel. Switching slots, successful placement, turn transition and restart reset the temporary orientation.
- [x] **AC-ROT-07 (Detached Tiles and Camera)**: Modifying public tile snapshots cannot change authoritative orientation, order or Bank cycle progress. Ordinary refresh preserves camera position and restart resets it.
- [x] **AC-ROT-08 (Production Catalog Connectivity)**: An acquired, placed Trading Post first contributes zero. The acquired Straight Road placed at 90° immediately to its south activates it. The next owner resolution awards a +3 ordinary production record consistent with the forecast.
- [x] **AC-ROT-09 (Reproducible Art)**: Seven new opaque RGBA textures are reproducible, preserve grass orientation and match exact 32-pixel contacts. Approved source PNGs match their hashes. A preview shows all ten road orientations and a connected Trading Post network.
- [x] **AC-ROT-10 (Visual and Playtest Approval)**: Product Owner approves the new road variants, including Road End perspective and seams, and signs off on the rotation controls in the Windows development candidate.
