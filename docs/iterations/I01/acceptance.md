# Iteration I01 — Acceptance Criteria: First Playable Prototype

This document defines the authoritative, measurable acceptance criteria for **Iteration I01** (`v0.1.0`). All automated tests and manual playtest verification scenarios must satisfy these criteria before `I01` can be considered complete.

---

## 1. Automated Acceptance Scenarios (Headless GDScript Tests)

The following scenarios must be verified deterministically via headless GDScript unit tests in `tests/`:

### 1.1 Match Initialization
- [ ] **AC-INIT-01 (Board Geometry)**: Board is initialized with dimensions $12 \times 12$, containing exactly $144$ addressable cells.
- [ ] **AC-INIT-02 (Player Initialization)**: Exactly two players exist (Player 1 and Player 2), each initialized with a gold balance of $0$.
- [ ] **AC-INIT-03 (Initial Tile Placement)**: Exactly two initial House tiles exist on the board at match start:
  - Player 1 House at grid coordinates `(0, 5)`.
  - Player 2 House at grid coordinates `(11, 5)`.
- [ ] **AC-INIT-04 (First Player Active)**: Player 1 is designated as the active player for Turn 1.
- [ ] **AC-INIT-05 (First Turn Production)**: At the start of Turn 1, Player 1 collects $+1$ gold from their initial House, resulting in a balance of $1$ gold and a placement allowance of $1$.
- [ ] **AC-INIT-06 (Inactive Player Isolation)**: Player 2 collects $0$ gold at match start and remains at $0$ gold until Player 2's first turn begins.

### 1.2 Placement Rules & Adjacency
- [ ] **AC-PLACE-01 (Valid Orthogonal Placement)**: Placing a House on an empty cell that shares an orthogonal edge (North, South, East, West) with an owned tile succeeds.
- [ ] **AC-PLACE-02 (Diagonal Adjacency Rejection)**: Placing on an empty cell that is adjacent *only* diagonally to an owned tile fails.
- [ ] **AC-PLACE-03 (Enemy Adjacency Rejection)**: Placing on an empty cell adjacent *only* to an opponent's tile fails.
- [ ] **AC-PLACE-04 (Occupied Cell Rejection)**: Attempting to place a tile on an already occupied cell (friendly or enemy) fails.
- [ ] **AC-PLACE-05 (Out-of-Bounds Rejection)**: Attempting to place a tile outside grid bounds ($x < 0$, $x \ge 12$, $y < 0$, $y \ge 12$) fails.
- [ ] **AC-PLACE-06 (Inactive Player Rejection)**: Placement attempts submitted for the inactive player fail.
- [ ] **AC-PLACE-07 (Placement Allowance Enforcement)**: A second placement attempt during the same turn fails (maximum 1 placement per turn).
- [ ] **AC-PLACE-08 (Invalid Placement Conservation)**: A rejected placement attempt modifies neither board occupancy, player gold balance, nor the remaining placement allowance.
- [ ] **AC-PLACE-09 (Zero Cost Deduction)**: A successful placement deducts $0$ gold from the active player's balance.
- [ ] **AC-PLACE-10 (Turn Continuity)**: A successful placement consumes the placement allowance ($1 \to 0$) but does *not* automatically terminate the player's turn.

### 1.3 Resource Production
- [ ] **AC-PROD-01 (Turn-Start Execution)**: Resource production executes automatically and exactly once per turn during the start-of-turn transition.
- [ ] **AC-PROD-02 (Active Player Exclusivity)**: Only the currently active player collects gold during their turn; the inactive player receives nothing.
- [ ] **AC-PROD-03 (Linear House Scaling)**: Each owned House contributes exactly $1$ gold to production ($\text{Produced Gold} = N_{\text{owned}} \times 1$).
- [ ] **AC-PROD-04 (Deferred New Tile Production)**: A House placed during turn $T$ produces its first gold at the beginning of turn $T+1$ of its owner.
- [ ] **AC-PROD-05 (Passive Turn Preservation)**: Ending a turn without constructing preserves all accumulated gold and triggers normal production on the subsequent turn.

### 1.4 Turn Lifecycle Management
- [ ] **AC-TURN-01 (Alternation)**: Invoking `end_turn()` cleanly switches the active player ($P_1 \to P_2$ and $P_2 \to P_1$).
- [ ] **AC-TURN-02 (Allowance Reset)**: At the start of a player's turn, their placement allowance resets to $1$.
- [ ] **AC-TURN-03 (Selection Clearance)**: Any active construction selection or preview is cleared during the turn transition.
- [ ] **AC-TURN-04 (Idempotent Transitions)**: Repeated rapid calls to `end_turn()` or transitions during invalid states cannot trigger duplicate production or corrupted turn state.

