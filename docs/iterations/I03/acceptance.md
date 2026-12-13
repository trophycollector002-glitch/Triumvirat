# Iteration I03 — Acceptance Criteria: Standard Tile Acquisition & Personal Reserve

This document establishes the authoritative, measurable acceptance criteria for Iteration `I03` (`v0.3.0`). All criteria must be verified through automated tests, visual inspection, or playtesting before milestone completion.

I03-REL01 verification recorded **55 complete criteria of 55 (100 % verified)**. Product Owner playtest sign-off (AC-PIPE-14) is approved following hands-on validation of the Windows executable. Remote CI workflow (AC-PIPE-11) is verified on release run [#49136650100](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49136650100). Optional tile descriptions ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)) remove visually redundant topology text while preserving complete gameplay details.

---

## 1. Tile Acquisition & Proposal Generation Criteria

### 1.1 Initial State & Proposal Composition
- [x] **AC-ACQ-01 (Empty Initial Reserve)**: Both players begin the match with an empty personal reserve (0/6 slots). The starting House placed on the board during setup is not part of the reserve ([D054](../../decisions.md#d054-empty-initial-reserve)).
- [x] **AC-ACQ-02 (Three Distinct Proposals)**: Exactly three proposals are generated at the start of each acquisition phase. Proposals represent distinct tile definitions whenever the accessible catalog contains $\ge 3$ definitions ([D055](../../decisions.md#d055-distinct-acquisition-proposals)).
- [x] **AC-ACQ-03 (Uniform Sampling)**: Tile proposals are sampled uniformly without replacement from the accessible catalog ([D057](../../decisions.md#d057-uniform-acquisition-probabilities)).
- [x] **AC-ACQ-04 (Full Proposal Renewal)**: A fresh proposal set is generated at the beginning of each player's acquisition phase. Unselected proposals from previous turns are discarded and never carried over ([D056](../../decisions.md#d056-full-proposal-renewal)).
- [x] **AC-ACQ-05 (Proposal Stability)**: Proposals remain stable and identical throughout an unresolved acquisition phase; redrawing the UI, resizing the window, or canceling a replacement modal does not regenerate or reroll proposals.
- [x] **AC-ACQ-15 (Catalog Smaller than Proposal Count)**: When the accessible catalog contains fewer definitions than the requested proposal count, the proposal set returns all available definitions without duplication or crash.

### 1.2 Acquisition Resolution & Anti-Blocking
- [x] **AC-ACQ-06 (Successful Tile Acquisition)**: Activating a proposal's acquisition button when reserve space is available adds exactly one instance of that definition into the player's reserve and advances the turn to the action phase.
- [x] **AC-ACQ-07 (Explicit Acquisition Skip)**: Activating « `Passer l'acquisition` » advances the turn to the action phase without acquiring any tile or altering the personal reserve ([D058](../../decisions.md#d058-optional-acquisition-with-explicit-resolution)).
- [x] **AC-ACQ-08 (Single Acquisition Enforcement)**: A player cannot acquire more than one tile per turn. Submitting repeated or stale acquisition commands within the same turn is rejected.
- [x] **AC-ACQ-09 (Anti-Blocking: Empty Reserve)**: When a player's reserve is empty and $\ge 1$ legally placeable definition exists in the catalog, the proposals guaranteed contain $\ge 1$ placeable definition ([D039](../../decisions.md#d039-conditional-anti-blocking-guarantee)).
- [x] **AC-ACQ-10 (Anti-Blocking: Nonempty Unplaceable Reserve)**: When a player holds tiles in reserve but none can be legally placed on the board, proposals guaranteed contain $\ge 1$ legally placeable definition if one exists in the catalog.
- [x] **AC-ACQ-11 (Anti-Blocking: Full Unplaceable Reserve)**: When a player holds a full reserve (6/6) with no placeable tiles, proposals guaranteed contain $\ge 1$ legally placeable definition (acquirable via voluntary replacement).
- [x] **AC-ACQ-12 (Anti-Blocking Inactive When Reserve Placeable)**: When a player holds at least one tile in reserve that is currently legally placeable on the board, proposals are generated purely via uniform random sampling.
- [x] **AC-ACQ-13 (Anti-Blocking Catalog Exhaustion)**: If the current board state makes all catalog definitions unplaceable, proposals are generated without guarantee and the player can skip acquisition without deadlock.
- [x] **AC-ACQ-14 (Anti-Blocking Non-Coercion)**: The anti-blocking guarantee never forces the player to acquire or replace a tile; passing acquisition remains permitted.

---

## 2. Personal Reserve & Replacement Criteria

### 2.1 Reserve Representation & Capacity
- [x] **AC-RES-01 (Player Isolation)**: Player 1 and Player 2 possess separate, independent personal reserves. Actions by one player do not modify or expose the other player's reserve.
- [x] **AC-RES-02 (Default Reserve Capacity)**: The personal reserve has a default capacity of six slots ([D059](../../decisions.md#d059-fixed-reserve-slots)).
- [x] **AC-RES-03 (Configurable Capacity)**: Reserve capacity is governed by `MatchConfig.reserve_capacity` and can be configured in data.
- [x] **AC-RES-04 (Multiple Identical Instances)**: The personal reserve can hold multiple independent instances of the same tile definition across different slots.
- [x] **AC-RES-05 (Acquisition Blocked on Full Reserve)**: Standard acquisition into an open slot is rejected when all 6 slots are occupied.

### 2.2 Voluntary Replacement Workflow
- [x] **AC-RES-06 (Replacement Modal Trigger)**: Attempting to acquire a tile while holding a full reserve (6/6 slots) transitions to the dedicated replacement modal ([D064](../../decisions.md#d064-dedicated-reserve-replacement-modal)).
- [x] **AC-RES-07 (Replacement Cancellation)**: Canceling replacement returns to the acquisition state with original proposals unchanged without mutating the reserve.
- [x] **AC-RES-08 (Atomic Confirmed Replacement)**: Selecting an occupied slot and activating confirmation replaces the selected slot's definition with the newly acquired tile, closes the modal, and transitions to the action phase.
- [x] **AC-RES-09 (Zero Discard Compensation)**: Discarding a reserve tile during replacement grants zero gold or resources ([D045](../../decisions.md#d045-full-reserve-replacement), [D064](../../decisions.md#d064-dedicated-reserve-replacement-modal)).

---

## 3. Placement Integration & Turn Lifecycle Criteria

### 3.1 Direct Placement from Reserve
- [x] **AC-PLACE-01 (Phase Gating)**: Board placement commands submitted during the `ACQUISITION` phase are rejected.
- [x] **AC-PLACE-02 (Direct Placement Activation)**: Selecting an occupied reserve slot during the action phase activates placement mode if placement allowance remains $> 0$ ([D067](../../decisions.md#d067-immediate-placement-activation)).
- [x] **AC-PLACE-03 (Reserve Slot Switching)**: Selecting a different occupied reserve slot switches the active placement candidate without consuming allowance.
- [x] **AC-PLACE-04 (Topology Validation Preserved)**: Placement from reserve strictly enforces friendly territorial adjacency and 4-edge compatibility across all occupied neighbors ([D034](../../decisions.md#d034-strict-edge-matching), [D036](../../decisions.md#d036-compatibility-with-all-neighbors)).
- [x] **AC-PLACE-05 (Failed Placement Inventory Preservation)**: An invalid or cancelled placement attempt does not remove the tile from the reserve slot or consume placement allowance.
- [x] **AC-PLACE-06 (Atomic Successful Placement)**: Confirming placement on a legal cell places the tile on the board, removes the instance from that exact reserve slot, and consumes one placement allowance ([D067](../../decisions.md#d067-immediate-placement-activation)).
- [x] **AC-PLACE-07 (Reserve Consultation)**: When placement allowance is 0, selecting reserve slots displays tile details in the sidebar without activating placement mode or rendering board highlights ([D066](../../decisions.md#d066-reserve-consultation-after-placement)).
- [x] **AC-PLACE-08 (Removal of Open Catalog Bypass)**: Bypassing the personal reserve to place tiles directly from the catalog in production gameplay is eliminated.

### 3.2 Turn Lifecycle & Victory
- [x] **AC-PLACE-09 (Manual Turn End)**: Turn completion remains explicit via « `Terminer le tour` ».
- [x] **AC-PLACE-10 (Production Timing Preserved)**: Gold production executes at the start of each player's turn (+1 gold per House owned; roads produce 0). Houses placed during turn $T$ produce on turn $T+2$.
- [x] **AC-PLACE-11 (Victory Evaluation & Modal Suppression)**: Gold victory ($\ge 20$) is evaluated immediately following start-of-turn production. Reaching the threshold opens the victory modal directly and suppresses proposal generation.
- [x] **AC-PLACE-12 (Match Restart)**: Restarting the match resets both personal reserves to empty, restores starting Houses at `(0, 5)` and `(11, 5)`, resets gold balances to configured starting gold before production, executes Player 1's initial production (+1 gold for P1, 0 gold for P2 with default config), and enters Player 1's acquisition phase unless victory has occurred.
- [x] **AC-PLACE-13 (Stale and Inactive Player Protection)**: Placement and acquisition commands submitted with mismatched turn tokens, by inactive players, or reentrant calls are rejected.

---

## 4. User Interface & Ergonomics Criteria

### 4.1 Acquisition Modal
- [x] **AC-UI-07 (Modal Presentation)**: Central acquisition modal opens automatically upon entering the acquisition phase and displays three distinct proposal cards side-by-side ([D060](../../decisions.md#d060-modal-acquisition-interface)).
- [x] **AC-UI-08 (Complete Proposal Cards)**: Each proposal card displays localized name, 128 × 128 illustration, optional functional description ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)), production stats, cost (`Gratuit`), and real-time compatibility badge directly without tooltips ([D061](../../decisions.md#d061-complete-and-concise-tile-information)).
- [x] **AC-UI-09 (Dedicated Buttons)**: Each card has an explicit `Acquérir` button (or `Remplacer` if reserve full). Clicking the image or text does not acquire the tile ([D062](../../decisions.md#d062-individual-acquisition-buttons)).
- [x] **AC-UI-10 (Compatibility Indicator Accuracy)**: Proposal badge displays `Placement possible` if $\ge 1$ legal cell exists on the board, and `Placement actuellement impossible` if 0 legal cells exist ([D065](../../decisions.md#d065-current-placement-compatibility-indicator)).
- [x] **AC-UI-11 (Explicit Skip Button)**: A clearly visible `Passer l'acquisition` button is available at the bottom of the modal.
- [x] **AC-UI-12 (Modal Input Isolation)**: The acquisition and replacement modals consume all mouse clicks and keyboard shortcuts, preventing clicks from leaking to the board underneath.

### 4.2 Sidebar & Reserve Grid
- [x] **AC-UI-13 (Reserve Grid Layout)**: The sidebar displays a 2 × 3 grid of six reserve slots with an occupancy counter (e.g. `Réserve (3/6)`). Empty slots are visually distinct from occupied slots ([D059](../../decisions.md#d059-fixed-reserve-slots)).
- [x] **AC-UI-14 (Tile Details & Redundant Button Removal)**: Selecting a reserve slot displays enlarged illustration, localized name, production, cost, and optional functional description in the sidebar ([D068](../../decisions.md#d068-optional-functional-tile-descriptions)). The redundant `Construire` toggle button is removed ([D067](../../decisions.md#d067-immediate-placement-activation)).
- [x] **AC-UI-15 (Full HD Layout Integrity)**: The interface renders at 1920 × 1080 without element overlap, clipping, or text truncation. Both modals and reserve interface inspected in French and English.

---

## 5. Internationalization Criteria ([D063](../../decisions.md#d063-game-internationalization))

- [x] **AC-I18N-01 (Native Godot Localization)**: Translations are loaded and managed via Godot's native `TranslationServer` using CSV/translation resources.
- [x] **AC-I18N-02 (French and English Support)**: Complete French (`fr`) and English (`en`) translations are provided for all newly introduced UI labels, buttons, and status messages.
- [x] **AC-I18N-03 (Localized Tile Metadata)**: Tile names (`Maison` / `House`, `Route droite` / `Straight Road`, etc.) and descriptions translate dynamically according to the active locale.
- [x] **AC-I18N-04 (Fallback & Integrity)**: Default locale is French (`fr`) with English (`en`) fallback. No untranslated translation keys or placeholder tokens appear in the user interface.

---

## 6. Pipeline & Iteration Delivery Criteria

- [x] **AC-PIPE-10 (Unified Automated Validation)**: `tools/validation/validate.ps1 -RequireAll` passes completely with exit code 0.
- [x] **AC-PIPE-11 (Remote CI Workflow)**: GitHub Actions validation workflow passes on the resulting release revision ([Run #49136650100](https://github.com/trophycollector002-glitch/Triumvirat/actions/runs/49136650100)).
- [x] **AC-PIPE-12 (Standalone Windows Executable v0.3.0)**: `tools/build/build_windows.ps1` produces a standalone executable at `build/windows/Triumvirat.exe` with verified provenance manifest recording version `0.3.0`.
- [x] **AC-PIPE-13 (End-to-End Playable Match)**: A complete two-player match is playable from acquisition through victory and restart via the standalone executable.
- [x] **AC-PIPE-14 (Product Owner Sign-Off)**: Product Owner performs hands-on playtest on the standalone executable and approves milestone closure.
