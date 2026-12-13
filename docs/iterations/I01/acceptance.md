# Iteration I01 — Acceptance Criteria: First Playable Prototype

This document defines the authoritative, measurable acceptance criteria for **Iteration I01** (`v0.1.0`). All automated tests and manual playtest verification scenarios must satisfy these criteria before `I01` can be considered complete.

---

## 1. Automated Acceptance Scenarios (Headless GDScript Tests)

I01-P02 verified all 30 gameplay criteria below with the headless suites in `tests/`. The unified run passed 25 GDScript tests (581 assertions), including the foundation suites, and 12 Python asset-validator tests.

In the complete default matches, Player 1 wins in Round 6 with 21 gold against 15 and both players have six Houses. When Player 1 passes each turn, Player 2 wins in Round 6 with 21 gold against 6 and the players have one and six Houses respectively.

### 1.1 Match Initialization
- [x] **AC-INIT-01 (Board Geometry)**: Board is initialized with dimensions $12 \times 12$, containing exactly $144$ addressable cells.
- [x] **AC-INIT-02 (Player Initialization)**: Exactly two players exist (Player 1 and Player 2). Their default balances begin at $0$ before first-turn production.
- [x] **AC-INIT-03 (Initial Tile Placement)**: Exactly two initial House tiles exist on the board at match start:
  - Player 1 House at grid coordinates `(0, 5)`.
  - Player 2 House at grid coordinates `(11, 5)`.
- [x] **AC-INIT-04 (First Player Active)**: Player 1 is designated as the active player for Turn 1.
- [x] **AC-INIT-05 (First Turn Production)**: At the start of Turn 1, Player 1 collects $+1$ gold from their initial House, resulting in a balance of $1$ gold and a placement allowance of $1$.
- [x] **AC-INIT-06 (Inactive Player Isolation)**: Player 2 collects $0$ gold at match start and remains at $0$ gold until Player 2's first turn begins.

### 1.2 Placement Rules & Adjacency
- [x] **AC-PLACE-01 (Valid Orthogonal Placement)**: Placing a House on an empty cell that shares an orthogonal edge (North, South, East, West) with an owned tile succeeds.
- [x] **AC-PLACE-02 (Diagonal Adjacency Rejection)**: Placing on an empty cell that is adjacent *only* diagonally to an owned tile fails.
- [x] **AC-PLACE-03 (Enemy Adjacency Rejection)**: Placing on an empty cell adjacent *only* to an opponent's tile fails.
- [x] **AC-PLACE-04 (Occupied Cell Rejection)**: Attempting to place a tile on an already occupied cell (friendly or enemy) fails.
- [x] **AC-PLACE-05 (Out-of-Bounds Rejection)**: Attempting to place a tile outside grid bounds ($x < 0$, $x \ge 12$, $y < 0$, $y \ge 12$) fails.
- [x] **AC-PLACE-06 (Inactive Player Rejection)**: Placement attempts submitted for the inactive player fail.
- [x] **AC-PLACE-07 (Placement Allowance Enforcement)**: A second placement attempt during the same turn fails (maximum 1 placement per turn).
- [x] **AC-PLACE-08 (Invalid Placement Conservation)**: A rejected placement attempt modifies neither board occupancy, player gold balance, nor the remaining placement allowance.
- [x] **AC-PLACE-09 (Zero Cost Deduction)**: A successful placement deducts $0$ gold from the active player's balance.
- [x] **AC-PLACE-10 (Turn Continuity)**: A successful placement consumes the placement allowance ($1 \to 0$) but does *not* automatically terminate the player's turn.

### 1.3 Resource Production
- [x] **AC-PROD-01 (Turn-Start Execution)**: Resource production executes automatically and exactly once per turn during the start-of-turn transition.
- [x] **AC-PROD-02 (Active Player Exclusivity)**: Only the currently active player collects gold during their turn; the inactive player receives nothing.
- [x] **AC-PROD-03 (Linear House Scaling)**: Each owned House contributes exactly $1$ gold to production ($\text{Produced Gold} = N_{\text{owned}} \times 1$).
- [x] **AC-PROD-04 (Deferred New Tile Production)**: A House placed during turn $T$ produces its first gold at the beginning of turn $T+1$ of its owner.
- [x] **AC-PROD-05 (Passive Turn Preservation)**: Ending a turn without constructing preserves all accumulated gold and triggers normal production on the subsequent turn.