### 1.5 Economic Progression & Victory
- [ ] **AC-VICT-01 (Triangular Progression)**: When a player places a House on every turn, gold accumulation follows the exact sequence: Turn 1: 1, Turn 2: 3, Turn 3: 6, Turn 4: 10, Turn 5: 15, Turn 6: 21.
- [ ] **AC-VICT-02 (Threshold Trigger)**: Victory triggers immediately when the active player's gold reaches or exceeds $20$ during start-of-turn evaluation.
- [ ] **AC-VICT-03 (Overshoot Acceptance)**: Victory triggers cleanly when exceeding the threshold (e.g. at $21$ gold); an exact balance of $20$ is not required.
- [ ] **AC-VICT-04 (Terminal State Lock)**: In the `MATCH_OVER` state, further tile placements, production runs, and turn transitions are rejected.
- [ ] **AC-VICT-05 (Asymmetrical Victory)**: If one player skips placements, the other player still reaches victory upon accumulating $\ge 20$ gold.
- [ ] **AC-VICT-06 (Match Restart Integrity)**: Invoking match restart cleanly restores all data: board cleared except initial Houses, gold reset to $0$, Player 1 active, Round 1 active, victory cleared.

---

## 2. Interactive & Presentation Acceptance Scenarios (Manual & Visual)

The following scenarios must be verified during visual testing and Product Owner playtest:

### 2.1 Resolution & Screen Composition
- [ ] **AC-UI-01 (Full HD Authoring)**: The game renders strictly in 1920 × 1080 logical resolution ([D021](../../decisions.md#d021-single-full-hd-reference-resolution)). Window resizing maintains integer or clean aspect-ratio scaling without stretching or clipping HUD elements.
- [ ] **AC-UI-02 (Fixed HUD Layout)**: The top status HUD and right-hand action panel remain fixed on screen and do not drift or jitter when the board camera moves.
- [ ] **AC-UI-03 (Status Clarity)**: Top HUD clearly shows round count, both players' current gold vs. threshold (`X / 20 Or`), player colors, and active turn banner.

### 2.2 Board Navigation & Camera
- [ ] **AC-CAM-01 (Edge Scrolling)**: Moving the mouse within $30\text{px}$ of the gameplay viewport edges pans the camera smoothly in that direction.
- [ ] **AC-CAM-02 (Boundary Clamping)**: Camera panning is strictly clamped to the perimeter of the 12 × 12 board; no infinite void can be viewed.
- [ ] **AC-CAM-03 (Single-Axis Fit)**: If an axis fits entirely inside the viewport, camera scrolling on that axis is locked and centered.

### 2.3 Construction Interaction & Visual Feedback
- [ ] **AC-INTR-01 (Selection & Highlighting)**: Clicking `Construire` highlights all valid adjacent placement cells on the board.
- [ ] **AC-INTR-02 (Cursor Preview)**: A semi-transparent House preview snaps to the cell under the mouse cursor.
- [ ] **AC-INTR-03 (Validity Feedback)**: Hovering over a valid cell displays positive feedback (green tint/indicator); hovering over an invalid cell displays rejection feedback (red tint/indicator).
- [ ] **AC-INTR-04 (Cancellation)**: Pressing Escape or Right-Click cancels construction mode and clears the cursor preview.
- [ ] **AC-INTR-05 (UI Click Isolation)**: Clicking on buttons in the HUD or side panel does not trigger accidental tile placements on the board underneath.

### 2.4 Graphical Quality & Cohesion
- [ ] **AC-ART-01 (Pixel Art Aesthetics)**: Both the empty ground tile and the House tile conform to the medieval pixel-art direction ([D011](../../decisions.md#d011-medieval-pixel-art)).
- [ ] **AC-ART-02 (Technical Asset Compliance)**: `assets/tiles/ground.png` and `assets/tiles/house.png` are exactly 128 × 128 pixels, 32-bit PNG RGBA, and pass `tools/assets/validate_assets.py --profile tile`.
- [ ] **AC-ART-03 (Ownership Distinguishability)**: Placed Houses display clear, visible player indicators (Blue for P1, Red for P2) that remain readable at normal viewing scale.

### 2.5 Victory Screen & Match Closure
- [ ] **AC-END-01 (Victory Modal)**: When a player reaches $\ge 20$ gold, a victory overlay appears announcing the winning player and final score.
- [ ] **AC-END-02 (Restart Button)**: Clicking `Recommencer` closes the modal and starts a fresh match immediately.

---

## 3. Delivery & Pipeline Acceptance Criteria

- [ ] **AC-PIPE-01 (Automated Validation Suite)**: `powershell -ExecutionPolicy Bypass -File .\tools\validation\validate.ps1 -RequireAll` passes completely with exit code `0` (all 7 steps passed).
- [ ] **AC-PIPE-02 (Standalone Windows Executable)**: `tools/build/build_windows.ps1` builds `build/windows/Triumvirat.exe` without errors.
- [ ] **AC-PIPE-03 (Smoke Test)**: The generated executable launches headlessly and windowed, runs cleanly, and exits without script errors.
- [ ] **AC-PIPE-04 (Provenance Integrity)**: `build/windows/build-info.json` records matching executable SHA-256 hash, correct version (`v0.1.0`), and iteration `I01`.
- [ ] **AC-PIPE-05 (No Editor Dependency)**: The entire match can be launched and played to completion directly via `build/windows/Triumvirat.exe`.
- [ ] **AC-PIPE-06 (Product Owner Sign-Off)**: The Product Owner performs hands-on playtesting before final iteration approval.
