# I06 — Tri-Pillar Victory Paths: Functional Specification

## 1. Resources and Victory Thresholds
The game tracks three independent, accumulable integer resources per player:
1. **Gold**: Used for commercial purchases and construction costs.
2. **Military power**: Progresses toward the Military victory threshold. (Future iterations: destruction mechanics).
3. **Faith**: Progresses toward the Religious victory threshold. (Future iterations: conversion mechanics).

Starting balances default to 0 for all three resources.
Each resource has an independent configurable victory threshold, which defaults to 100 for I06.
When a resource is spent (for construction), its balance decreases, actively setting back its victory progress.

## 2. Expanded Production Catalog
The catalog expands from 9 to 11 definitions.
Both new definitions (`barracks` and `church`) are unconditional producers with fixed orientation 0 and 4 `Grass` edges. They do not require a road connection.

| Definition | Merchant Price | Construction Cost | Production |
|---|---:|---:|---|
| `barracks` | 2 gold | 3 gold | +2 military power / turn |
| `church` | 2 gold | 3 gold | +2 faith / turn |

Existing tiles (`house`, `straight_road`, `road_curve`, `road_end`, `trading_post`, `bank`, `general_market`, `materials_merchant`, `merchants_guild`) retain their exact I05 properties, costs, and production.

## 3. Commercial Catalogs and Drafting
- **Standard Free Draft**: Uniform random sampling draws from all 11 definitions.
- **General Market**: Offers drawn from all 11 definitions.
- **Materials Merchant**: Offers drawn from the 3 road definitions (unchanged).
- **Merchants Guild**: Offers drawn from `house`, `trading_post`, `bank` (unchanged).
Merchant purchases remain strictly denominated in gold.

## 4. Multi-Resource Costs and Production
Construction costs may require multiple resources simultaneously. Validation and deduction are atomic: the placement is rejected entirely if *any* required resource balance is insufficient.
Only non-zero resource costs and productions are displayed to the user.

## 5. End-of-Turn Resolution and Victory
The authoritative resolution sequence is unchanged:
1. Process ordinary tile production in ascending placement order.
2. Process due bank interest (gold only) in ascending placement order.
3. Evaluate all three victory conditions.

A player wins if at least one resource balance meets or exceeds its configured threshold. All seven non-empty combinations of victory paths (e.g. Economic and Military) are supported simultaneously without arbitrary priority.

## 6. HUD and Feedback Presentation
- **Player HUD**: Displays three horizontal resource trackers (Gold, Military, Faith) per player. Each displays its specific icon, current balance, threshold, and animated forecast progress.
- **Visual Identity**:
  - Gold: Golden color, coin icon.
  - Military power: Red color, crossed-swords icon.
  - Faith: Purple color, religious icon.
- **Spending & Production Feedback**: Floating integer pops use the color and icon of the corresponding resource.
- **Victory Presentation**: A shared victory component honors the specific pillar(s) achieved using distinct, composable visual themes.

## 7. Adaptive Production Cascade (D143)
To ensure rapid, responsive turn resolution on developed territories, production pops are scheduled as an overlapping cascade:
- **Ordinary Wave**: Start interval reduces adaptively as record count increases (0.6–1.0s for 1–5 records, 1.0–1.4s for 6–15 records, 1.4–1.8s for 16–30 records, max 1.8s for >30 records). Multiple pops remain visible simultaneously.
- **Bank Wave**: Due Bank interest presents as a second wave immediately following ordinary production, bounded to a maximum complete presentation duration of 2.5 seconds at normal animation scale.
- **Monotonic Counters**: Displayed resource balances increment monotonically through single-writer tweens per resource, remaining strictly synchronized with progress bars and never exceeding final authoritative values.