### 1.4 Turn Lifecycle Management
- [x] **AC-TURN-01 (Alternation)**: Invoking `end_turn(expected_turn_id)` cleanly switches the active player ($P_1 \to P_2$ and $P_2 \to P_1$).
- [x] **AC-TURN-02 (Allowance Reset)**: At the start of a player's turn, their placement allowance resets to $1$.
- [x] **AC-TURN-04 (Turn Identity and Reentrancy)**: A command with the current turn identifier advances the turn once. Duplicate or stale identifiers and reentrant commands are rejected without state change. Two explicit commands with distinct current identifiers can advance successive turns.

### 1.5 Economic Progression & Victory
- [x] **AC-VICT-01 (Triangular Progression)**: When a player places a House on every turn, gold accumulation follows the exact sequence: Turn 1: 1, Turn 2: 3, Turn 3: 6, Turn 4: 10, Turn 5: 15, Turn 6: 21.
- [x] **AC-VICT-02 (Threshold Trigger)**: Victory triggers immediately when the active player's gold reaches or exceeds $20$ during start-of-turn evaluation.
- [x] **AC-VICT-03 (Overshoot Acceptance)**: Victory triggers cleanly when exceeding the threshold (e.g. at $21$ gold); an exact balance of $20$ is not required.
- [x] **AC-VICT-04 (Terminal State Lock)**: In the `MATCH_OVER` state, further tile placements, production runs, and turn transitions are rejected.
- [x] **AC-VICT-05 (Asymmetrical Victory)**: If one player skips placements, the other player still reaches victory upon accumulating $\ge 20$ gold.
- [x] **AC-VICT-06 (Match Restart Integrity)**: Restart restores the same gameplay state as a new default match. Both balances reset to $0$ before normal first-turn production. The published state has the two initial Houses, Player 1 active with $1$ gold, Player 2 with $0$ gold, Round 1, and no winner.

---

## 2. Interactive & Presentation Acceptance Scenarios (Manual & Visual)

I01-P04 verified the reusable board. I01-P05 rechecked interaction in the production scene and in the canonical Windows executable. Windows desktop input and GPU captures covered 1920 × 1080 and a smaller 1278 × 712 client area. The production review covers preview and placement after panning and resizing, input isolation, cancellation, double-click handling, restart and terminal lock. The I01-P04 review also verified camera suspension on focus loss. The I01-P05 unified suite passed 38 GDScript tests (1,021 assertions) and 12 Python tests. Product Owner artistic approval remains open.

