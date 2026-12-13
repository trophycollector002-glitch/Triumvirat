# Iteration I02 — Scope & Objectives: Four-Edge Tile Connectivity

## 1. Executive Summary

**Iteration I02** represents the second gameplay increment of **Triumvirat**, advancing the project from the single-tile baseline (`v0.1.0`) toward strategic board planning through **four-edge tile connectivity** (`v0.2.0`).

In accordance with the [Gameplay First](../../WORKFLOW.md#41-gameplay-first) principle, this iteration introduces the minimal viable topology rules—strictly matching cardinal edges across occupied boundaries—using a compact set of four selectable tile definitions (House and three fixed-orientation roads) and two physical edge types (`Grass` and `Road`).

---

## 2. Distinction of Scopes

To ensure rigorous focus and avoid scope creep, development distinguishes four clear boundaries:

### 2.1 Approved Target Game Design
The long-term game design consolidates decisions [D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition) through [D049](../../decisions.md#d049-ability-usage-frequency):
- **Six Physical Edge Types**: Grass, Farmland, Wall, Castle interior, Forest, and Road ([D033](../../decisions.md#d033-physical-tile-edges-and-tile-composition)).
- **Drafting & Reserve**: Turn-by-turn acquisition from three random offers entering a personal reserve of 6 tiles ([D037](../../decisions.md#d037-tile-acquisition-and-merchants), [D044](../../decisions.md#d044-extensible-reserve-capacity), [D045](../../decisions.md#d045-full-reserve-replacement)).
- **Conditional Anti-Blocking**: Guaranteed legal offer when reserve is unplaceable ([D039](../../decisions.md#d039-conditional-anti-blocking-guarantee)).
- **Provinces & Regional Rewards**: Partitioned board provinces with majority control and resource rewards ([D038](../../decisions.md#d038-provinces), [D042](../../decisions.md#d042-province-rewards)).
- **Three-Phase Turn Lifecycle**: 1. Acquisition; 2. Actions; 3. End-of-turn production & victory evaluation ([D046](../../decisions.md#d046-target-turn-lifecycle), [D047](../../decisions.md#d047-immediate-production-eligibility)).
- **Tile Abilities & Merchants**: Active abilities, specialized merchant drafting ([D040](../../decisions.md#d040-merchant-specialization), [D041](../../decisions.md#d041-tile-abilities), [D048](../../decisions.md#d048-ability-activation-delay), [D049](../../decisions.md#d049-ability-usage-frequency)).
- **Tri-Pillar Victory**: Economic, Military, and Religious paths ([D007](../../decisions.md#d007-three-victory-paths)).

### 2.2 Currently Implemented Baseline (`v0.1.0`)
Delivered and validated in Iteration `I01`:
- Two-player local hot-seat match on a 12 × 12 scrollable board.
- Symmetrical starting Houses at `(0, 5)` (Player 1) and `(11, 5)` (Player 2).
- Contiguous orthogonal territorial placement (single House tile definition).
- Start-of-turn gold collection (+1 gold per House per turn).
- Economic victory threshold at 20 gold.
- Native borderless fullscreen startup, vertical edge scrolling, and quit actions.
- Single building selection panel and restartable victory overlay.

### 2.3 I02 Implementation Scope
Implemented specifically in Iteration `I02` ([D050](../../decisions.md#d050-i02-edge-types)–[D053](../../decisions.md#d053-edge-incompatibility-feedback)):
- **Two Physical Edge Types**: `Grass` (`Herbe`) and `Road` (`Route`) ([D050](../../decisions.md#d050-i02-edge-types)).
- **Four Immutable Cardinal Edges**: North, East, South, West per tile definition ([D034](../../decisions.md#d034-strict-edge-matching), [D035](../../decisions.md#d035-fixed-orientation)).
- **Strict Edge Compatibility**: Contacting edges between adjacent occupied cells must match identically ([D034](../../decisions.md#d034-strict-edge-matching)).
- **All-Neighbor Verification**: Matching enforced against every orthogonally adjacent occupied cell, friendly or opponent ([D036](../../decisions.md#d036-compatibility-with-all-neighbors)).
- **Four Selectable Tile Definitions**: House, Straight Road, Road Curve, Road End ([D051](../../decisions.md#d051-i02-minimal-catalog)).
- **Three Production Road Assets**: Illustrated 128 × 128 RGBA pixel-art tiles matching the shared road-edge artwork contract.
- **Multiple Tile Selection UI**: Construction panel allows choosing between the four available definitions.
- **Incompatible Edge Feedback**: Visual red highlight along contacting mismatched edges during placement hover ([D053](../../decisions.md#d053-edge-incompatibility-feedback)).
- **Preserved Lifecycle**: Preserves I01 start-of-turn gold production, 1 free placement per turn, 20 gold victory, fullscreen startup, and controls.
- **Delivery**: Updated canonical standalone Windows executable (`build/windows/Triumvirat.exe`) at version `0.2.0`.

### 2.4 Prototype Harness vs. Target Mechanism
- **Temporary Unlimited Catalog**: In `I02`, players select freely from all four tile definitions without draft limits or gold costs ([D052](../../decisions.md#d052-road-production-and-costs)). This is an **explicit test harness** designed to validate topological placement without drafting friction.
- The target 3-offer random draft and 6-tile personal reserve will replace this harness in Iteration `I03`.

---

## 3. Explicit Exclusions for I02

The following mechanics and systems are strictly out of scope for I02:
- **No Tile Rotation**: All four cardinal edges remain permanently fixed ([D035](../../decisions.md#d035-fixed-orientation)).
- **No Random Offers or Drafting**: No 3-offer draw mechanism (deferred to I03).
- **No Personal Reserve**: No tile inventory or discard management (deferred to I03).
- **No Tile Costs or Purchases**: Placement remains free (0 cost) for all tiles in I02.
- **No Target Turn Lifecycle**: Production remains at start of turn (end-of-turn production deferred to I04).
- **No Tile Abilities or Merchants**: No interactive effects or specialized markets (deferred to I05).
- **No Additional Edge Types**: Farmland, Wall, Castle interior, and Forest are deferred.
- **No Additional Resources**: Military power and Faith remain deferred to I06.
- **No Provinces or Territorial Rewards**: Provinces remain deferred to I07.
- **No Opponent Tile Replacement**: Tile replacement remains deferred to I08.
- **No AI Opponents or Network Multiplayer**: Preserves local two-player hot-seat only.
- **No General UI Redesign**: Preserves the existing 3-zone Full HD layout.