### 2.1 Resolution & Screen Composition
- [x] **AC-UI-01 (Full HD Authoring)**: The game renders strictly in 1920 × 1080 logical resolution ([D021](../../decisions.md#d021-single-full-hd-reference-resolution)). Window resizing maintains integer or clean aspect-ratio scaling without stretching or clipping HUD elements.
- [x] **AC-UI-02 (Fixed HUD Layout)**: The top status HUD and right-hand action panel remain fixed on screen and do not drift or jitter when the board camera moves.
- [x] **AC-UI-03 (Status Clarity)**: Top HUD clearly shows round count, both players' current gold vs. threshold (`X / 20 Or`), player colors, and active turn banner.
- [x] **AC-UI-04 (Fullscreen Startup)**: The production application starts in borderless fullscreen mode by default (`display/window/size/mode=3` / `Window.MODE_FULLSCREEN`), leaving no Windows taskbar or titlebar obstructing the gameplay viewport, ensuring bottom-edge camera scrolling is fully accessible while preserving normal OS focus switching.

### 2.2 Board Navigation & Camera
- [x] **AC-CAM-01 (Edge Scrolling)**: Moving the mouse within $30\text{px}$ of the gameplay viewport edges pans the camera smoothly in that direction.
- [x] **AC-CAM-02 (Boundary Clamping)**: Camera panning is strictly clamped to the perimeter of the 12 × 12 board; no infinite void can be viewed.
- [x] **AC-CAM-03 (Single-Axis Fit)**: If an axis fits entirely inside the viewport, camera scrolling on that axis is locked and centered.

### 2.3 Construction Interaction & Visual Feedback
- [x] **AC-TURN-03 (Selection Clearance)**: Any active construction selection or preview is cleared during the turn transition.
- [x] **AC-INTR-01 (Selection & Highlighting)**: Clicking `Construire` highlights all valid adjacent placement cells on the board.
- [x] **AC-INTR-02 (Cursor Preview)**: A semi-transparent House preview snaps to the cell under the mouse cursor.
- [x] **AC-INTR-03 (Validity Feedback)**: Hovering over a valid cell displays positive feedback (green tint/indicator); hovering over an invalid cell displays rejection feedback (red tint/indicator).
- [x] **AC-INTR-04 (Cancellation)**: Pressing Escape or Right-Click cancels construction mode and clears the cursor preview.
- [x] **AC-INTR-05 (UI Click Isolation)**: Clicking on buttons in the HUD or side panel does not trigger accidental tile placements on the board underneath. *Reverified with the production HUD and sidebar.*

### 2.4 Graphical Quality & Cohesion
- [x] **AC-ART-01 (Pixel Art Aesthetics)**: Both the empty ground tile and the House tile conform to the medieval pixel-art direction ([D011](../../decisions.md#d011-medieval-pixel-art)). *Accepted by Product Owner during I01 playtesting: initial artistic direction, illustrations, and board readability approved at prototype quality level.*
- [x] **AC-ART-02 (Technical Asset Compliance)**: `assets/tiles/ground.png` and `assets/tiles/house.png` are exactly 128 × 128 pixels, 32-bit PNG RGBA, and pass `tools/assets/validate_assets.py --profile tile` (verified in I01-P03).
- [x] **AC-ART-03 (Ownership Distinguishability)**: Placed Houses display clear, visible player indicators (Blue for P1, Red for P2) that remain readable at normal viewing scale.

### 2.5 Victory Screen & Match Closure
- [x] **AC-END-01 (Victory Modal)**: When a player reaches $\ge 20$ gold, a victory overlay appears announcing the winning player and final score.
- [x] **AC-END-02 (Restart Button)**: Clicking `Recommencer` closes the modal and starts a fresh match immediately.
- [x] **AC-END-03 (Quit Actions)**: A clearly visible `Quitter le jeu` button is available in the secondary action area of the right-hand panel during an active match, and an equivalent quit button is available on the victory modal. Both cleanly terminate the application through the native Godot application lifecycle without leaving background processes or triggering accidental gameplay actions.

---

## 3. Delivery & Pipeline Acceptance Criteria

The canonical executable passed all seven automated validation steps and the staged headless smoke test. The Product Owner performed hands-on playtesting on the standalone Windows executable (`0.1.0`) following the I01-VAL01 corrections and formally accepted the initial gameplay loop and artistic direction at prototype quality level:
- **Vertical edge scrolling**: Verified by Product Owner as functioning correctly in both upward and downward directions.
- **Horizontal edge scrolling**: Cannot be exercised on the default board because the entire horizontal axis fits within the gameplay viewport; verified by Product Owner as expected behavior conforming to single-axis fit design ([AC-CAM-03](#22-board-navigation--camera) / [D023](../../decisions.md#d023-board-dimensions-and-navigation)).
- **Quit actions**: Verified by Product Owner as cleanly closing the application.
- **Gameplay loop & visual baseline**: Full two-player turn loop, gold accumulation, House placement, board readability, victory screen, and restart verified and approved.

- [x] **AC-PIPE-01 (Automated Validation Suite)**: `powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -RequireAll` passes completely with exit code `0` (all 7 steps passed).
- [x] **AC-PIPE-02 (Standalone Windows Executable)**: `tools/build/build_windows.ps1` builds `build/windows/Triumvirat.exe` without errors.
- [x] **AC-PIPE-03 (Smoke Test)**: The generated executable launches headlessly and windowed, runs cleanly, and exits without script errors.
- [x] **AC-PIPE-04 (Provenance Integrity)**: `build/windows/build-info.json` records matching executable SHA-256 hash, correct version (`v0.1.0`), and iteration `I01`.
- [x] **AC-PIPE-05 (No Editor Dependency)**: The entire match can be launched and played to completion directly via `build/windows/Triumvirat.exe`.
- [x] **AC-PIPE-06 (Product Owner Sign-Off)**: The Product Owner performs hands-on playtesting before final iteration approval. *Formally approved by Franck; initial gameplay loop, art direction, vertical scrolling, and quit actions accepted at prototype quality level.*
