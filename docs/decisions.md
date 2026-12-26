# Architectural and Game Design Decisions

This document is the canonical register of approved decisions for **Triumvirat**. All contributors and AI agents must adhere to these decisions unless formally superseded by a subsequent approved decision.

---

## Decision Index

| ID | Topic | Decision Summary | Status |
| :--- | :--- | :--- | :--- |
| `D001` | Project Identity | Game is named *Triumvirat*, an original turn-based medieval tile-placement strategy game | Approved |
| `D002` | Turn-Based Strategy | Gameplay follows a strictly turn-based structure | Approved |
| `D003` | Shared Board | Players compete on a shared common grid rather than separate boards | Approved |
| `D004` | Square Grid Geometry | The game board uses a square grid cell system | Approved |
| `D005` | Territorial Expansion | Placed tiles must be adjacent and connected to player-owned territory | Approved |
| `D006` | Tile-Edge Compatibility | Tile placement validity is governed by 4 independent edge compatibility rules | Approved |
| `D007` | Three Victory Paths | Players pursue three strategic paths to victory: Economic, Military, Religious | Approved |
| `D008` | Engine and Language | Project is built using Godot 4.x with Typed GDScript | Approved |
| `D009` | Pure 2D Rendering | Rendering is executed exclusively through Godot's 2D engine pipeline | Approved |
| `D010` | Top-Down Perspective | Board presentation is a fixed top-down orthographic perspective | Approved |
| `D011` | Medieval Pixel Art | Visual identity is stylized medieval pixel art | Approved |
| `D012` | Fully Illustrated Tiles | Tiles are fully illustrated thematic scenes rather than abstract icons | Approved |
| `D013` | AI-Generated Assets | Predefined AI illustration generation is the primary production method for art assets | Approved |
| `D014` | Technical Asset Tooling | Python and Pillow provide deterministic asset validation and technical corrections | Approved |
| `D015` | Gameplay First Principle | Playable functionality and observable gameplay progress take priority over speculative architecture | Approved |
| `D016` | Artistic Consistency | Visual coherence and readability are enforced from early prototypes via representative board testing | Approved |
| `D017` | Iterative Playable Releases | Every gameplay iteration must deliver a complete playable release (I00 being the sole technical exception) | Approved |
| `D018` | Shared AI Workflow | Codex and Gemini CLI act as interchangeable development agents operating on explicit prompts | Approved |
| `D019` | GitHub as Source of Truth | GitHub repository is the sole persistent and authoritative reference for code, assets, and specs | Approved |
| `D020` | Context and Token Efficiency | AI workflows must optimize context consumption without compromising engineering rigor | Approved |
| `D021` | Full HD Reference Resolution | Single logical design resolution of 1920 × 1080 (16:9) for all screens, UI, and compositions | Approved |
| `D022` | Permanent Playtest Executable | Standalone Windows executable at `build/windows/Triumvirat.exe` delivered with every iteration | Approved |
| `D023` | Board Dimensions and Navigation | 12 × 12 square board (144 cells), bounded edge-scrolling camera, independent UI | Approved |
| `D024` | Empty Initial Board | Board starts empty except for initial player-owned tiles; no obstacles or terrain modifiers | Approved |
| `D025` | Single Initial Tile Type | Exactly one building type in I01: House (`Maison`), produces gold, reused across match | Approved |
| `D026` | Initial Player Positions | 2 players, symmetrical starting positions at (0, 5) and (11, 5), distinct ownership colors | Approved |
| `D027` | Placement Allowance and Adjacency | Max 1 free House placement per turn; strictly requires orthogonal adjacency to owned tile | Approved |
| `D028` | Start-of-Turn Resource Production | Active player's owned Houses produce gold at turn start; newly placed Houses produce next turn | Approved |
| `D029` | Initial Resource Economy and Victory | Single resource (gold), 1 gold/House/turn, immediate victory upon reaching or exceeding 20 gold | Approved |
| `D030` | Tile Placement Interaction | House selection, valid cell highlighting, preview following cursor, left-click confirm, cancel | Approved |
| `D031` | Manual Turn Completion | Explicit turn ending via "Terminer le tour"; resets placement allowance and triggers production | Approved |
| `D032` | Initial Gameplay Interface | 1920 × 1080 layout with top HUD, main viewport, and right-hand construction/action panel | Approved |
| `D033` | Physical Tile Edges and Composition | Target game supports 6 edge types (Grass, Farmland, Wall, Castle interior, Forest, Road); tiles combine terrain, buildings, characters | Approved |
| `D034` | Strict Edge Matching | Adjacent occupied tile edges must have identical types across contacting boundaries | Approved |
| `D035` | Fixed Orientation | Historical rule for I02–I03 | Superseded by D102 |
| `D036` | Compatibility with All Neighbors | Edge compatibility enforced against all orthogonally adjacent occupied tiles (friendly & enemy); empty cells and boundaries impose no constraint | Approved |
| `D037` | Tile Acquisition and Merchants | 3 random tile offers per turn, acquire at most 1 (free or gold); personal reserve; merchants provide additional drafting choices | Approved |
| `D038` | Provinces | Board partitioned into provinces; province controlled when full and owned majority; special tiles may replace enemy tiles | Approved |
| `D039` | Conditional Anti-Blocking Guarantee | If reserve has no legal tile, guaranteed >=1 legal affordable offer if available in catalog; prevents random deadlocks | Approved |
| `D040` | Merchant Specialization | Merchants may specialize in thematic sub-catalogs (forest, farmland, etc.) | Approved |
| `D041` | Tile Abilities | Decouple physical connectivity, placement rules, resource gains, and activatable abilities; no speculative framework | Approved |
| `D042` | Province Rewards | Each province grants distinct resource reward (gold, military power, faith) upon control | Approved |
| `D043` | Extensible Placement Allowance | Default allowance is 1 tile/turn; extensible by future abilities; only successful placement consumes allowance | Approved |
| `D044` | Extensible Reserve Capacity | Personal reserve capacity configurable (initially 6 tiles); extensible by future abilities | Approved |
| `D045` | Full Reserve Replacement | Player may voluntarily discard a reserve tile when acquiring with a full reserve; no compensation; cancellation preserves reserve | Approved |
| `D046` | Target Turn Lifecycle | 3-phase turn: 1. Acquisition; 2. Actions (placement/abilities); 3. End-turn production, effects, victory (deferred beyond I02) | Approved |
| `D047` | Immediate Production Eligibility | Placed tiles produce at end of same turn in target lifecycle; evaluates board state at resolution (deferred beyond I02) | Approved |
| `D048` | Ability Activation Delay | Abilities available immediately upon placement by default; individual definitions may specify delay | Approved |
| `D049` | Ability Usage Frequency | Each ability defines usage cadence; default 1 activation per owner turn | Approved |
| `D050` | I02 Edge Types | Iteration I02 implements exactly 2 edge types: Grass and Road; others deferred | Approved |
| `D051` | I02 Minimal Catalog | Exactly 4 selectable tile definitions in I02: House, Straight Road, Road Curve, Road End; fixed orientation; 3 new road assets | Approved |
| `D052` | Road Production and Costs | House produces +1 gold; all 3 roads produce 0 resources; placement cost is 0 (free) for all 4 tiles in I02 | Approved |
| `D053` | Edge Incompatibility Feedback | Hovering displays red highlights on contacting mismatched edges; empty neighbors not highlighted; consumes authoritative domain diagnostics | Approved |
| `D054` | Empty Initial Reserve | Each player starts with an empty personal reserve; starting House remains on board; first acquisition in turn 1 | Approved |
| `D055` | Distinct Acquisition Proposals | The 3 proposals must represent distinct tile definitions whenever catalog has >= 3 eligible definitions | Approved |
| `D056` | Full Proposal Renewal | New proposal set generated each acquisition phase; unselected proposals discarded; no locking or carryover | Approved |
| `D057` | Uniform Acquisition Probabilities | Uniform random sampling without replacement within proposal set; anti-blocking may alter selection; no rarities | Approved |
| `D058` | Optional Acquisition with Explicit Resolution | Player resolves acquisition phase before action phase: acquire 1, replace 1 if full, or explicit skip | Approved |
| `D059` | Fixed Reserve Slots | Default reserve capacity is 6 slots (2 rows of 3); independent selection; configurable capacity; no drag & drop | Approved |
| `D060` | Modal Acquisition Interface | Central modal presents 3 proposals and blocks board/turn actions until resolved; right panel remains for reserve and actions | Approved |
| `D061` | Complete and Concise Tile Information | Cards display complete gameplay info directly: localized name, illustration, production, cost, compatibility; no tooltips | Approved |
| `D062` | Individual Acquisition Buttons | Each proposal has its own acquisition button; immediate acquisition if space permits; enters replacement if full | Approved |
| `D063` | Game Internationalization | Multi-language support (French and English); native Godot TranslationServer; translatable text/keys; English fallback | Approved |
| `D064` | Dedicated Reserve Replacement Modal | Dedicated modal for full reserve replacement: proposed tile, 6 reserve tiles, confirm, cancel; atomic and voluntary | Approved |
| `D065` | Current Placement Compatibility Indicator | Proposals display whether >= 1 legal placement exists; reuses authoritative domain placement rules; read-only | Approved |
| `D066` | Reserve Consultation After Placement | Remaining reserve tiles remain selectable for info consultation after allowance is consumed; no illegal placement | Approved |
| `D067` | Immediate Placement Activation | Selecting occupied reserve slot activates placement mode directly if allowance remains; remove redundant Build button | Approved |
| `D068` | Optional Functional Tile Descriptions | Tile descriptions are optional; reserved for non-obvious gameplay rules; visually redundant information omitted | Approved |
| `D069` | Tile Rarity | Five rarity tiers (Common to Legendary) planned for future drafting; configurable probabilities deferred to I09+ | Approved |
| `D070` | Free Drawing and Paid Placement | Standard tile drawing is free; gold spent only upon placing paid tiles; player-facing terminology is Pioche/Draw | Approved |
| `D071` | Passive Artifacts | Passive artifacts modify camp characteristics and rules (reserve capacity, starting gold); target v1.0 MVP | Approved |
| `D072` | Persistent Experience and Unlocks | Match experience unlocks tile definitions and artifacts persistently; deferred progression mechanics | Approved |
| `D073` | Progressive Campaign | Structured campaign facing escalating difficulty is a core game mode; progression via unlocks | Approved |
| `D074` | Complete MVP and Release Strategy | v1.0 is polished complete MVP of target mechanics; post-release minor versions (v1.1+) deliver extra content | Approved |
| `D075` | Starting Gold | Default starting gold is 0 per player; configurable; no production before first draw | Approved |
| `D076` | Drawing Independent of Affordability | All accessible definitions remain eligible for standard draw regardless of cost or current gold | Approved |
| `D077` | Configurable Base Construction Cost | Nonnegative base construction cost per definition; direct placement cost; no separate draw cost | Approved |
| `D078` | I04 Economic Catalog | Exactly 6 definitions: House (cost 0, +1 gold/turn), 3 Roads (cost 0, none), Trading Post (cost 4, +3 gold conditional), Bank (cost 8, 5% interest every 3 turns) | Approved |
| `D079` | Individual Periodic Production Cycles | Periodic producers track own progress; placement turn is turn 1; advances only on owner end-of-turn | Approved |
| `D080` | Interest Calculation Base | Ordinary production resolves before interest; interest calculated from post-ordinary treasury | Approved |
| `D081` | Multiplicative Interest and Placement Order | Multiple Banks resolve oldest-to-newest placement order; compounding treasury | Approved |
| `D082` | Integer Resources and Rounding | Resources are integers; interest rounded half-up to nearest integer; deterministic integer arithmetic | Approved |
| `D083` | Resource Production Feedback | Identifiable visual feedback for source and integer amount of resource gains | Approved |
| `D084` | Configurable Victory Threshold | Default I04 economic victory threshold is 100 gold; configurable per match | Approved |
| `D085` | Production Pop and Fade Out | Productive tiles display positive integer gain with short pop and fade-out animation | Approved |
| `D086` | Animated End-of-Turn Resolution | Visible bounded production sequence; progressive treasury counter; domain determines outcome independently | Approved |
| `D087` | Unaffordable Reserve Tile Consultation | Unaffordable reserve tiles remain inspectable (red cost text); no placement mode activated; domain enforces cost | Approved |
| `D088` | Connectivity Independent of Building Category | Connectivity defined per definition; Trading Post: South=Road, others Grass; Bank: all 4 Grass | Approved |
| `D089` | Definition-Specific Production Conditions | Production conditions belong to definitions; Trading Post generates +3 gold only when South road is connected | Approved |
| `D090` | Configurable Neighbor Ownership | Production conditions specify neighbor ownership (OWN, OPPONENT, ANY); Trading Post uses ANY | Approved |
| `D091` | Board State Visualization and Inspection | Inactive tiles visually desaturated; periodic producers display cycle square steps; clicking board tile inspects it | Approved |
| `D092` | Sidebar Tile Inspection | Placed tiles inspected in sidebar info area below reserve; displays stats, condition and periodic progress | Approved |
| `D093` | Chronological Resolution by Category | End-of-turn resolution: 1. Ordinary production (oldest first), 2. Interest (oldest first), 3. Victory check | Approved |
| `D094` | Read-Only Interaction During Resolution | Camera and board inspection available during resolution; mutations blocked; no premature next draw | Approved |
| `D095` | Conditional Periodic Cycle Suspension | Future effects with unsatisfied conditions pause cycle; progress preserved; deferred implementation | Approved |
| `D096` | Predicted End-of-Turn Production | HUD displays predicted gold income (e.g. `42 / 100 (+9)`); distinct victory progress bar extension; read-only | Approved |
| `D097` | Construction Spending Feedback | Paid construction displays negative integer resource pop and fade out; progressive treasury deduction | Approved |
| `D098` | Construction Cost in Draw Cards | Draw cards display construction cost; red text if unaffordable; choose action remains enabled | Approved |
| `D099` | Remove Anti-Blocking Guarantee | Supersedes D039; standard drawing is uniform random sampling without replacement; no anti-blocking adjustment | Approved |
| `D100` | Discard Only Through Full-Reserve Replacement | Discarding only permitted via full-reserve replacement during draw; no standalone discard or resale | Approved |
| `D101` | Continue When Territorially Blocked | Inability to place tiles is not a defeat condition; players continue drawing, reserving, producing | Approved |
| `D102` | Selective Pre-Placement Rotation | Free rotation authorized by definition; I04 roads only | Approved |
| `D103` | Rotation Controls | Sidebar buttons and R / Shift+R | Approved |
| `D104` | Mouse Wheel Rotation | Wheel turns active road previews on the board | Approved |
| `D105` | Current Orientation Placement Highlights | Only the current orientation determines construction feedback | Approved |
| `D106` | Temporary Selection Orientation | Starts at zero; only placed instances retain final orientation | Approved |
| `D107` | Draw Compatibility Across Orientations | Read-only geometry across allowed orientations; uniform draw | Approved |
| `D108` | Explicit Placement Restriction Feedback | Selected reserve tile displays prioritized explanation when unplaceable (insufficient gold, quota, orientation) | Approved |
| `D109` | Distinct Merchant Purchase Prices | Each tile definition has a configurable purchase price distinct from placement cost (Q01) | Approved |
| `D110` | Per-Instance Turn-Based Offer Renewal | Each merchant instance receives fresh offers at start of owner turn; stable across modal actions (Q02) | Approved |
| `D111` | Merchant Purchase Allowance | Exactly 1 successful purchase per merchant instance per owner turn; independent allowances (Q03) | Approved |
| `D112` | Full-Reserve Replacement During Merchant Purchase | Purchasing with full reserve allows atomic replacement of chosen slot; extends D100 into ACTIONS phase (Q04) | Approved |
| `D113` | Immediate Availability Upon Construction | Newly built merchants immediately generate offers and are usable if connected; placement allowance independent (Q05) | Approved |
| `D114` | Three Merchant Archetypes & Declarative Catalogs | General Market (all 9), Materials Merchant (3 roads), Merchants Guild (House, Post, Bank) (Q06) | Approved |
| `D115` | Merchant Acquisition Channels | All 3 merchants accessible via free draw; General Market also sells all 3 merchant definitions (Q07) | Approved |
| `D116` | Road Connection Requirement for Commercial Abilities | Merchants constructible without roads; abilities inactive and tile desaturated until road-connected (Q08) | Approved |
| `D117` | Owner-Independent Connection & Exclusive Usage | Compatible adjacent road may belong to any player; ability usable only by merchant owner during ACTIONS (Q09) | Approved |
| `D118` | Fixed Merchant Edge Topologies | Canonical N/E/S/W edges: Market (G,G,R,G), Materials (R,G,R,G), Guild (G,R,R,R) (Q10) | Approved |
| `D119` | Activation via Any Candidate Connected Road Edge | At least one valid road connection activates merchant; multiple connections grant no extra bonus (Q11) | Approved |
| `D120` | Fixed Orientation for Merchants | All 3 merchants have fixed orientation 0; no merchant rotation or extra orientation textures (Q12) | Approved |
| `D121` | Decoupled Passive Production & Abilities | Market: 0g, Materials: 0g, Guild: +2g when connected (0g disconnected); follows normal production pipeline (Q13, Q14) | Approved |
| `D122` | Merchant Construction Costs | General Market: 4g, Materials Merchant: 3g, Merchants Guild: 6g (Q15) | Approved |
| `D123` | Production Catalog Purchase Prices | Integer purchase prices: Roads 1g, House/Post/Market/Materials 2g, Bank/Guild 3g; construction costs unchanged (Q16) | Approved |
| `D124` | Merchant Inspection & Commercial Modal Flow | Merchant interaction triggered via board inspection; separate purchase/construction costs and explicit restrictions (Q17) | Approved |
| `D125` | Permanent Compact Board Ability Indicator | 3-state compact pip: Green (available), Gray (used this turn), Amber (disconnected/inactive) (Q18) | Approved |
| `D126` | Uniform Random Offer Sampling Without Replacement | Uniform sampling up to 3 distinct offers from merchant catalog; independent of gold/placement (Q19) | Approved |
| `D127` | Scope Limitation for Iteration I05 | Exactly 3 merchants, 9-definition catalog, no extra currencies/rarity/rotation/allowance perks (Q20) | Approved |
| `D128` | Historical Decision Reconciliation for I05 | Harmonizes D037, D040, D041, D048, D049, D070, D099, D100, and D102 with I05 mechanics | Approved |
| `D129` | Three Accumulated and Spendable Resources | Introduces independent integer resources: Gold, Military power, and Faith | Approved |
| `D130` | Configurable Victory Thresholds | Independent configurable thresholds for each resource (default: 100 for all three) | Approved |
| `D131` | Multiple Simultaneous Victory Paths | Victory evaluated at end of turn; supports all combinations of paths without arbitrary priority | Approved |
| `D132` | Minimal Catalog Extension | Adds exactly 2 definitions (Barracks, Church) bringing catalog to 11 definitions | Approved |
| `D133` | Initial Costs and Production for New Tiles | Barracks (cost 3g, +2 military), Church (cost 3g, +2 faith); eligible for immediate production | Approved |
| `D134` | Unconditional Production and Tile Topology | 4 Grass edges, fixed orientation 0, no road connection required | Approved |
| `D135` | Draft and Merchant Catalog Integration | Added to standard free draft and General Market; other catalogs unchanged | Approved |
| `D136` | Merchant Purchase Prices | Purchase price of 2 gold for both Barracks and Church; independent of construction costs | Approved |
| `D137` | Three-Resource HUD | Horizontal display with distinct icon, balance, threshold, and forecast progress per resource | Approved |
| `D138` | End-of-Turn Production Ordering | Preserves chronological ordinary production, then bank interest, then victory evaluation | Approved |
| `D139` | Resource Identity and Feedback | Gold (golden, coin), Military (red, swords), Faith (purple, religious icon); consistent pop animations | Approved |
| `D140` | Multi-Resource Costs and Production | Authorizes mixed costs and production; non-zero entries displayed; atomic deductions; typed resource representation | Approved |
| `D141` | Gold-Only Merchant Purchases | Merchant transactions remain strictly in gold; standard draft remains free | Approved |
| `D142` | Personalized Victory Presentation | Distinctive presentation per strategic pillar, composable for simultaneous victories | Approved |
| `D143` | Adaptive Production Presentation | Overlapping cascade for ordinary production, followed by Bank interest wave; monotonic single-writer counter tweens; total duration <= 2.5s | Approved |
| `D144` | Province Topology | Board partitioned into irregular, orthogonally connected provinces; every cell belongs to exactly one province | Approved |
| `D145` | Predefined Map Partition | Predefined declarative province layout tied to the map; one reference map for I07; procedural generation out of scope | Approved |
| `D146` | Variable Province Sizes | Small, medium, and large provinces providing varied strategic objectives, completion difficulties, and reward opportunities | Approved |
| `D147` | Recurring Provincial Rewards | Productive provinces generate recurring Gold, Military, and/or Faith rewards at controller end-of-turn; no one-time conquest bonus | Approved |
| `D148` | Individually Configurable Rewards | Declarative per-province reward definition based on size, location, and difficulty; no runtime size formula | Approved |
| `D149` | Specialized and Mixed Provinces | Provinces may produce a single resource or mixed combinations of Gold, Military, and Faith | Approved |
| `D150` | Absolute-Majority Control | Immediate control when a player owns strictly > 50% of total province cells: floor(size / 2) + 1; ties remain neutral (supersedes D038 control rule) | Approved |
| `D151` | Production Activation | Controlled province becomes productive only when 100% of its cells are occupied (by any player); evaluated independently of control | Approved |
| `D152` | Production Resolution Order | End-turn sequence: building production -> provincial production -> bank interest -> victory check; provincial gold compounds bank interest | Approved |
| `D153` | Territorial Presentation | Continuous external borders around connected same-owner tiles; remove player-number squares; discreet province boundaries; controller tinting | Approved |
| `D154` | Two Board Visualization Modes | Campaign view (operational, full illustrations, construction) vs Province view (strategic, hidden illustrations, segmented occupation bars) | Approved |
| `D155` | Province Color Semantics | Province background color indicates controller (Blue=P1, Red=P2, Neutral); resource types represented via icons/accent colors | Approved |
| `D156` | Segmented Occupation Indicator | Compact segmented bar in province view showing P1, P2, empty counts, majority threshold, and ownership information | Approved |
| `D157` | Polished Production Activation Feedback | Cascading lift of actual tiles, coordinated contour accent, and recurring reward reveal (~1.6s) when a province becomes fully occupied and productive | Approved |
| `D158` | Recurring Provincial Production Feedback | Brief territorial illumination and centered floating gain pops during end-turn cascade; integrated into <= 2.5s budget | Approved |
| `D159` | Turn-Start Visualization Mode | Automatic return to campaign view at start of every player turn; view switching is presentation-only with zero gameplay mutation | Approved |
| `D160` | Reference Province Map | 12x12 board partitioned into exactly 12 provinces (4 small ~20 cells, 5 medium ~55 cells, 3 large ~69 cells); fair starting access from (0,5) and (11,5) | Approved |
| `D161` | Significant Provincial Rewards | Strategic incentive ranges: Small (2–3 units), Medium (4–7 units), Large (8–12 units); balanced with ordinary building production | Approved |
| `D162` | Military and Religious Confrontation | Military confrontation destroys opponent tiles; religious confrontation converts them without destruction; gold develops, military destroys, faith converts | Approved (Formalizes D038) |
| `D163` | Tile-Based Offensive Abilities | Offensive actions originate from active abilities on placed tiles (power, range, cost, targeting, cooldown); no global attack action | Approved |
| `D164` | Independent Intrinsic Resistances | Each tile definition has independent intrinsic military and religious resistance values | Approved (Nonpersistent model superseded by D184) |
| `D165` | Deterministic Confrontation | Offensive resolution is strictly deterministic without random hit chance, critical hits, or dice rolls | Approved (Binary model superseded by D184) |
| `D166` | Fixed Activation Cost | Configurable fixed activation cost per ability independent of target; military attacks cost military, religious attacks cost faith | Approved |
| `D167` | Configurable Cooldown | Cooldown tracked per tile instance and per offensive ability, measured in owner turns | Approved |
| `D168` | Initial Offensive Availability | Newly constructed offensive buildings cannot attack on construction turn; first activation available on next owner turn | Approved |
| `D169` | Configurable Range Geometry | Target design supports various geometries; I08 implements Manhattan diamond geometry exclusively | Approved |
| `D170` | Configurable Targeting Mode | Target design supports multi/area targeting; I08 implements single-target abilities exclusively | Approved |
| `D171` | Line of Sight | Target design allows line-of-sight rules; I08 offensive abilities do not require line of sight | Approved |
| `D172` | Independent Territories and Enclaves | Disconnected enclaves remain fully functional without capital or supply lines; frontier targeting restricted by D196 | Approved |
| `D173` | Starting House Vulnerability | Starting houses follow standard resistance and attack rules with no special immunity; loss does not eliminate if other tiles remain | Approved |
| `D174` | Territorial Elimination and Victory | Player losing last owned tile is immediately eliminated; last remaining player wins territorial victory (4th victory path, evaluated immediately) | Approved |
| `D175` | Conversion State Preservation | Converted tiles retain definition, coords, orientation, resistance, production/recovery progress; ownership transfers immediately; active abilities delayed to next turn | Approved |
| `D176` | Destruction and Cell Availability | Destroyed buildings are permanently removed; cell becomes neutral and empty immediately, reusable for construction in same turn | Approved |
| `D177` | Passive Defensive Abilities | Defensive buildings grant passive, automatic military and/or religious resistance to allied tiles in range without activation cost | Approved |
| `D178` | Additive Defensive Bonuses | All applicable defensive bonuses stack additively; military and religious bonuses calculated independently; recalculated immediately on mutation | Approved |
| `D179` | Configurable Self-Protection | Defensive abilities can be configured to protect their source tile; default is no self-protection; other allied defenses protect normally | Approved |
| `D180` | I08 Catalog Scope | Catalog expands from 11 to 13 tiles: Barracks and Church gain offensive abilities; adds Watchtower (military defense) and Monastery (religious defense) | Approved |
| `D181` | Initial Offensive Building Parameters | Barracks (pwr 2, rng 2, cost 5 mil, cd 2 turns); Church (pwr 2, rng 2, cost 8 faith, cd 3 turns); both Manhattan diamond single-target | Approved |
| `D182` | Initial Defensive Building Parameters | Watchtower (acq 3g, const 5g, +2 mil prot, rng 1); Monastery (acq 3g, const 5g, +2 rel prot, rng 1); both 4 Grass, fixed orientation, no self-prot | Approved |
| `D183` | Intrinsic Resistance Catalog | Authoritative military/religious resistances for all 13 tiles (Roads 1/1, House 1/1, Trading Post 1/2, Bank 2/2, Barracks 3/1, Church 1/3, etc.) | Approved |
| `D184` | Persistent Cumulative Confrontation Damage | Replaces binary resistance with persistent Physical Integrity and Religious Loyalty gauges; damage persists; 0 integrity = destruction, 0 loyalty = conversion | Approved (Supersedes D164/D165 nonpersistent models) |
| `D185` | Natural and Paid Recovery | Both gauges support configurable natural periodic recovery and on-demand paid recovery independently | Approved |
| `D186` | Recovery Resources | Physical repairs consume Gold; religious loyalty restoration consumes Faith | Approved |
| `D187` | Configurable Per-Point Recovery Costs | Initial recovery costs: 3 Gold per integrity point, 5 Faith per loyalty point; player chooses points to restore; immediate effect | Approved |
| `D188` | Paid Recovery Frequency | Paid recovery has no quota, no cooldown, does not consume construction allowance; can be used repeatedly as long as resources and damage permit | Approved |
| `D189` | Natural Recovery Parameters | Periodic recovery: Roads disabled; standard buildings +1 every 4 turns; Barracks/Watchtower +1 phys / 3 turns, +1 loy / 4 turns; Church/Monastery +1 phys / 4 turns, +1 loy / 3 turns | Approved |
| `D190` | Gauge Behavior When Protection Changes | Current gauge points preserved and clamped to new effective maximum; increasing max gives no free heal; reducing max never indirectly destroys/converts | Approved |
| `D191` | Gauge Behavior After Conversion | Current physical integrity preserved (clamped to new max); religious loyalty fully restored to new effective maximum; defenses recalculated | Approved |
| `D192` | Independent Natural Recovery Cycles | Recovery cycles tracked per instance and per gauge, starting at construction, progressing every owner turn; not reset by attacks or paid recovery | Approved |
| `D193` | Natural Recovery Timing | Natural recovery and offensive cooldowns processed at start of owner turn before drafting and actions; end-turn production ordering unchanged | Approved |
| `D194` | Owner-Turn Counting | Construction/activation turn T0 excluded; interval N due at T0 + N; converted offensive abilities available on new owner's next turn | Approved |
| `D195` | Independent Offensive Activation Allowances | No global offensive quota; each available offensive ability activates independently; does not consume construction allowance | Approved |
| `D196` | Territorial Frontier Targeting | Targets must be opponent-owned, in range/geometry, and orthogonally adjacent to >= 1 tile owned by attacking player | Approved |
| `D197` | Immediate Frontier Updates | Frontiers and target eligibility recalculated immediately after every board mutation (construction, destruction, conversion) | Approved |
| `D198` | Offensive Interaction Workflow | Initiated from placed-tile inspection panel -> contextual button -> board highlights -> hover preview -> click confirm -> Esc cancel; no global attack mode | Approved |
| `D199` | Detailed Deterministic Offensive Preview | Read-only preview of target's resistances, protection, current/expected gauges, points lost, cost, and outcome (damage, destruction, weakening, conversion) | Approved |
| `D200` | Hybrid Building-State Presentation | Intact illustrations preserved; discrete damage/weakening overlays; conditional red/violet gauges only when below max; compact protection indicators | Approved |
| `D201` | Full Functionality Until Destruction or Conversion | Damaged buildings retain 100% production, range, power, defense, merchant offers, and province control until destroyed or converted | Approved |
| `D202` | Expressive Reusable Confrontation Feedback | Generic animations for military impact/collapse and religious weakening/conversion (400-600ms nonterminal, 800-1200ms terminal); no forced camera shake; safe lifecycle cleanup | Approved |

---

## Detailed Decisions

### D001: Project Identity
- **Topic**: Game Concept & Title
- **Decision**: The project is named *Triumvirat*, an original turn-based medieval strategy game centered on tile placement and territorial control.
- **Status**: Approved
- **Rationale**: Establishes a distinct thematic identity focusing on three competing powers/pillars in a medieval realm.

### D002: Turn-Based Strategy
- **Topic**: Core Game Loop
- **Decision**: The game operates strictly as turn-based; players take alternating turns to execute actions.
- **Status**: Approved
- **Rationale**: Emphasizes tactical planning, deliberation, and board-game elegance over reaction time.

### D003: Shared Territorial Board
- **Topic**: Map Architecture
- **Decision**: All players place tiles on a single, shared game board.
- **Status**: Approved
- **Rationale**: Maximizes player interaction, territorial friction, border contention, and strategic blocking.

### D004: Square-Grid Geometry
- **Topic**: Grid Mathematics
- **Decision**: The game utilizes square grid cells rather than hexagonal or irregular meshes.
- **Status**: Approved
- **Rationale**: Provides clear orthogonal adjacency, predictable 4-edge alignment, and straightforward mathematical representation.

### D005: Territorial Expansion
- **Topic**: Tile Placement Rules
- **Decision**: Newly placed tiles must be adjacent and connected to at least one existing tile owned by the player.
- **Status**: Approved
- **Rationale**: Prevents arbitrary board scattering and enforces cohesive territorial growth and frontier defense.

### D006: Tile-Edge Compatibility
- **Topic**: Adjacency Mechanics
- **Decision**: Each tile defines four independent edges (N, E, S, W); placements must match or be compatible with adjoining edges.
- **Status**: Approved
- **Rationale**: Introduces spatial puzzles and strategic constraints reminiscent of classic tile-placement tabletop games.

### D007: Three Victory Paths
- **Topic**: Win Conditions
- **Decision**: Victory is achieved by reaching a predefined target along one of three paths: Economic, Military, or Religious.
- **Status**: Approved
- **Rationale**: Supports diverse playstyles and counter-strategies, preventing one-dimensional dominant tactics.

### D008: Godot Engine and GDScript
- **Topic**: Technology Stack
- **Decision**: Godot 4.x with Typed GDScript is the game engine and scripting environment.
- **Status**: Approved
- **Rationale**: Fast iteration, robust native 2D features, excellent headless testing capabilities, and clean version control integration.

### D009: Pure 2D Rendering
- **Topic**: Rendering Pipeline
- **Decision**: The project uses Godot's dedicated 2D canvas pipeline, avoiding 3D-in-2D techniques.
- **Status**: Approved
- **Rationale**: Ensures pixel-perfect alignment, minimal rendering overhead, and crisp texture sampling.

### D010: Top-Down Perspective
- **Topic**: Camera & Viewpoint
- **Decision**: The board camera uses a fixed top-down orthographic view.
- **Status**: Approved
- **Rationale**: Guarantees unobstructed visibility across all tiles, borders, and ownership indicators.

### D011: Medieval Pixel Art
- **Topic**: Art Style
- **Decision**: The visual art style is cohesive medieval pixel art.
- **Status**: Approved
- **Rationale**: Balances nostalgic aesthetic appeal, readability, and compatibility with grid-based strategic board games.

### D012: Fully Illustrated Tiles
- **Topic**: Tile Visual Representation
- **Decision**: Each tile features a full thematic illustration depicting landscape, buildings, or roads.
- **Status**: Approved
- **Rationale**: Creates an emergent, beautiful medieval landscape as the board fills during play.

### D013: AI-Generated Graphical Assets
- **Topic**: Asset Production
- **Decision**: Predefined AI-generated illustrations serve as the primary source for visual assets.
- **Status**: Approved
- **Rationale**: Enables rapid asset creation tailored to specific thematic prompts and visual styles.

### D014: Automated Technical Asset Verification
- **Topic**: Asset Validation Pipeline
- **Decision**: Python and Pillow scripts are utilized for automated verification of dimensions, alpha channels, and borders.
- **Status**: Approved
- **Rationale**: Prevents asset defects, inconsistent scales, or bad alpha blending from reaching the game engine.

### D015: Gameplay First Principle
- **Topic**: Development Methodology
- **Decision**: Playable mechanics, observable gameplay increments, and strategic depth take absolute precedence over premature graphical or ergonomic polish. Usability defects impeding gameplay testing are fixed immediately; nonessential polish is deferred to a dedicated high-end polish phase once core systems stabilize, preserving long-term AAA ambition without compromising engineering quality. See [WORKFLOW.md#41-gameplay-first](../WORKFLOW.md#41-gameplay-first).
- **Status**: Approved
- **Rationale**: Avoids premature, lengthy aesthetic iteration loops on volatile early mechanics while ensuring empirical playability and rock-solid architectural foundations.

### D016: Artistic Consistency Principle
- **Topic**: Visual Production Philosophy
- **Decision**: Art assets must maintain cohesion from early iterations, validated in representative board mockups with limited iteration loops.
- **Status**: Approved
- **Rationale**: Prevents visual disparity across tiles while keeping art production budgets and cycles controlled.

### D017: Iterative Playable Releases
- **Topic**: Delivery Cadence
- **Decision**: Every gameplay iteration produces a playable standalone build for owner playtesting. Iteration I00 is the sole technical exception.
- **Status**: Approved
- **Rationale**: Anchors development around tangible player feedback and empirical verification.

### D018: Shared AI Workflow
- **Topic**: Agent Engineering
- **Decision**: Codex and Gemini CLI are configured as interchangeable agents adhering to common instructions in [AGENTS.md](../AGENTS.md).
- **Status**: Approved
- **Rationale**: Ensures resilience, flexibility, and consistency across development sessions and toolchains.

### D019: GitHub as Authoritative Reference
- **Topic**: Knowledge Architecture
- **Decision**: The GitHub repository is the sole persistent and authoritative source of truth.
- **Status**: Approved
- **Rationale**: Prevents desynchronization across separate conversation sessions, models, and contributors.

### D020: Context and Token Efficiency
- **Topic**: AI Operational Discipline
- **Decision**: AI agents must adhere to strict context management rules (targeted searches, compact summaries, no speculative scans).
- **Status**: Approved
- **Rationale**: Minimizes context window bloat, reduces inference costs, and maintains high reasoning performance.

### D021: Single Full HD Reference Resolution
- **Topic**: Screen & Logical Coordinate Space
- **Decision**: Triumvirat uses a unique, fixed logical reference resolution of 1920 × 1080 pixels (16:9 aspect ratio). All gameplay views, boards, UI elements, HUD, and menus are authored against this coordinate system. Display adaptation and window resizing scale the composition while preserving aspect ratio (`canvas_items` / `keep`). Native asset dimensions (e.g. 128 × 128 tile targets) remain independent of the reference display coordinate space.
- **Status**: Approved
- **Rationale**: Eliminates layout ambiguity, prevents multi-resolution UI fragmentation, and establishes an authoritative authoring baseline.

### D022: Permanent Windows Playtest Executable
- **Topic**: Playtest Delivery & Build Artifacts
- **Decision**: Every completed iteration, including technical initialization iteration I00, must deliver an updated standalone Windows executable at `build/windows/Triumvirat.exe`. The executable must be directly runnable without editor or developer tools. It must be generated after successful automated validation and before Product Owner playtesting. Failed validations or exports must not overwrite the last known functional build. Executables are excluded from Git.
  - **Operational Rebuild Convention**: As a consolidated operational convention, the canonical executable is rebuilt: (1) upon completing any coherent player-visible gameplay or graphical increment; (2) after gameplay corrections requiring Product Owner verification; and (3) systematically at iteration closure. Documentation-only and non-visible internal changes do not trigger a rebuild.
- **Status**: Approved
- **Rationale**: Empowers the Product Owner to perform immediate hands-on playtesting and continuously validates export readiness on every milestone without incurring unnecessary build overhead on non-visual tasks.

### D023: Board Dimensions and Navigation
- **Topic**: Board Geometry & Camera Navigation
- **Decision**: The initial board dimensions are 12 × 12 square cells (total initial capacity of 144 cells). Board dimensions must remain configurable in data/code without rewriting core gameplay logic. The board supports scrolling when its rendered dimensions exceed the available viewport area. Moving the mouse near the edges of the gameplay viewport triggers automatic camera scrolling. Camera movement is strictly constrained to board boundaries, and scrolling is automatically disabled on any axis where the entire board fits within the viewport. Fixed UI elements (HUD, side panels) remain independent from board scrolling. Scrolling speed and activation edge margins must be configurable parameters. Infinite boards and procedural world generation are excluded.
- **Status**: Approved
- **Rationale**: Provides an optimal tactical playground for a short, readable 2-player match while supporting camera navigation without speculative map generation.

### D024: Empty Initial Board
- **Topic**: Initial Board State
- **Decision**: The board starts completely empty except for the initial player-owned tiles. All other 142 cells are available for territorial expansion, subject to standard placement rules. No natural obstacles, neutral structures, terrain modifiers, or pre-existing resource deposits are present in I01.
- **Status**: Approved
- **Rationale**: Simplifies board representation, focuses validation on core territorial placement, and removes extraneous complexity from the first prototype.

### D025: Single Initial Tile Type
- **Topic**: Building Catalog & Tile Types
- **Decision**: Iteration I01 contains exactly one playable tile definition: `house` (player-facing name: `Maison`). The House is an illustrated medieval pixel-art building that produces gold. The same House definition and graphical asset are reused for both initial starting tiles and all subsequently placed player tiles. No other building types (Castle, Church, Farm, Barracks, Market) exist in I01. Empty terrain is a visual board representation, not an additional playable tile type.
- **Status**: Approved
- **Rationale**: Reduces asset scope to the absolute minimum required to prove the core loop (Place -> Produce -> Win).

### D026: Initial Player Positions
- **Topic**: Player Spawning & Setup
- **Decision**: Matches feature two players competing on the same board. Each player begins with exactly one owned House. Initial positions use zero-based grid coordinates (X increasing rightward, Y increasing downward): Player 1 at `(0, 5)` and Player 2 at `(11, 5)`. These positions provide horizontal symmetry along the central band on the 12 × 12 board. For configurable board dimensions, equivalent opposite-edge positions must be derived using a consistent central-row convention. Distinct ownership indicators are rendered on the tiles (provisional colors: Blue for Player 1, Red for Player 2).
- **Status**: Approved
- **Rationale**: Guarantees fair, symmetrical starting conditions with sufficient distance between players to allow territorial development before confrontation.

### D027: Placement Allowance and Adjacency Rules
- **Topic**: Placement Mechanics & Territorial Adjacency
- **Decision**: Each player may place at most one House during their turn. Placement cost is 0 (free in I01). A placement is valid if and only if: the match is active, the acting player is the active player, the player has not yet placed a tile during the current turn, the target cell is within board boundaries, the target cell is empty, and at least one orthogonally adjacent cell contains a tile owned by the active player. Diagonal adjacency alone is insufficient; adjacency to opponent tiles does not grant eligibility. Invalid placement attempts alter neither game state nor the placement allowance. Players may voluntarily finish their turn without placing. Four-edge compatibility mechanics (D006) remain approved but are deferred to I02.
- **Status**: Approved
- **Rationale**: Implements fundamental contiguous territorial expansion (D005) with clear, deterministic adjacency validation.

### D028: Start-of-Turn Resource Production
- **Topic**: Economy & Turn Lifecycle
- **Decision**: All Houses owned by the active player automatically produce gold at the beginning of that player's turn. Production occurs exactly once per turn. Produced gold is immediately added to the player's resource balance. A newly placed House begins producing during its owner's subsequent turn. Inactive players do not collect resources during another player's turn. Passing a turn does not forfeit previously accumulated resources.
- **Status**: Approved (Historical baseline; superseded for I04+ by D046, D047, D079, and D093 end-of-turn resolution)
- **Rationale**: Establishes an intuitive, predictable economic cycle where territorial growth yields compounding economic returns.

### D029: Initial Resource Economy and Victory
- **Topic**: Resources & Victory Conditions
- **Decision**: Iteration I01 uses exactly one active resource: `gold`. The initial balance is 0 gold per player, initial Houses is 1 per player, production is 1 gold per owned House per turn, placement cost is 0, placement allowance is 1 per turn, and the gold victory threshold is 20 gold. These parameters must be configurable via lightweight data definitions. Victory occurs immediately when a player's gold balance reaches or exceeds 20. Victory is evaluated directly following start-of-turn production. Upon victory, the match transitions to a terminal state and the winning player cannot perform further gameplay actions. No purchasing, spending, military, or religious production exists in I01; the tri-pillar victory model (D007) remains the long-term objective.
- **Status**: Approved (Historical baseline; superseded for I04+ by D075 0 starting gold, D077/D078 paid construction, and D084 100 gold victory threshold)
- **Rationale**: Provides a clear, finite game length (~6 turns of active placement for the winner) and measurable termination criteria for prototype playtesting.

### D030: Tile Placement Interaction
- **Topic**: Input & Placement Feedback
- **Decision**: The player initiates construction by selecting the House from the construction panel. When construction mode is active: valid placement cells are visually highlighted on the board, a semi-transparent House preview follows the hovered cell, valid and invalid placement states are visually distinguishable (e.g. green/red feedback with complementary visual cues), left-click confirms a valid placement, and right-click or Escape cancels selection. Invalid click attempts do not change game state. After a valid placement, construction mode exits, the placement allowance is consumed, and the construction action becomes disabled until the player's next turn. Gameplay state validation remains authoritative regardless of visual preview state.
- **Status**: Approved
- **Rationale**: Provides direct visual feedback, prevents accidental misclicks, and ensures clean interaction ergonomics.

### D031: Manual Turn Completion
- **Topic**: Turn Management & State Transitions
- **Decision**: The player explicitly clicks `Terminer le tour` to finish their turn. Placing a House does not automatically end the turn; a player may also end their turn without placing. The turn transition sequence: cancels any active construction selection, switches the active player, resets the newly active player's placement allowance, executes start-of-turn resource production for that player, and evaluates the victory threshold. The turn lifecycle must strictly prevent duplicate resource collection and unintended repeated transitions.
- **Status**: Approved
- **Rationale**: Leaves tactical pacing in the player's hands, allowing review of the board before passing the turn to the opponent.

### D032: Initial Gameplay Interface
- **Topic**: UI Layout & Presentation
- **Decision**: The gameplay interface is authored for the 1920 × 1080 logical reference resolution (D021) and structured into three primary zones: (1) Top HUD displaying player gold balances, ownership colors, victory progress (gold / 20), and active player indicator; (2) Main gameplay viewport displaying the shared scrollable board; (3) Right-hand construction and action panel displaying House illustration, name (`Maison`), production info (`+1 Or / tour`), placement availability status, and the `Terminer le tour` action button. The layout is provisional and must remain adaptable to future tile offers, costs, inventories, and building descriptions.
- **Status**: Approved
- **Rationale**: Separates game world navigation from fixed interface controls while establishing an extensible layout foundation for future iterations.

### D033: Physical Tile Edges and Tile Composition
- **Topic**: Tile Architecture & Edge Types
- **Decision**: The target game supports six physical edge types: Grass, Farmland, Wall, Castle interior, Forest, and Road. Tiles may contain terrain, buildings, characters, or combinations thereof. Buildings and characters may define placement conditions, resource gains and losses, effects, and abilities.
- **Status**: Approved
- **Rationale**: Establishes a comprehensive structural and topological foundation for medieval world-building and tactical placement.

### D034: Strict Edge Matching
- **Topic**: Placement Compatibility Rules
- **Decision**: Adjacent occupied tile edges must have identical types across their contacting boundary. Special placement exceptions may be explicitly defined by future tile abilities or placement rules.
- **Status**: Approved
- **Rationale**: Enforces crisp board-game topological integrity and intuitive landscape continuity.

### D035: Fixed Orientation

Historical rule for I02–I03, superseded by [D102](#d102-selective-pre-placement-rotation) from I04-P04B onward.
- **Topic**: Tile Orientation & Reserve
- **Decision**: Tiles cannot be rotated before or after placement; their four cardinal edges (North, East, South, West) are immutable. Acquired tiles may be retained in a personal reserve for later use rather than placed immediately.
- **Status**: Approved
- **Rationale**: Increases strategic depth by requiring deliberate planning, reserve management, and spatial foresight without fiddly rotation controls.

### D036: Compatibility with All Neighbors
- **Topic**: Adjacency & Multi-Neighbor Compatibility
- **Decision**: Edge compatibility must be verified against every orthogonally adjacent occupied tile, regardless of whether the neighbor belongs to the acting player or an opponent. At least one orthogonally adjacent tile must belong to the acting player under normal placement rules. Empty cells, diagonal neighbors, and board boundaries impose no edge matching constraints.
- **Status**: Approved
- **Rationale**: Ensures coherent board-wide continuity across territorial borders while preserving friendly territorial connection requirements.

### D037: Tile Acquisition and Merchants
- **Topic**: Acquisition Economy & Merchant System
- **Decision**: Each player receives three randomly selected standard tile offers per turn and may acquire at most one. Offers may be free or require gold, originating from the player's accessible catalog (with progressive tile unlocking planned across matches). Acquired tiles enter the player's personal reserve. Merchant tiles provide additional purchase opportunities, each offering three random tiles. Multiple merchants increase acquisition opportunities.
- **Status**: Approved (Reconciled by D070: standard tile drawing is always free; paid acquisition applies only to future merchant structures D040)
- **Rationale**: Replaces infinite free selection with an engaging drafting and deck/reserve-building strategic layer.

### D038: Provinces
- **Topic**: Board Partitioning & Territorial Control
- **Decision**: The game board is partitioned into distinct provinces. A province is controlled when all its constituent cells are occupied and one player owns strictly more tiles within it than any other player. Special tiles may eventually replace opponent tiles, allowing territorial contestation and disruption of opponent production. Tie resolution, replacement restrictions, and defense mechanics remain to be specified.
- **Status**: Reconciled & Superseded in part (Full-occupancy control superseded by absolute-majority control in D150; production activation upon full occupancy formalized in D151; irregular topology and map partition defined in D144–D146; territorial contestation and tile replacement formalized by military destruction in D162/D176 and religious conversion in D162/D175 under frontier targeting rules D196 and persistent gauges D184)
- **Rationale**: Introduces intermediate territorial objectives and regional competition beyond raw individual tile counts.

### D039: Conditional Anti-Blocking Guarantee
- **Topic**: Acquisition Fairness & Flow Protection
- **Decision**: While standard tile offers are normally random, if a player has no legally placeable tile in their personal reserve, the system guarantees at least one legally placeable and affordable offer whenever an eligible tile exists in the player's accessible catalog. No guarantee is provided if the current board state or available catalog makes legal placement impossible.
- **Status**: Superseded (Explicitly superseded for I04+ by D099; pure uniform random sampling without replacement restored)
- **Rationale**: Prevents frustrating deadlocks and unplayable turns caused by purely adverse random drafting draws.

### D040: Merchant Specialization
- **Topic**: Thematic Markets & Catalog Filtering
- **Decision**: Merchant tiles may offer tiles from specialized thematic sub-catalogs (e.g. forest-related or farmland-related tiles). Exact specialization filters and merchant archetypes remain to be defined.
- **Status**: Approved
- **Rationale**: Deepens player agency, enabling focused economic or territorial strategies through targeted tile acquisition.

### D041: Tile Abilities
- **Topic**: Entity Architecture & Ability Decoupling
- **Decision**: Physical connectivity, placement conditions, resource effects, and activatable abilities must be decoupled. Tiles may possess abilities, such as purchasing additional tiles. Generic or speculative ability execution frameworks must not be implemented before concrete abilities are required.
- **Status**: Approved
- **Rationale**: Prevents over-engineering and keeps domain models focused and maintainable while enabling future mechanical variety.

### D042: Province Rewards
- **Topic**: Regional Economics & Multi-Resource Incentives
- **Decision**: Each province grants its own distinct resource reward upon control, involving gold, military power, or faith. Specific reward amounts, triggers, and timing remain to be specified.
- **Status**: Reconciled & Formalized (Recurring end-of-turn yields, individual declarative configurations, specialized/mixed rewards, and production resolution ordering formalized in D147, D148, D149, D151, D152, and D161)
- **Rationale**: Bridges territorial dominance with the tri-pillar victory progression (D007).

### D043: Extensible Placement Allowance
- **Topic**: Turn Allowance Mechanics
- **Decision**: The default placement allowance is one tile per turn. Future tile effects and abilities may increase this allowance. Only successful tile placement consumes allowance; invalid or cancelled placement attempts do not.
- **Status**: Approved
- **Rationale**: Standardizes the baseline turn cadence while providing a clean seam for future tactical acceleration.

### D044: Extensible Reserve Capacity
- **Topic**: Inventory & Reserve Limits
- **Decision**: The player's personal tile reserve has a configurable initial capacity, provisionally set to six tiles. Future tile effects, structures, and abilities may increase reserve capacity.
- **Status**: Approved
- **Rationale**: Balances flexibility with tactical commitment, preventing unbounded hoarding of unplaced tiles.

### D045: Full Reserve Replacement
- **Topic**: Reserve Management & Discarding
- **Decision**: When acquiring a tile while the personal reserve is at maximum capacity, the player may voluntarily discard an existing reserve tile to make room for the new acquisition. Discarding is voluntary and provides no resource compensation. A failed or cancelled acquisition must leave the reserve unchanged.
- **Status**: Approved
- **Rationale**: Ensures players are never permanently blocked from acquiring desired tiles when their reserve is full.

### D046: Target Turn Lifecycle
- **Topic**: Core Game Loop Phases
- **Decision**: The target game lifecycle comprises three sequential phases: (1) Standard acquisition from three offers; (2) Actions phase, including placement and ability activations in any permitted order; (3) End-of-turn resolution, including resource production, ongoing effects, and victory evaluation. This supersedes the I01 start-of-turn production model and is deferred beyond I02.
- **Status**: Approved (Implemented in I04 via D070 Draw -> Actions -> D093 End-of-turn resolution)
- **Rationale**: Aligns resource generation with newly deployed board state and creates a natural phase structure for actions and abilities.

### D047: Immediate Production Eligibility
- **Topic**: Production Timing
- **Decision**: Newly placed tiles participate in resource production at the end of the same turn in which they are placed under the target turn lifecycle (D046). Production effects evaluate board state at resolution time. Deferred beyond I02 together with D046.
- **Status**: Approved (Implemented in I04 via D079 and D093)
- **Rationale**: Provides immediate positive feedback and intuitive economic returns upon territorial expansion.

### D048: Ability Activation Delay
- **Topic**: Ability Availability
- **Decision**: Tile abilities are available for activation immediately upon placement by default. Individual ability definitions may specify activation delays (e.g. summoning sickness) or additional prerequisites.
- **Status**: Approved
- **Rationale**: Maximizes tactical immediacy while retaining data-driven flexibility for powerful abilities.

### D049: Ability Usage Frequency
- **Topic**: Ability Cadence & Exhaustion
- **Decision**: Each tile ability defines its own usage frequency. The default cadence is one activation per owner turn.
- **Status**: Approved
- **Rationale**: Prevents infinite loops and balances ability power with predictable turn pacing.

### D050: I02 Edge Types
- **Topic**: Iteration Scope & Physical Edges
- **Decision**: Iteration I02 implements exactly two physical edge types: `Grass` and `Road`. The remaining four target edge types (Farmland, Wall, Castle interior, Forest) are deferred to subsequent iterations.
- **Status**: Approved
- **Rationale**: Proves the 4-edge compatibility model with minimal asset overhead and maximum implementation focus.

### D051: I02 Minimal Catalog
- **Topic**: Iteration Scope & Tile Definitions
- **Decision**: Exactly four tile definitions are selectable in I02, all with fixed orientation:
  1. `House` (`Maison`): North Grass, East Grass, South Grass, West Grass.
  2. `Straight Road` (`Route droite`): North Grass, East Road, South Grass, West Road.
  3. `Road Curve` (`Virage`): North Grass, East Road, South Road, West Grass.
  4. `Road End` (`Bout de route`): North Grass, East Grass, South Grass, West Road.
  The existing House artwork is reused. Exactly three new production road assets are required.
- **Status**: Approved (Extended for I04 by D078 6-tile catalog)
- **Rationale**: Provides a complete set of road topological primitives (straight, corner, terminal) alongside the existing building tile.

### D052: Road Production and Costs
- **Topic**: Iteration Scope & Tile Economics
- **Decision**: In iteration I02, House production remains +1 gold per owner turn. All three road definitions produce zero resources. Placement cost is 0 (free) for all four tile definitions.
- **Status**: Approved (Historical I02/I03 baseline; superseded for I04+ by D077/D078 paid construction)
- **Rationale**: Preserves the validated economic progression and victory threshold of I01 while introducing topological connectivity constraints.

### D053: Edge Incompatibility Feedback
- **Topic**: Visual Feedback & Placement Ergonomics
- **Decision**: Preserves existing valid placement highlights, cursor preview, and rejection indicators. When hovering an eligible cell in placement mode, the system additionally highlights every contacting edge that violates compatibility in red. Empty neighbors and non-contacting edges are not highlighted as mismatches. Visual feedback must consume authoritative domain validation diagnostics rather than duplicating matching logic in the presentation layer.
- **Status**: Approved
- **Rationale**: Provides unambiguous, immediate ergonomic feedback showing players exactly why a tile cannot be placed at a candidate location.

### D054: Empty Initial Reserve
- **Topic**: Player Inventory & Initial State
- **Decision**: Each player starts the match with an empty personal reserve. The starting House placed during board initialization remains on the board and is not part of the reserve. The player's first standard acquisition occurs at the start of their first turn.
- **Status**: Approved
- **Rationale**: Ensures both players begin on an equal, predictable footing, establishing an identical initial progression baseline without starting inventory disparities.

### D055: Distinct Acquisition Proposals
- **Topic**: Acquisition Drafting & Variety
- **Decision**: The three proposals offered during an acquisition phase must represent distinct tile definitions whenever the accessible catalog contains at least three eligible definitions. The same definition may appear in subsequent turns, be acquired multiple times, and exist simultaneously in multiple reserve slots. The conditional anti-blocking guarantee must preserve proposal uniqueness.
- **Status**: Approved
- **Rationale**: Maximizes tactical decision-making and variety in each drafting round by avoiding duplicate choices in the same offer set.

### D056: Full Proposal Renewal
- **Topic**: Proposal Lifecycle & Renewal
- **Decision**: A fresh proposal set is generated at the beginning of each player's acquisition phase. Unselected proposals are discarded upon phase resolution and are never carried over, locked, or banked across turns. A newly generated set may coincidentally contain definitions offered during previous turns.
- **Status**: Approved
- **Rationale**: Keeps turns dynamic, avoids complex proposal-banking states, and ensures players regularly encounter new opportunities.

### D057: Uniform Acquisition Probabilities
- **Topic**: Drafting Distribution & Randomization
- **Decision**: Tile proposals are sampled uniformly without replacement from the accessible catalog. Only the conditional anti-blocking guarantee may alter uniform selection. Weighted probabilities, rarity tiers, shared finite tile bags, and persistent cross-match catalog unlocks are not introduced in I03.
- **Status**: Approved (Reconciled by D099: anti-blocking override removed; pure uniform random sampling without replacement)
- **Rationale**: Preserves predictable, testable, and fair drafting without premature balance complications or card-game tier complexity.

### D058: Optional Acquisition with Explicit Resolution
- **Topic**: Turn Phase Transition & Player Agency
- **Decision**: The player must explicitly resolve the acquisition phase before entering the action phase. The player may: (1) acquire one proposed tile into an open reserve slot; (2) replace an existing reserve tile if the reserve is full; or (3) explicitly skip acquisition. Once resolved, standard acquisition cannot be reopened or redone during the same turn.
- **Status**: Approved (Reconciled by D070: terminology updated to Draw / Pioche, skip draw)
- **Rationale**: Prevents players from bypassing acquisition by accident while preserving agency to pass if none of the offered tiles fit their strategy.

### D059: Fixed Reserve Slots
- **Topic**: Reserve Representation & UI Layout
- **Decision**: The personal reserve has a default capacity of six tiles, visually structured as two rows of three slots. The interface displays occupied and empty slots along with current capacity usage. Slots support independent selection, including when multiple slots hold instances of the same tile definition. Reserve capacity remains configurable in data. Drag-and-drop and manual slot reordering are not implemented.
- **Status**: Approved
- **Rationale**: Provides clear spatial inventory management, prevents unbounded tile hoarding, and keeps slot interactions direct and click-driven.

### D060: Modal Acquisition Interface
- **Topic**: Presentation Architecture & Input Isolation
- **Decision**: Standard acquisition is presented through a central modal containing the three tile proposals. The modal blocks underlying board interactions and turn actions until acquisition is resolved. The right-hand panel remains dedicated to the personal reserve, selected tile details, available turn actions, and end-turn controls. Screen layout and art direction remain consistent with established standards.
- **Status**: Approved
- **Rationale**: Focuses player attention on drafting at the start of the turn, prevents accidental misclicks on the board, and keeps the sidebar clean for in-match action execution.

### D061: Complete and Concise Tile Information
- **Topic**: Information Design & UI Ergonomics
- **Decision**: Each acquisition card displays its complete currently applicable gameplay information directly: localized name, illustration, production stats, acquisition cost, and current placement compatibility. Secondary detail windows and hover tooltips are not required to understand a proposed tile. The same underlying presentation data is reused for acquisition cards and reserve tile details.
- **Status**: Approved
- **Rationale**: Eliminates hidden information and awkward tooltips, enabling fast and confident tactical evaluation.

### D062: Individual Acquisition Buttons
- **Topic**: Interaction Ergonomics & Accidental Input Protection
- **Decision**: Each proposal card has its own dedicated acquisition button. Activating that button immediately acquires the tile if reserve capacity permits. Clicking the illustration or description text does not trigger acquisition. No secondary confirmation dialog is required for a normal acquisition. If the reserve is full, activating the button enters the dedicated replacement workflow instead.
- **Status**: Approved
- **Rationale**: Protects against accidental misclicks while keeping the acquisition workflow fast and fluid.

### D063: Game Internationalization
- **Topic**: Localization & Language Architecture
- **Decision**: Triumvirat must support multiple languages, initially French (`fr`) and English (`en`), using native Godot localization facilities (`TranslationServer`). Domain code and identifiers remain in English and language-independent. Player-facing text, tile names, descriptions, and dynamic messages are translatable, with English as fallback. In I03, the minimum necessary localization foundation is introduced for newly added interfaces and reused tile strings. Runtime language switching menus and complete legacy migration are deferred.
- **Status**: Approved
- **Rationale**: Establishes standard internationalization from early prototypes without disrupting gameplay development or creating custom translation frameworks.

### D064: Dedicated Reserve Replacement Modal
- **Topic**: Full Reserve Management & Replacement Workflow
- **Decision**: When acquisition is requested while the personal reserve is at maximum capacity, the interface temporarily transitions to a dedicated replacement modal. It displays the new proposed tile, the six existing reserve tiles, selection/confirmation controls, and an explicit cancellation action. Replacement is voluntary and atomic: cancellation restores the original acquisition proposals without rerolling them, and discarded tiles grant no compensation.
- **Status**: Approved
- **Rationale**: Makes discarding deliberate, visible, and safely cancelable, preventing accidental loss of valuable reserved tiles.

### D065: Current Placement Compatibility Indicator

In I04, the indicator checks all authorized orientations independently of construction authorization and affordability ([D107](#d107-draw-compatibility-across-orientations)).
- **Topic**: Real-Time Drafting Feedback
- **Decision**: Each acquisition proposal displays a real-time indicator of whether at least one legally valid placement currently exists on the board (`Placement possible` vs. `Placement actuellement impossible`). The indicator consumes authoritative domain placement rules. Incompatible proposals remain fully acquirable. Quantitative placement counts and automatic placement suggestions are not implemented.
- **Status**: Approved
- **Rationale**: Helps players assess whether a proposed tile can be played immediately or must be banked in reserve, without automating spatial evaluation.

### D066: Reserve Consultation After Placement
- **Topic**: Action Phase Ergonomics
- **Decision**: After the placement allowance has been consumed, remaining reserve tiles remain selectable in the sidebar for consultation of their details. Consultation must never enable an unauthorized placement attempt. Ending the turn remains explicit and manual via `Terminer le tour`.
- **Status**: Approved
- **Rationale**: Allows players to inspect their inventory and plan future turns without risking accidental placement attempts when allowance is exhausted.

### D067: Immediate Placement Activation
- **Topic**: Placement Initiation & Action Controls
- **Decision**: Selecting an occupied reserve slot immediately activates placement mode if placement allowance remains available, updating the ghost preview and legal board highlights. Selecting a different slot immediately switches the active placement candidate. Successful placement removes exactly the selected reserve slot instance and consumes one placement allowance. Right-click and Escape cancel placement mode. When no allowance remains, selecting reserve tiles only displays their details. The former dedicated `Construire` toggle button is removed as redundant.
- **Status**: Approved
- **Rationale**: Streamlines the interaction loop by reducing clicks and directly coupling reserve inventory to board interaction.

### D068: Optional Functional Tile Descriptions
- **Topic**: Tile Information & Descriptions
- **Decision**: Tile descriptions are optional. A description must provide meaningful gameplay information that cannot be communicated sufficiently clearly through the tile illustration or displayed statistics. Descriptions should primarily explain: conditional production, special placement conditions, activatable abilities, activation restrictions, special gameplay effects, or other non-obvious functional rules. Descriptions must not unnecessarily repeat visually obvious terrain or edge topology, basic building appearance, production statistics already displayed explicitly, or acquisition costs already displayed explicitly. Individual tile rules remain concise and understandable. D068 refines D061 without removing the requirement to display complete gameplay information. When a tile definition has no description key, the description label is hidden and consumes no layout space.
- **Status**: Approved
- **Rationale**: Eliminates redundant, cluttering text on simple tiles (houses, roads) where illustrations and statistics are already self-explanatory, while reserving descriptive text for future complex functional rules.

### D069: Tile Rarity
- **Topic**: Future Drafting Mechanics & Catalog Progression
- **Decision**: Tile definitions will support five rarity tiers: Common, Uncommon, Rare, Epic, and Legendary. Rarity tiers will have different configurable draw probabilities to be tuned as the catalog expands. Future rarity selection must account for distinct proposals within an acquisition, accessible catalog definitions, and specialized merchant catalogs. Exact probabilities, color codes, weighting algorithms, and rarity assignments are deferred to future Product Owner decisions. No rarity mechanics, placeholder fields, or weighted RNG are implemented in I03.
- **Status**: Approved (Reconciled by D099; future rarity selection excludes the superseded anti-blocking guarantee)
- **Rationale**: Establishes the long-term design foundation for drafting diversity and progressive tile power without prematurely adding complex weighting systems before the catalog has sufficient definition variety.

### D070: Free Drawing and Paid Placement
- **Topic**: Economic Model & Drafting Terminology
- **Decision**: Standard tile drawing is always free. Gold is spent only when successfully placing a tile that has a nonzero construction cost. Acquired tiles may be retained indefinitely in the personal reserve without recurring holding cost. Replacing a reserve tile grants no financial compensation. Player-facing terminology in French is updated to « Pioche », « Choisir », and « Passer la pioche » (English: « Draw », « Choose », « Skip Draw »). Specialized merchant purchases remain subject to future I05 decisions.
- **Status**: Approved
- **Rationale**: Decouples drafting agency from immediate purchasing power, allowing players to plan and stockpile strategic buildings in reserve even when currently low on funds.

### D071: Passive Artifacts
- **Topic**: Camp Enhancements & Long-Term Progression
- **Decision**: Passive artifacts provide persistent camp-wide enhancements modifying characteristics or rules (e.g. additional reserve capacity, additional starting gold, future economic or military modifiers). Artifacts form part of the target v1.0 MVP release. Selection, equipment slots, stacking, rarity, and concrete artifact effects are deferred to future iterations and are not implemented in I04.
- **Status**: Approved
- **Rationale**: Establishes the strategic concept of camp-level passive bonuses without introducing speculative modifier frameworks before core game loops mature.

### D072: Persistent Experience and Unlocks
- **Topic**: Meta-Progression Architecture
- **Decision**: Players accumulate experience points across completed matches. Accumulated experience unlocks additional tile definitions and artifacts persistently. Unlocked definitions expand the accessible catalog according to future drafting rules. Unlocking a tile definition persistently is strictly distinct from drawing a tile instance during an active match. Formulas, thresholds, and persistence schemas are deferred.
- **Status**: Approved
- **Rationale**: Outlines long-term player retention and meta-progression while keeping match-level drafting decoupled from out-of-game unlocks.

### D073: Progressive Campaign
- **Topic**: Core Game Modes
- **Decision**: A structured single-player campaign facing progressively stronger opposing camps and escalating difficulty is a central target game mode. Progression relies on persistent tile and artifact unlocks. Specific campaign stages, map scenarios, AI configurations, and difficulty scaling are deferred.
- **Status**: Approved
- **Rationale**: Anchors solo gameplay around a narrative and tactical progression arc beyond standalone skirmishes.

### D074: Complete MVP and Release Strategy
- **Topic**: Product Release Cadence
- **Decision**: Version 1.0 represents a complete, polished, balanced Minimum Viable Product (MVP) of all core gameplay mechanics. It does not require exhaustive implementation of every conceivable tile, artifact, or campaign chapter. Additional content will be delivered through post-release minor versions (`v1.1.0+`). The pre-release roadmap is not constrained to nine minor iterations; version numbers such as `v0.10.0`, `v0.11.0`, etc., are valid.
- **Status**: Approved
- **Rationale**: Establishes that v1.0 is a milestone of functional completeness and quality, avoiding artificial version compression or premature feature truncation.

### D075: Starting Gold
- **Topic**: Initial Match State
- **Decision**: Default starting gold is 0 for each player. Starting gold is configurable per match to support future campaign scenarios and artifact effects. No resource production occurs prior to the first draw phase.
- **Status**: Approved (Supersedes D029 starting gold for I04+)
- **Rationale**: Ensures players begin with zero unearned wealth, requiring them to place productive structures or draft strategically before purchasing paid buildings.

### D076: Drawing Independent of Affordability
- **Topic**: Draw Phase Eligibility
- **Decision**: All accessible tile definitions in the catalog remain eligible for standard drawing regardless of their construction cost or the player's current gold balance. An unaffordable tile can always be chosen during drawing.
- **Status**: Approved
- **Rationale**: Preserves long-term planning by allowing players to bank expensive or situational tiles in reserve until they accumulate the necessary gold.

### D077: Configurable Base Construction Cost
- **Topic**: Building Economics & Data Model
- **Decision**: Every tile definition defines a configurable, non-negative base construction cost (`placement_cost`). In I04, this base cost is applied directly upon placement. Future modifiers may alter placement costs, but no modifier engine is introduced in I04. There is no separate acquisition cost for standard drawing.
- **Status**: Approved
- **Rationale**: Couples building investment directly to board commitment, using a straightforward data-driven property on tile definitions.

### D078: I04 Economic Catalog
- **Topic**: Production Catalog Definitions
- **Decision**: Iteration I04 features exactly six playable tile definitions:
  1. `House` (`house`): Placement cost 0; produces +1 gold per owner turn; 4 Grass edges.
  2. `Straight Road` (`straight_road`): Placement cost 0; produces 0; East/West Road, North/South Grass.
  3. `Road Curve` (`road_curve`): Placement cost 0; produces 0; East/South Road, North/West Grass.
  4. `Road End` (`road_end`): Placement cost 0; produces 0; West Road, North/East/South Grass.
  5. `Trading Post` (`trading_post`): Placement cost 4; produces +3 gold per owner turn conditionally; South Road, North/East/West Grass.
  6. `Bank` (`bank`): Placement cost 8; produces 5% compounding interest every 3 owner turns; 4 Grass edges.
  All economic values remain configurable data parameters.
- **Status**: Approved (Extends D051 for I04)
- **Rationale**: Establishes a diverse economic spectrum: free baseline generation, zero-cost connectivity, paid conditional acceleration, and long-term periodic compounding investment.

### D079: Individual Periodic Production Cycles
- **Topic**: Periodic Production Mechanics
- **Decision**: Every periodic-producing tile instance tracks its own individual cycle progress. The turn on which the tile is constructed counts as its first production turn (progress = 1). Cycle progress advances exclusively during the end-of-turn resolution of its owner. A Bank pays interest every three owner turns and resets its cycle counter to 0 immediately upon payment. Cycle duration is configurable per definition.
- **Status**: Approved
- **Rationale**: Ensures intuitive turn counting where constructing a periodic building on turn T contributes toward its first payment on turn T, paying after 3 owner resolution phases.

### D080: Interest Calculation Base
- **Topic**: Resolution Ordering & Compounding
- **Decision**: During end-of-turn resolution, ordinary fixed and conditional production is resolved before calculating interest. Interest is calculated using the treasury balance resulting from ordinary production plus any previously resolved interest effects within the same phase.
- **Status**: Approved
- **Rationale**: Rewards current-turn production by incorporating freshly earned revenue into the interest calculation base on due turns.

### D081: Multiplicative Interest and Placement Order
- **Topic**: Multi-Bank Resolution & Compounding
- **Decision**: When multiple Banks are due for interest payment on the same turn, they resolve strictly in chronological order from oldest placement to newest placement. Each subsequent Bank calculates interest on the running treasury updated by preceding Banks. Placement order is tracked deterministically in tile instance state.
- **Status**: Approved
- **Rationale**: Delivers compounding investment returns while guaranteeing deterministic, reproducible resolution order independent of data structure traversal.

### D082: Integer Resources and Rounding
- **Topic**: Resource Integrity & Arithmetic
- **Decision**: Resource balances and transactions remain strictly integer values. Interest calculations round to the nearest integer using the half-up rule (values $\ge 0.5$ round upward). Rounded interest is added immediately to the treasury before evaluating subsequent calculations. Integer arithmetic (`(treasury * rate + 50) / 100`) is preferred for deterministic percentage evaluation.
- **Status**: Approved
- **Rationale**: Preserves clean board-game discrete arithmetic without floating-point drift or fractional balance confusion.

### D083: Resource Production Feedback
- **Topic**: Visual Feedback & Clarity
- **Decision**: Resource gains must feature distinct, identifiable visual feedback communicating the source tile and the exact integer amount gained.
- **Status**: Approved
- **Rationale**: Keeps economic resolution transparent, allowing players to immediately connect spatial layout to financial income.

### D084: Configurable Victory Threshold
- **Topic**: Match Termination
- **Decision**: The default economic victory threshold in I04 is 100 gold. The threshold is configurable per match to accommodate diverse scenario scales and campaign objectives.
- **Status**: Approved (Supersedes D029 victory threshold for I04+)
- **Rationale**: Scales victory to match the higher earning power of Trading Posts and Banks, providing an engaging mid-game economic race (~10–15 turns).

### D085: Production Pop and Fade Out
- **Topic**: Visual Animation & Juice
- **Decision**: Tiles generating positive resources display a floating text pop (e.g. `+1`, `+3`, `+5`) that rises and fades out above the tile. Inactive tiles or tiles with 0 production generate no misleading animation.
- **Status**: Approved
- **Rationale**: Direct, punchy visual feedback celebrating productive investments without cluttering inactive board cells.

### D086: Animated End-of-Turn Resolution
- **Topic**: Turn Transition Presentation
- **Decision**: End-of-turn resolution includes a bounded, visible presentation sequence during which the displayed treasury interpolates progressively toward the authoritative final balance. Counting accelerates automatically for larger sums. Domain state updates authoritatively and independently of presentation timing. The victory modal or next player's draw opens only after presentation concludes.
- **Status**: Approved
- **Rationale**: Creates rewarding tactical satisfaction during resolution while preserving strict domain-presentation decoupling.

### D087: Unaffordable Reserve Tile Consultation
- **Topic**: Reserve Ergonomics & Affordability
- **Decision**: A reserve tile whose construction cost exceeds the player's current gold balance remains selectable in the sidebar for information inspection. Its construction cost is displayed in red, accompanied by localized insufficient-gold feedback. Placement mode, legal-cell highlights, and ghost preview are not activated. The domain strictly rejects placement if funds are insufficient.
- **Status**: Approved
- **Rationale**: Preserves player agency to inspect owned tiles while preventing confusing board highlights when construction cannot be afforded.

### D088: Connectivity Independent of Building Category
- **Topic**: Edge Configuration Architecture
- **Decision**: Physical edge connectivity is defined independently for every tile definition. The I04 Trading Post defines South = Road, North/East/West = Grass. The I04 Bank defines all four edges = Grass. Future building definitions within the same functional category may have different edge topologies. Cardinal edge matching (D034, D036) uses effective edges after applying the authorized orientation (D102). The Trading Post and Bank remain fixed in I04.
- **Status**: Approved
- **Rationale**: Decouples building functionality from spatial shape, enabling diverse architectural layouts for commercial buildings.

### D089: Definition-Specific Production Conditions
- **Topic**: Conditional Mechanics
- **Decision**: Production conditions belong to tile definitions rather than hardcoded building classes. The I04 Trading Post generates +3 gold if and only if its South road edge is directly connected to an adjacent occupied tile having a matching Road edge. An unconnected Trading Post may be placed legally but produces 0 gold until connected. The Bank has no connectivity condition. Full network pathfinding is not implemented.
- **Status**: Approved
- **Rationale**: Introduces spatial road-connection gameplay with minimal localized neighbor checks, avoiding premature global pathfinding complexity.

### D090: Configurable Neighbor Ownership
- **Topic**: Production Condition Parameters
- **Decision**: Connection-based production conditions specify required neighbor ownership: `OWN` (friendly tiles), `OPPONENT` (enemy tiles), or `ANY` (either player). The I04 Trading Post specifies `ANY`, producing gold whether connected to a friendly or opposing road.
- **Status**: Approved
- **Rationale**: Creates emergent interaction where connecting to an opponent's road network creates mutual tactical viability.

### D091: Board State Visualization and Inspection
- **Topic**: Board Feedback & Inspection
- **Decision**: Tiles with unsatisfied production conditions are visually desaturated while preserving ownership badges. Normal saturation restores when the condition is met. Periodic producers display discrete square indicators for each step in their cycle; completed steps appear green, resetting upon payment. Clicking any placed tile on the board enables inspection.
- **Status**: Approved
- **Rationale**: Makes operational status legible at a glance across the board and allows detailed inspection of friendly and opposing buildings.

### D092: Sidebar Tile Inspection
- **Topic**: Inspection Interface
- **Decision**: Board tile inspection displays tile characteristics, owner, production condition status, and periodic cycle progress in the right sidebar area below the reserve. Selecting a reserve tile replaces board inspection with reserve placement/consultation.
- **Status**: Approved
- **Rationale**: Reuses the established information sidebar layout without adding intrusive popups or screen-covering panels.

### D093: Chronological Resolution by Category
- **Topic**: End-of-Turn Phase Sequencing
- **Decision**: End-of-turn resolution executes strictly in this sequence: (1) Ordinary fixed and conditional production, ordered by oldest to newest placement; (2) Interest production from due periodic tiles, ordered by oldest to newest placement; (3) Victory evaluation. Each stage receives the updated treasury produced by preceding stages.
- **Status**: Approved (Refines D046 for I04)
- **Rationale**: Establishes unambiguous, deterministic resolution sequencing across distinct economic categories.

### D094: Read-Only Interaction During Resolution
- **Topic**: Input Gating During Resolution
- **Decision**: During the animated end-of-turn presentation sequence, camera panning and tile inspection remain available. All gameplay mutations, placement commands, and end-turn actions are blocked. The subsequent draw phase does not open until resolution animation completes.
- **Status**: Approved
- **Rationale**: Preserves player observation freedom while preventing re-entrant actions or command race conditions during presentation.

### D095: Conditional Periodic Cycle Suspension
- **Topic**: Advanced Periodic Mechanics
- **Decision**: If a periodic producer also has an unsatisfied production condition, its cycle progress pauses while preserving previously accumulated progress. The cycle resumes when the condition is satisfied. Implementation is deferred until a tile combining both mechanics is introduced.
- **Status**: Approved
- **Rationale**: Establishes consistent interaction rules between periodic timing and conditional activation.

### D096: Predicted End-of-Turn Production
- **Topic**: HUD & Income Forecasting
- **Decision**: The top HUD displays predicted end-of-turn gold income alongside current treasury (e.g. `42 / 100 (+9)`). A distinct visual extension on the victory progress bar represents predicted progress. The calculation includes ordinary production, satisfied conditional production, and due interest. Forecasting is strictly read-only and reuses the authoritative production calculation without mutating match state.
- **Status**: Approved
- **Rationale**: Empowers players to make informed investment and placement decisions with transparent projection of their turn-end income.

### D097: Construction Spending Feedback
- **Topic**: Placement Feedback
- **Decision**: Successfully placing a tile with a nonzero construction cost displays a floating negative resource pop (e.g. `-4`, `-8`) above the constructed cell, and the HUD treasury balance counts down progressively. Free construction displays no spending animation.
- **Status**: Approved
- **Rationale**: Provides clear audiovisual acknowledgment of gold expenditure, matching the positive production feedback system.

### D098: Construction Cost in Draw Cards
- **Topic**: Draw Card Information
- **Decision**: Proposal cards in the draw modal display the tile's construction cost. If the player cannot currently afford the cost, the cost text appears in red with localized insufficient-funds notice. The « Choisir » action button remains enabled, as drawing is always free.
- **Status**: Approved
- **Rationale**: Informs players of the placement cost up front during drafting while strictly respecting free drafting rules.

### D099: Remove Anti-Blocking Guarantee
- **Topic**: Drafting Randomness & Fair Play
- **Decision**: Decision D039 is explicitly superseded. Standard tile drawing uses pure uniform random sampling without replacement from accessible catalog definitions, regardless of board geometry, reserve contents, or affordability. Players can bank tiles or skip draws when territorial placement is constrained.
- **Status**: Approved (Explicitly supersedes D039; reconciles D057 and D069)
- **Rationale**: Eliminates hidden algorithmic intervention, restoring true board-game randomness and strategic inventory planning.

### D100: Discard Only Through Full-Reserve Replacement
- **Topic**: Inventory Discipline
- **Decision**: Discarding a reserve tile is permitted exclusively through full-reserve replacement during the draw phase. No standalone discard action, voluntary trashing, or tile resale exists.
- **Status**: Approved (Reaffirms D045)
- **Rationale**: Prevents trivial inventory churn and forces players to manage their limited 6-slot reserve strategically.

### D101: Continue When Territorially Blocked
- **Topic**: Flow Continuity
- **Decision**: An inability to place tiles on the board is not a defeat condition. Blocked players continue taking turns, drawing, managing reserves, and earning production from existing structures. No emergency demolition or territorial recovery mechanisms are introduced in I04.
- **Status**: Approved
- **Rationale**: Prevents sudden artificial match terminations while allowing players to contest the match through accumulated economic production or wait for new drafting opportunities.

### D102: Selective Pre-Placement Rotation

- **Decision**: Definitions authorize orientations and provide a prebuilt texture for each one. The six entries are drawn by definition. Rotation is free during active construction, with no change to reserve or placement allowance. Successful placement fixes orientation for the life of the instance. I04 allows Straight Road at 0°/90°, Road Curve and Road End at 0°/90°/180°/270°, and House, Trading Post and Bank at 0°. Supersedes D035.
- **Status**: Approved

### D103: Rotation Controls

- **Decision**: Clockwise and counterclockwise buttons appear below the illustration during active construction of a rotatable tile. R advances clockwise, Shift+R advances counterclockwise. Fixed tiles hide the controls.
- **Status**: Approved

### D104: Mouse Wheel Rotation

- **Decision**: Over the board during active construction of a rotatable tile, each wheel step up or down advances clockwise or counterclockwise respectively. Sidebar scrolling, modal input and camera behavior retain their existing handling. Right-click and Escape cancel construction.
- **Status**: Approved

### D105: Current Orientation Placement Highlights

- **Decision**: Valid-cell highlights, the ghost and mismatched-edge indicators refresh immediately for the current orientation. The player explicitly chooses the orientation.
- **Status**: Approved

### D106: Temporary Selection Orientation

- **Decision**: A new reserve selection starts at 0°. Cancellation, switching slots, successful placement, turn transition and restart clear the construction orientation. Reserve entries store definition identity. Only successful placements retain an orientation.
- **Status**: Approved

### D107: Draw Compatibility Across Orientations

- **Decision**: A definition is geometrically compatible if any authorized orientation fits any board cell. The read-only query is independent of treasury, allowance, phase and temporary construction selection. [D099](#d099-remove-anti-blocking-guarantee) governs uniform sampling without replacement.
- **Status**: Approved

### D108: Explicit Placement Restriction Feedback

- **Decision**: When a selected reserve tile cannot currently be constructed, the sidebar displays an explicit, prioritized explanation of the restriction derived from authoritative domain state instead of normal placement instructions:
  1. Insufficient gold (`player.gold < placement_cost`), displaying the missing amount ("Il vous manque X or" / "Need X more gold") with cost shown in red.
  2. Placement allowance exhausted (`player.placement_allowance <= 0`), indicating the turn placement quota is exhausted.
  3. No compatible cell in selected orientation (`_eligible.is_empty()`), prompting the player to rotate the tile if rotatable.
  If construction is permitted, normal placement instructions are displayed. Unaffordable or unplaceable tiles remain consultable without activating placement mode, highlights or ghost preview on the board.
- **Status**: Approved

### D109: Distinct Merchant Purchase Prices
- **Topic**: Merchant Economy & Pricing Models
- **Decision**: Every tile definition possesses an authoritative integer `purchase_price` representing the gold cost to acquire it from a merchant structure (Q01). This purchase price is distinct from, and independent of, the tile's `placement_cost` (construction cost). The standard beginning-of-turn tile draw remains completely free. Consulting merchant offers is free; gold is deducted exclusively upon a successfully completed purchase.
- **Status**: Approved (Q01)
- **Rationale**: Distinguishes the strategic cost of drafting specific inventory on demand from the cost of deploying it onto the board, creating a flexible two-tier economy without complicating free turn-start drafting.

### D110: Per-Instance Turn-Based Offer Renewal
- **Topic**: Offer Generation & Renewal Cadence
- **Decision**: Each placed merchant instance maintains its own independent offer state, generated or renewed at the beginning of its owner's turn during the start-of-turn transition (Q02). Offers remain strictly stable throughout the entire owner turn, persisting across modal opening, consultation, cancellation, and reopening. Opponent turns never renew or mutate another player's merchant offers.
- **Status**: Approved (Q02)
- **Rationale**: Eliminates exploitative rerolling through UI reopening and guarantees that merchants provide stable, dependable tactical drafting choices during the owner's active turn.

### D111: Merchant Purchase Allowance
- **Topic**: Ability Usage Frequency & Cadence
- **Decision**: Each placed merchant instance grants exactly one successful commercial purchase per owner turn (`purchase_allowance = 1`) (Q03). Owning multiple merchant structures provides multiple independent purchase opportunities, with each structure tracking its own allowance. Viewing offers, modal cancellation, and rejected purchase attempts do not consume the allowance. The cadence model is data-driven without introducing a generic scripting engine.
- **Status**: Approved (Q03; fulfills D049)
- **Rationale**: Bounds drafting velocity to one transaction per structure per turn while rewarding territorial investment in multiple merchant establishments.

### D112: Full-Reserve Replacement During Merchant Purchase
- **Topic**: Inventory Management & Full Reserve
- **Decision**: When purchasing a tile from a merchant while the personal reserve is full (6/6 slots occupied), the interaction seamlessly transitions to the established reserve replacement workflow (Q04). Confirming a replacement atomically deducts the merchant purchase price, overwrites the selected reserve slot with the purchased tile, and consumes the merchant's purchase allowance. The replaced tile is permanently discarded with zero gold compensation. Cancellation leaves reserve, gold, allowance, and merchant offers unmodified. Decision D100 is extended to authorize full-reserve replacement during merchant purchases in the ACTIONS phase; standalone discard remains strictly prohibited.
- **Status**: Approved (Q04; extends D100)
- **Rationale**: Maintains the strict 6-slot inventory constraint without deadlocking players who wish to purchase specialized tiles with a full reserve.

### D113: Immediate Availability Upon Construction
- **Topic**: Construction Timing & Initial Availability
- **Decision**: Newly constructed merchant structures immediately sample their initial offers upon placement and become available for commercial interaction during the very turn of their construction, provided their road connection activation condition is satisfied (Q05). Constructing a merchant consumes the active player's normal placement allowance. Successfully purchasing from a merchant adds a tile to reserve and does not consume or grant placement allowances.
- **Status**: Approved (Q05; fulfills D048)
- **Rationale**: Eliminates artificial cooldowns and rewards timely infrastructure construction by granting immediate commercial utility upon placement.

### D114: Three Merchant Archetypes and Declarative Catalogs
- **Topic**: Merchant Specialization & Catalog Filtering
- **Decision**: Iteration I05 introduces exactly three merchant archetypes with declarative, data-driven catalog memberships (Q06):
  1. **General Market** (`general_market` / Marché généraliste): Offers all nine accessible production definitions.
  2. **Materials Merchant** (`materials_merchant` / Marchand de matériaux): Thematic infrastructure specialist offering the three road definitions (`straight_road`, `road_curve`, `road_end`).
  3. **Merchants Guild** (`merchants_guild` / Guilde des marchands): Prestigious civil guild offering the three core economic buildings (`house`, `trading_post`, `bank`).
- **Status**: Approved (Q06; fulfills D040)
- **Rationale**: Provides clear strategic identities—broad flexibility versus targeted infrastructure or heavy economy—without hardcoding definition lists in controller logic.

### D115: Merchant Acquisition Channels
- **Topic**: Drafting Pools & Progression
- **Decision**: All three merchant definitions are fully accessible through the standard, free beginning-of-turn draw (Q07). Additionally, the General Market includes all three merchant definitions (including its own) in its accessible catalog. No unlocking prerequisites, player level gates, or progression requirements are imposed.
- **Status**: Approved (Q07)
- **Rationale**: Ensures immediate strategic accessibility for both players from round 1, consistent with the open competitive board game design.

### D116: Road Connection Requirement for Commercial Abilities
- **Topic**: Territorial Activation Conditions
- **Decision**: All three merchant structures can be legally constructed on any valid orthogonal adjacency without requiring an active road connection at placement time (Q08). However, their commercial abilities remain inactive until at least one compatible road connection is established. Disconnected merchants display visual desaturation via the established luminance shader/texture mechanism. Supersedes earlier proposals for merchant-specific activation conditions in the initial catalog.
- **Status**: Approved (Q08; supersedes prior merchant-specific condition draft)
- **Rationale**: Aligns merchant activation with the proven, readable road connectivity model of the Trading Post, ensuring clear visual state feedback across the board.

### D117: Owner-Independent Connection and Exclusive Owner Usage
- **Topic**: Connectivity Ownership & Access Rights
- **Decision**: A merchant's road connection requirement is satisfied by contacting a compatible road edge belonging to *either* player (friendly or opponent) (Q09). Regardless of who owns the adjacent road, the merchant's commercial ability is strictly reserved for the owner of the merchant tile, and may only be activated during the owner's active ACTIONS phase.
- **Status**: Approved (Q09; aligns with D090)
- **Rationale**: Encourages tactical exploitation of opponent road networks while guaranteeing strict ownership boundaries over economic abilities.

### D118: Fixed Merchant Edge Topologies
- **Topic**: Physical Tile Edge Composition
- **Decision**: The three merchant tiles adhere to canonical cardinal edge orders (North, East, South, West) (Q10):
  - **General Market**: Grass, Grass, Road, Grass (Road on South).
  - **Materials Merchant**: Road, Grass, Road, Grass (Roads on North and South).
  - **Merchants Guild**: Grass, Road, Road, Road (Roads on East, South, and West).
  All placements must strictly satisfy 4-edge compatibility across all neighboring occupied cells.
- **Status**: Approved (Q10)
- **Rationale**: Offers distinct tactical connectivity footprints, ranging from easy single-road integration (Market) to complex multi-road junctions (Guild).

### D119: Activation via Any Candidate Connected Road Edge
- **Topic**: Multi-Edge Activation Threshold
- **Decision**: For merchant tiles with multiple road edges (Materials Merchant and Merchants Guild), connecting *at least one* road edge to an adjacent road tile is necessary and sufficient to activate the merchant's ability (and passive production where applicable) (Q11). Additional valid connections beyond the first do not increase production, purchase allowance, or offer variety. The condition model is generalized to test candidate connection edges, while preserving the Trading Post's South-only rule.
- **Status**: Approved (Q11)
- **Rationale**: Prevents overly restrictive connectivity constraints on multi-road tiles while keeping bonus mechanics binary and straightforward.

### D120: Fixed Orientation for Merchants (No Rotation)
- **Topic**: Rotation Governance
- **Decision**: All three merchant definitions possess a fixed orientation of 0° (Q12). They do not authorize alternative rotations, do not generate rotated orientation textures, and do not display rotation controls during construction or inspection. Road rotation rules introduced in D102 remain strictly limited to road tiles. Exactly three original graphical tile assets are required for I05.
- **Status**: Approved (Q12; confirms D102 boundaries)
- **Rationale**: Focuses art and gameplay scope on merchant mechanics and spatial placement constraints without multiplying asset variants prematurely.

### D121: Decoupled Passive Production and Commercial Abilities
- **Topic**: Tile Yields & Income Forecasting
- **Decision**: Passive turn-end gold production is structurally decoupled from activatable commercial abilities (Q13, Q14). Passive yields are defined as:
  - **General Market**: 0 ordinary gold.
  - **Materials Merchant**: 0 ordinary gold.
  - **Merchants Guild**: +2 ordinary gold per owner turn when road-connected (0 gold when disconnected).
  Guild production resolves during the end-of-turn resolution phase and is integrated into the HUD income forecast (`(+Y)`). No interest or connection count multipliers apply.
- **Status**: Approved (Q13, Q14)
- **Rationale**: Reflects thematic differences—the Guild generates passive guild dues while smaller specialized markets focus purely on transactional drafting.

### D122: Merchant Construction Costs
- **Topic**: Placement Economics
- **Decision**: Constructing a merchant from reserve requires deducting its designated `placement_cost` from the player's treasury upon placement (Q15):
  - **Materials Merchant**: 3 gold.
  - **General Market**: 4 gold.
  - **Merchants Guild**: 6 gold.
  Attempting to place a merchant without sufficient gold is rejected with explicit prioritized feedback pursuant to D108.
- **Status**: Approved (Q15)
- **Rationale**: Calibrates investment thresholds according to economic potency and edge versatility.

### D123: Production Catalog Purchase Prices
- **Topic**: Merchant Purchase Price Schedule
- **Decision**: Authoritative merchant purchase prices are established across all nine definitions in the I05 catalog (Q16):
  - **Roads** (`straight_road`, `road_curve`, `road_end`): 1 gold (placement cost 0).
  - **House** (`house`): 2 gold (placement cost 0).
  - **Trading Post** (`trading_post`): 2 gold (placement cost 4).
  - **General Market** (`general_market`): 2 gold (placement cost 4).
  - **Materials Merchant** (`materials_merchant`): 2 gold (placement cost 3).
  - **Bank** (`bank`): 3 gold (placement cost 8).
  - **Merchants Guild** (`merchants_guild`): 3 gold (placement cost 6).
  Existing I04 construction costs remain completely unchanged.
- **Status**: Approved (Q16)
- **Rationale**: Provides balanced transactional drafting fees that scale moderately with long-term strategic yield.

### D124: Merchant Inspection and Commercial Modal Flow
- **Topic**: User Interface & Ability Invocation
- **Decision**: Commercial interaction is initiated via the existing board tile inspection workflow (Q17). Left-clicking an owned, connected merchant outside placement mode displays its status in the sidebar along with an active « Consulter les offres » (« Consult Offers ») button. Activating the button opens a dedicated commercial modal displaying up to three proposals with artwork, name, purchase cost, construction cost, and real-time geometric compatibility. If the player has insufficient gold for the purchase price, the purchase button is disabled with explicit affordability feedback. Inspecting opposing merchants or inspecting during end-of-turn resolution remains strictly read-only.
- **Status**: Approved (Q17)
- **Rationale**: Harmonizes ability access with established inspection interactions, avoiding cluttered board controls while providing rich transactional clarity.

### D125: Permanent Compact Board Ability Indicator
- **Topic**: Visual Status & Ability Readiness
- **Decision**: Placed merchant tiles feature a compact, permanent ability status indicator on the board presentation, independent of the player ownership banner (Q18):
  - **Green**: Ability available and ready for use this owner turn.
  - **Gray**: Ability already successfully used during the current owner turn.
  - **Amber**: Ability inactive because the road connection condition is unsatisfied.
  The indicator remains clearly legible against pixel art textures without obscuring ownership identification or tile features.
- **Status**: Approved (Q18)
- **Rationale**: Gives players immediate board-level situational awareness regarding available commercial actions without requiring manual tile-by-tile inspection.

### D126: Uniform Random Offer Sampling Without Replacement
- **Topic**: Merchant Drafting Mechanics
- **Decision**: Merchant offer generation executes uniform random sampling without replacement from the merchant's declared catalog (Q19). Up to three distinct offers are presented. When a catalog contains three or fewer definitions (as with the Materials Merchant and Merchants Guild), all distinct definitions are offered without duplicates. Offer generation is strictly independent of current player gold, placement allowance, or board compatibility. No anti-blocking algorithms, weighted probabilities, rarity tiers, or paid rerolls are introduced.
- **Status**: Approved (Q19; extends D099 principles)
- **Rationale**: Preserves transparent, deterministic board-game fairness across all drafting mechanisms.

### D127: Scope Limitation for Iteration I05
- **Topic**: Iteration Boundary & Feature Governance
- **Decision**: Iteration I05 is strictly restricted to implementing the three merchant archetypes, their declarative catalogs, road connectivity conditions, commercial purchase transactions, board indicators, and associated UI/inspection flows (Q20). Explicitly excluded: extra placement allowances, reserve expansions beyond 6 slots, military or religious mechanics, alternative currencies, merchant tile rotation, tile rarity classifications, and persistent progression/unlocking systems. The final playable catalog contains exactly nine definitions.
- **Status**: Approved (Q20)
- **Rationale**: Protects development focus and ensures delivery of a robust, fully validated playable milestone adhering to the Gameplay First principle.

### D128: Historical Decision Reconciliation for I05
- **Topic**: Architecture Harmonization & Decision Consistency
- **Decision**: Formally reconciles prior decisions with I05 mechanics:
  - **D037 (Tile Acquisition and Merchants)**: Confirmed and operationalized; standard turn draw remains free, while merchants provide paid drafting from thematic catalogs.
  - **D040 (Merchant Specialization)**: Operationalized via declarative `merchant_catalog_ids`.
  - **D041 (Tile Abilities)**: Operationalized for merchant purchasing; generic ability scripting engines remain deferred.
  - **D048 (Ability Activation Delay)**: Clarified; newly constructed merchants are immediately available once road-connected.
  - **D049 (Ability Usage Frequency)**: Operationalized as 1 purchase per merchant instance per owner turn.
  - **D070 (Free Drawing and Paid Placement)**: Reaffirmed; drawing is free, placement is paid, merchant acquisition is paid via separate purchase price.
  - **D099 (Remove Anti-Blocking Guarantee)**: Reaffirmed; merchant offer generation uses pure uniform sampling without anti-blocking logic.
  - **D100 (Discard Only Through Full-Reserve Replacement)**: Extended to permit replacement during merchant purchases in ACTIONS phase; standalone discard remains prohibited.
  - **D102 (Selective Pre-Placement Rotation)**: Reaffirmed; rotation applies exclusively to road tiles; merchants are fixed at 0°.
- **Status**: Approved
- **Rationale**: Maintains a unified, unambiguous canonical record across iterative development stages.

### D129: Three Accumulated and Spendable Resources
- **Topic**: Resources and Win Conditions
- **Decision**: Introduce three independent integer resources: Gold, Military power, and Faith.
- **Status**: Approved
- **Rationale**: Gold supports commercial purchases and construction. Military power and Faith progress toward corresponding victory thresholds, with future use for destruction and conversion mechanics. All three resources can already participate in construction costs under D140.

### D130: Configurable Victory Thresholds
- **Topic**: Win Conditions
- **Decision**: Each resource has an independent configurable victory threshold, defaulted to 100.
- **Status**: Approved
- **Rationale**: Allows for flexible campaign configurations and independent balancing of the three paths.

### D131: Multiple Simultaneous Victory Paths
- **Topic**: Win Conditions
- **Decision**: Evaluate all three victory conditions after the complete authoritative end-of-turn resolution. A player wins when at least one resource balance reaches or exceeds its threshold.
- **Status**: Approved
- **Rationale**: Supports all seven combinations without arbitrary priority.

### D132: Minimal Catalog Extension
- **Topic**: Tile Definitions
- **Decision**: Add exactly two new tile definitions: `barracks` and `church`.
- **Status**: Approved
- **Rationale**: Provides the minimal foundation for the Military and Religious paths without overcomplicating the catalog.

### D133: Initial Costs and Production for New Tiles
- **Topic**: Tile Balancing
- **Decision**: Barracks costs 3g and produces +2 military per turn. Church costs 3g and produces +2 faith per turn. Both are eligible for immediate production.
- **Status**: Approved
- **Rationale**: Initial baseline for balancing.

### D134: Unconditional Production and Tile Topology
- **Topic**: Tile Characteristics
- **Decision**: Both new buildings have four Grass edges, fixed orientation 0, and require no road connection for production.
- **Status**: Approved
- **Rationale**: Keeps implementation minimal as rotation provides no functional benefit for these 4xGrass definitions.

### D135: Draft and Merchant Catalog Integration
- **Topic**: Commercial Interactions
- **Decision**: Add both definitions to the standard free draft catalog and the General Market merchant catalog.
- **Status**: Approved
- **Rationale**: Expands available strategies without breaking the specialized merchant catalogs.

### D136: Merchant Purchase Prices
- **Topic**: Tile Balancing
- **Decision**: Purchase price of 2 gold for both Barracks and Church.
- **Status**: Approved
- **Rationale**: Separates the drafting cost from the placement cost, maintaining the I05 economic model.

### D137: Three-Resource HUD
- **Topic**: UI/UX
- **Decision**: Display the three resources horizontally within each player's dedicated HUD, keeping player identification colors independent from resource colors.
- **Status**: Approved
- **Rationale**: Provides clear real-time visibility into all three victory progress tracks simultaneously.

### D138: End-of-Turn Production Ordering
- **Topic**: Resolution Phase
- **Decision**: Preserve the existing authoritative sequence: ordinary production -> bank interest -> victory evaluation.
- **Status**: Approved
- **Rationale**: Ensures deterministic resolution and bounded animation duration without a generic effect-priority framework.

### D139: Resource Identity and Feedback
- **Topic**: Art and Feedback
- **Decision**: Establish distinct visual identities: Gold (golden, coin), Military (red, swords), Faith (purple, religious icon). Apply uniformly across the UI and spending/production pops.
- **Status**: Approved
- **Rationale**: Ensures immediate visual comprehension and generalizes the I05 floating resource feedback.

### D140: Multi-Resource Costs and Production
- **Topic**: Resource Mechanics
- **Decision**: A tile construction cost and production may contain one or multiple resources. Deductions are atomic, and rejected placements do not mutate state.
- **Status**: Approved
- **Rationale**: Establishes a scalable typed resource representation capable of supporting mixed costs without parallel systems.

### D141: Gold-Only Merchant Purchases
- **Topic**: Economy
- **Decision**: Merchant purchases remain exclusively denominated in gold.
- **Status**: Approved
- **Rationale**: Preserves the specialized role of gold as the primary commercial currency.

### D142: Personalized Victory Presentation
- **Topic**: Presentation
- **Decision**: Provide a shared victory presentation component with configurable visual themes and composable pillar-specific elements.
- **Status**: Approved
- **Rationale**: Unifies the victory screen while supporting distinctive identities for simultaneous victory paths.

### D143: Adaptive Production Presentation
- **Topic**: Resolution Phase and Animation
- **Decision**: Replace sequential production presentation with an overlapping adaptive cascade for ordinary production pops, followed by a short Bank interest wave. Resource counters progress monotonically via single-writer tweens per resource, bounded to a maximum presentation duration of 2.5 seconds at normal animation scale.
- **Status**: Approved
- **Rationale**: Eliminates noticeable animation delays when many productive tiles are present while preserving authoritative domain record calculation order, integer rounding, and final balances.

### D144: Province Topology
- **Topic**: Territorial Board Partitioning
- **Decision**: The board is partitioned into provinces of irregular shapes and variable sizes. Every board cell belongs to exactly one province. Each province must be orthogonally connected. Overlapping provinces, unassigned cells, and disconnected province fragments are strictly prohibited.
- **Status**: Approved
- **Rationale**: Replaces uniform single-cell competition with organic, intermediate regional objectives while guaranteeing mathematical completeness and unambiguous cell ownership.

### D145: Predefined Map Partition
- **Topic**: Map Layout & Data Architecture
- **Decision**: Province layouts are predefined and associated with the selected map. Iteration I07 introduces exactly one reference map. Procedural province generation is explicitly out of scope.
- **Status**: Approved
- **Rationale**: Ensures reproducible, testable, hand-crafted strategic balance and predictable visual boundaries for initial regional mechanics.

### D146: Variable Province Sizes
- **Topic**: Regional Gameplay Diversity
- **Decision**: The reference map contains small, medium, and large provinces. Province sizes must provide different strategic objectives, completion difficulties, and reward opportunities.
- **Status**: Approved
- **Rationale**: Creates varied tactical pacing: small provinces offer early contestation, while larger provinces demand sustained expansion and yield greater strategic leverage.

### D147: Recurring Provincial Rewards
- **Topic**: Regional Production Mechanics
- **Decision**: A productive province generates Gold, Military Power, Faith, or a combination of these resources. Rewards are credited during each eligible owner end-turn resolution. There is no immediate or one-time conquest reward.
- **Status**: Approved
- **Rationale**: Encourages long-term territorial stewardship and continuous defense over transient capture-and-abandon playstyles.

### D148: Individually Configurable Rewards
- **Topic**: Regional Balance & Declarative Data
- **Decision**: Each province has its own declarative reward configuration. Province size is the primary balancing factor, but location and completion difficulty may also influence reward values. No mandatory runtime formula based on size is enforced.
- **Status**: Approved
- **Rationale**: Allows hand-tuned strategic variety, thematic territorial specialization, and asymmetrical regional incentives.

### D149: Specialized and Mixed Provinces
- **Topic**: Multi-Resource Economics
- **Decision**: A province may produce a single resource or any combination of the three supported resources (Gold, Military Power, Faith). Reuses the existing typed resource model.
- **Status**: Approved
- **Rationale**: Deepens player strategic options, allowing specialized paths or synergistic hybrid development across all three victory pillars.

### D150: Absolute-Majority Control
- **Topic**: Territorial Control Evaluation
- **Decision**: A player controls a province immediately when they own strictly more than 50% of all its cells. The denominator is the total number of province cells, not the number of occupied cells. If no player satisfies this condition, the province remains neutral. Ties do not grant control. The required ownership count is `floor(province_cell_count / 2) + 1`. This decision supersedes the earlier full-occupancy control requirement in D038.
- **Status**: Approved (Supersedes D038 control trigger)
- **Rationale**: Rewards players for securing decisive mathematical dominance before the province is completely full, creating tension and race conditions.

### D151: Production Activation
- **Topic**: Regional Yield Activation
- **Decision**: A controlled province becomes productive only when every constituent cell is occupied (by any player). Cells may be occupied by any combination of players. Control and production eligibility are evaluated independently: a province may be controlled but inactive until fully filled. Production is credited during the controlling player's end-turn resolution, never immediately upon activation.
- **Status**: Approved
- **Rationale**: Separates political dominance from full economic realization. Even minority tiles placed by an opponent contribute to filling the province, enabling mutual tactical friction.

### D152: Production Resolution Order
- **Topic**: End-of-Turn Phase Sequencing
- **Decision**: The authoritative end-turn resolution sequence is: (1) Ordinary building production, (2) Eligible provincial production, (3) Due bank interest, (4) Evaluation of all victory conditions, (5) Turn transition or victory presentation. Provincial Gold production contributes to the balance used for bank interest calculations. All resource forecasts must purely include eligible provincial production without mutating match state.
- **Status**: Approved
- **Rationale**: Integrates regional yields into the established deterministic resolution pipeline (D138) while allowing provincial gold to compound bank interest.

### D153: Territorial Presentation
- **Topic**: Visual Identity & Board Readability
- **Decision**: Province boundaries remain identifiable on the board. Replace individual ownership borders with continuous external boundaries around orthogonally connected same-owner tiles. Remove permanent player-number squares from occupied tiles while preserving owner identification in tile inspection. In campaign view: keep building illustrations fully visible, display ownership boundaries in player colors, display discreet province boundaries, and apply subtle controller-based province tinting. Coincident province and ownership boundaries must remain visually distinguishable. **Amendment (I07-P04-F01)**: Campaign province boundaries use a dual-stroke treatment (dark continuous 4.5px backing stroke + light warm-neutral 2.5px dashed foreground stroke) ensuring high-contrast visibility against grass, buildings, and tints.
- **Status**: Approved
- **Rationale**: Drastically reduces visual clutter on developed boards, unifies contiguous territories, and emphasizes large-scale territorial shapes over repetitive per-cell badges.

### D154: Two Board Visualization Modes
- **Topic**: User Interface & Board Views
- **Decision**: Provide two complementary visualization modes sharing the same board, match state, and camera: (1) Campaign view: default operational view with full pixel-art building illustrations, construction, and discreet provincial borders; (2) Province view: strategic consultation view highlighting province shapes, control, rewards, and occupation progress. View switching is presentation-only and does not mutate match state or consume actions. **Amendment (I07-P04-F01)**: In Province view, instead of completely replacing the board with opaque fills, terrain contribution is preserved at reduced intensity (~25%) and buildings at reduced opacity (~22%) as geographic landmarks beneath visually dominant province controller fills. Switching between views features a smooth 220ms blend transition that preserves camera position, zoom, and framing.
- **Status**: Approved
- **Rationale**: Grants the player an uncluttered strategic overview of the political map without sacrificing operational tactical detail during active construction, while preserving visual continuity across views.

### D155: Province Color Semantics
- **Topic**: Color Standards & Thematic Separation
- **Decision**: Province background color strictly represents territorial control: Player 1 (Blue), Player 2 (Red), Neutral (neutral tint). Resource types are represented independently through existing resource icons and colors. Mixed-resource provinces display all non-zero reward components. Province background color must never represent reward types.
- **Status**: Approved
- **Rationale**: Prevents visual ambiguity between political dominance and economic reward types.

### D156: Segmented Occupation Indicator
- **Topic**: Regional Status Display
- **Decision**: Display a compact segmented occupation bar for provinces in province view. The bar displays Player 1 owned cells, Player 2 owned cells, and empty cells, with a majority threshold indicator and readable ownership information. It must clearly distinguish exactly 50% ownership from an absolute majority. **Amendment (I07-P04-F01)**: Replaces permanent floating cards for all provinces with a single reusable contextual hover card and cell/contour highlight over the hovered province. Persistent inspection upon click remains authoritative in the sidebar.
- **Status**: Approved
- **Rationale**: Provides instant mathematical clarity on contestation status, majority margins, and remaining empty cells needed for activation while avoiding board clutter.

### D157: Polished Production Activation Feedback
- **Topic**: Presentation & Juice
- **Decision**: When a province transitions to productive state (100% cells occupied under majority control), trigger an expressive graphical animation highlighting all constituent tiles (including opponent tiles), featuring a luminous wave originating from the triggering tile, boundary emphasis, and reward reveal (~1.5s duration). The effect is non-blocking, does not force camera movement, and credits no resources immediately.
- **Product Owner refinement (I07-P05-F01)**: Replace the luminous wave treatment with a warm impulse, a cascading lift of all actual province tile illustrations (including opposing tiles), and a coordinated settle with exact external boundary emphasis. Reveal the existing localized per-turn rewards before cleanup at approximately 1.6 seconds.
- **Status**: Approved (Formally approved by Product Owner in I07-P05-F01 with 5/5 visual checks passed)
- **Rationale**: Celebrates a major milestone of regional activation with high game-feel juice while preserving gameplay decoupling and player agency.

### D158: Recurring Provincial Production Feedback
- **Topic**: Production Cascade Presentation
- **Decision**: During end-turn production, briefly illuminate each productive province and display its gains at a representative location within its territory. Mixed-resource rewards remain individually identifiable. Provincial feedback is restrained compared to activation and integrates cleanly into the existing adaptive production cascade within the <= 2.5s budget (D143).
- **Status**: Approved
- **Rationale**: Keeps recurring turns fast and readable while clearly attributing provincial yields to their geographic origin.

### D159: Turn-Start Visualization Mode
- **Topic**: UI Flow & Operational Reset
- **Decision**: Automatically return to campaign view at the beginning of every new player turn. Switching visualization modes is strictly presentation-only and must not mutate match state, consume actions, or alter RNG state. A permanent view toggle selector and optional `V` keyboard shortcut are provided.
- **Status**: Approved
- **Rationale**: Guarantees that players always begin their active turn in the operational view where construction and drafting take place, preventing mode disorientation.

### D160: Reference Province Map
- **Topic**: Map Specification
- **Decision**: The existing 12 × 12 reference board contains exactly twelve predefined provinces of irregular shapes and variable sizes: four small provinces (~20 cells combined), five medium provinces (~55 cells combined), and three large provinces (~69 cells combined), summing to all 144 cells. Symmetrical accessibility is preserved for Player 1 starting at (0, 5) and Player 2 starting at (11, 5), favoring accessible smaller provinces near starting areas and high-value larger provinces toward central contested zones.
- **Status**: Approved
- **Rationale**: Balances early accessible expansion with high-stakes mid-to-late game central friction on a fixed, hand-crafted map.

### D161: Significant Provincial Rewards
- **Topic**: Strategic Balancing
- **Decision**: Provincial rewards provide meaningful strategic incentives without rendering ordinary building production irrelevant. Recommended initial total production ranges per eligible turn: Small (2–3 units), Medium (4–7 units), Large (8–12 units). Each province declares its distribution across Gold, Military Power, and Faith.
- **Status**: Approved
- **Rationale**: Positions regional activation as an impactful strategic objective that accelerates victory progression while maintaining the foundational role of building placement.

### D162: Military and Religious Confrontation
- **Topic**: Confrontation Archetypes & Strategic Pillars
- **Decision**: Military confrontation destroys opponent tiles. Religious confrontation transfers opponent tiles to the attacking player without destroying their buildings. Gold supports development, military resources support destruction, and faith supports conversion.
- **Status**: Approved (Formalizes D038)
- **Rationale**: Differentiates the strategic roles of the three pillars: Gold fuels economic growth and construction, Military Power projects lethal destruction, and Faith projects territorial conversion and assimilation.

### D163: Tile-Based Offensive Abilities
- **Topic**: Confrontation Architecture & Action Origin
- **Decision**: Offensive actions originate strictly from active abilities attached to individual placed tiles. Power, range, activation cost, targeting rules, and cooldown belong to the ability definition. There is no global player-level attack action. Note: Implementing a single active ability per tile is an I08 operational simplification, not a permanent architectural restriction; future definitions may support multiple abilities.
- **Status**: Approved
- **Rationale**: Anchors offensive capability geographically on the board, requiring tactical placement and protection of military and religious infrastructure rather than abstract player-level spellcasting.

### D164: Independent Intrinsic Resistances
- **Topic**: Target Durability & Resilience
- **Decision**: Each tile definition has independent intrinsic military and religious resistance values. The original nonpersistent resistance model is superseded by D184.
- **Status**: Approved (Nonpersistent model superseded by D184)
- **Rationale**: Allows building types to have asymmetric vulnerability to military versus religious pressure (e.g. Barracks are tough against destruction but susceptible to faith, while Churches resist conversion but crumble to military force).

### D165: Deterministic Confrontation
- **Topic**: Resolution Model & Combat Certainty
- **Decision**: Offensive resolution is entirely deterministic. No random hit probability, critical hit, or random resistance calculation is introduced. The original binary comparison model is superseded by D184.
- **Status**: Approved (Binary model superseded by D184)
- **Rationale**: Preserves Triumvirat's deterministic strategy ethos, ensuring players can calculate attacks, defenses, and counter-moves with complete certainty.

### D166: Fixed Activation Cost
- **Topic**: Ability Economy
- **Decision**: Each offensive ability has a configurable fixed activation cost, independent of the selected target. Military attacks consume military resources. Religious attacks consume faith. Cost, power, and range are independent parameters.
- **Status**: Approved
- **Rationale**: Decouples resource expenditure from target attributes, ensuring clean, predictable cost accounting per activation.

### D167: Configurable Cooldown
- **Topic**: Action Pacing & Cooldown Tracking
- **Decision**: Cooldown is tracked independently for each placed tile instance and each offensive ability. Cooldown duration is configurable and measured in owner turns.
- **Status**: Approved
- **Rationale**: Prevents offensive spamming from a single building and encourages players to develop multiple offensive sites.

### D168: Initial Offensive Availability
- **Topic**: Construction Delay & Summoning Sickness
- **Decision**: Newly constructed offensive buildings cannot activate their offensive abilities during their construction turn. Their first activation becomes available on their next owner turn, independently of their nominal recurring cooldown.
- **Status**: Approved
- **Rationale**: Prevents surprise blitz attacks on the turn a building is placed, giving the opponent a turn to react or reinforce defenses.

### D169: Configurable Range Geometry
- **Topic**: Targeting Range & Geometry
- **Decision**: The target design supports configurable ability range geometries (Manhattan diamonds, Chebyshev squares, crosses, lines, cones, rings). I08 implements only Manhattan diamond geometry. Unused geometries or generalized geometry frameworks are deferred.
- **Status**: Approved
- **Rationale**: Keeps grid distance calculation simple and intuitive (Manhattan distance $|x_1 - x_2| + |y_1 - y_2| \le \text{range}$) while reserving future architectural extensibility.

### D170: Configurable Targeting Mode
- **Topic**: Target Cardinality
- **Decision**: The target design allows single-target, multiple-target, and area-target abilities. I08 implements single-target abilities only.
- **Status**: Approved
- **Rationale**: Focuses initial confrontation on precise tactical strikes without the UI and balance complexity of multi-target or area-of-effect abilities.

### D171: Line of Sight
- **Topic**: Obstacle Rules
- **Decision**: The target design allows abilities with configurable line-of-sight requirements. I08 abilities do not require line of sight. Obstacle detection and line-of-sight algorithms are not implemented in I08.
- **Status**: Approved
- **Rationale**: Avoids premature raycasting or pathfinding complexity across irregular board structures.

### D172: Independent Territories and Enclaves
- **Topic**: Territorial Topology & Supply Rules
- **Decision**: Disconnected territories remain fully functional. No connection to a capital, starting house, supply network, or original territory is required. Players can expand from any owned tile, subject to normal placement rules. Territorial fragmentation does not cause cascading destruction, ownership loss, or production penalties. Province states must be recalculated after relevant territorial mutations. D196 subsequently restricts offensive targeting to territorial frontiers.
- **Status**: Approved
- **Rationale**: Prevents catastrophic cascading eliminations from a single severed road or building, keeping fragmented matches playable and deep.

### D173: Starting House Vulnerability
- **Topic**: Starting Tile Rules
- **Decision**: Starting houses follow ordinary resistance and confrontation rules with no special immunity. Losing the starting house does not eliminate a player while other owned tiles remain.
- **Status**: Approved
- **Rationale**: Symmetrical rules without special exemptions for home tiles; elimination is tied solely to total territorial extinction (D174).

### D174: Territorial Elimination and Victory
- **Topic**: Win/Loss Conditions
- **Decision**: A player is immediately and permanently eliminated when losing their last owned tile. The last remaining player wins through territorial victory. Territorial victory is a fourth victory path, not a fourth resource. Elimination and territorial victory are evaluated immediately after offensive resolution. Existing resource-based victory evaluation remains unchanged.
- **Status**: Approved
- **Rationale**: Establishes complete territorial annihilation as a decisive sudden-death outcome alongside the three cumulative resource victory paths.

### D175: Conversion State Preservation
- **Topic**: Religious Conversion Semantics
- **Decision**: A converted tile retains its tile definition, coordinates, orientation, intrinsic resistance values, existing production cycle progress, and existing natural recovery cycle progress. Ownership changes immediately. Conversion requires no acquisition or construction payment. The converted tile may produce resources for its new owner during that owner's current end-turn resolution, provided normal production conditions are satisfied. Offensive and merchant active abilities become unavailable until the new owner's next turn. Province control and production eligibility are recalculated immediately. Gauge-specific conversion rules are defined by D191.
- **Status**: Approved
- **Rationale**: Balances the high faith investment of conversion by delivering an intact, functional asset to the converter while imposing a 1-turn cooldown on weaponized abilities.

### D176: Destruction and Cell Availability
- **Topic**: Military Destruction Semantics
- **Decision**: A destroyed building is permanently removed. Its cell becomes neutral and empty immediately. The cell may be used for subsequent construction during the same turn if all normal placement conditions and quotas are satisfied. No persistent ruins or blocked-cell mechanics are introduced. Affected production conditions, defensive protections, territorial frontiers, province states, and elimination status must be recalculated immediately. Temporary visual debris has no gameplay effect.
- **Status**: Approved
- **Rationale**: Keeps board rules clean and dynamic, opening contested gaps for counter-construction and territorial reclaiming.

### D177: Passive Defensive Abilities
- **Topic**: Defensive Fortifications
- **Decision**: Defensive buildings can grant military resistance, religious resistance, or both to allied tiles within a configurable range. Defensive bonuses are passive and automatic, requiring no activation cost.
- **Status**: Approved
- **Rationale**: Provides a peaceful, preventative countermeasure against hostile attacks and conversions without requiring turn-by-turn management.

### D178: Additive Defensive Bonuses
- **Topic**: Protection Stacking
- **Decision**: All applicable defensive bonuses are additive. Military and religious bonuses are calculated independently. There is no gameplay stacking cap in I08. Protection must be recalculated immediately when relevant buildings are constructed, destroyed, or converted.
- **Status**: Approved
- **Rationale**: Rewards players for overlapping protective bastions while maintaining deterministic, transparent arithmetic.

### D179: Configurable Self-Protection
- **Topic**: Defensive Aura Target Rules
- **Decision**: A defensive ability can be configured to protect its own source tile. Default behavior is no self-protection. Other allied defensive buildings may protect the source tile normally.
- **Status**: Approved
- **Rationale**: Prevents defensive buildings from being self-reinforcing fortresses unless explicitly designed as such, encouraging mutual coverage networks.

### D180: I08 Catalog Scope
- **Topic**: Tile Catalog Extension
- **Decision**: Expand the existing catalog from 11 to 13 tile definitions. Existing Barracks and Churches retain their production abilities and gain offensive abilities. Introduce only two new buildings: `watchtower` (Tour de garde, military defense) and `monastery` (Monastère, religious defense). Both are purely defensive buildings in I08. No additional tile definitions are required.
- **Status**: Approved
- **Rationale**: Minimal surgical catalog expansion ensuring clear thematic alignment: Barracks/Watchtower for Military, Church/Monastery for Faith.

### D181: Initial Offensive Building Parameters
- **Topic**: Offensive Balancing
- **Decision**: Barracks: Acquisition 2g, Construction 3g, Production +2 Military, Ability: Military attack, Power 2, Range 2 (Manhattan), Target: Single, Cost 5 Military, Cooldown 2 owner turns, No line of sight. Church: Acquisition 2g, Construction 3g, Production +2 Faith, Ability: Religious influence, Power 2, Range 2 (Manhattan), Target: Single, Cost 8 Faith, Cooldown 3 owner turns, No line of sight. Initial balancing parameters, not competitive guarantees.
- **Status**: Approved
- **Rationale**: Establishes initial operational parameters for the two offensive buildings reflecting the higher value of conversion over destruction.

### D182: Initial Defensive Building Parameters
- **Topic**: Defensive Balancing
- **Decision**: Watchtower: Acquisition 3g, Construction 5g, Production None, Military protection +2, Religious protection 0, Range 1 (Manhattan), Self-protection No, 4 Grass edges, Fixed orientation. Monastery: Acquisition 3g, Construction 5g, Production None, Military protection 0, Religious protection +2, Range 1 (Manhattan), Self-protection No, 4 Grass edges, Fixed orientation. Range 1 protects the four orthogonally adjacent allied cells.
- **Status**: Approved
- **Rationale**: Protects immediate neighboring tiles against standard attacks of Power 2, requiring coordinated or repeated offensive strikes to break through.

### D183: Intrinsic Resistance Catalog
- **Topic**: Tile Resilience Data
- **Decision**: Authoritative intrinsic resistance values for all 13 tiles: house (1/1), straight_road (1/1), road_curve (1/1), road_end (1/1), trading_post (1/2), bank (2/2), general_market (1/2), materials_merchant (2/1), merchants_guild (2/2), barracks (3/1), church (1/3), watchtower (3/1), monastery (1/3). Format: (Military resistance / Religious resistance). Roads are valid confrontation targets. All resistance values are initial balancing parameters.
- **Status**: Approved
- **Rationale**: Provides differentiated resilience where economic/infrastructure tiles are fragile, military structures resist destruction, and religious structures resist conversion.

### D184: Persistent Cumulative Confrontation Damage
- **Topic**: Health & Loyalty Model
- **Decision**: Replace the original binary resistance model with two independent persistent gauges per tile instance: Physical Integrity and Religious Loyalty. Maximum physical integrity equals intrinsic military resistance plus applicable military protection bonuses. Maximum religious loyalty equals intrinsic religious resistance plus applicable religious protection bonuses. A military attack subtracts its power from current physical integrity. A religious attack subtracts its power from current religious loyalty. Values are clamped at zero. Physical integrity reaching zero causes destruction. Religious loyalty reaching zero causes conversion. Damage persists between turns. The two gauges do not directly affect each other.
- **Status**: Approved (Supersedes D164 & D165 nonpersistent models)
- **Rationale**: Replaces all-or-nothing binary attacks with cumulative attrition, siege mechanics, and multi-turn tactical wear.

### D185: Natural and Paid Recovery
- **Topic**: Restoration Mechanics
- **Decision**: Both gauges support configurable natural recovery and paid recovery. Recovery rules are independent for physical integrity and religious loyalty.
- **Status**: Approved
- **Rationale**: Allows players to stabilize damaged structures either passively through time or actively by spending resources.

### D186: Recovery Resources
- **Topic**: Repair Currencies
- **Decision**: Physical repairs consume Gold. Religious loyalty restoration consumes Faith.
- **Status**: Approved
- **Rationale**: Thematically aligns physical construction/masonry with Gold treasury, and spiritual loyalty/orthodoxy with accumulated Faith.

### D187: Configurable Per-Point Recovery Costs
- **Topic**: Recovery Economy
- **Decision**: Recovery cost per point is configurable per tile definition. Initial values for all 13 tile definitions: Physical integrity costs 3 Gold per restored point; Religious loyalty costs 5 Faith per restored point. The player selects the number of points to restore, from one to the current missing amount. Recovery is immediate.
- **Status**: Approved
- **Rationale**: Sets meaningful recovery costs preventing cheap instantaneous healing while allowing granular per-point restoration.

### D188: Paid Recovery Frequency
- **Topic**: Repair Quotas & Limitations
- **Decision**: Paid recovery has no global quota, per-tile quota, or cooldown. Players may repair multiple buildings or restore the same gauge repeatedly, subject to available resources and missing points. Paid recovery does not consume construction allowance.
- **Status**: Approved
- **Rationale**: Treats repairs as an uninhibited economic transaction constrained solely by available treasury and faith.

### D189: Natural Recovery Parameters
- **Topic**: Passive Healing Rates
- **Decision**: Natural recovery amount and periodicity are independently configurable for each gauge. A recovery amount of zero disables natural recovery for that gauge. Initial configuration: Roads (Disabled for both); House, Trading Post, Bank, General Market, Materials Merchant, Merchants Guild (+1 every 4 owner turns for both); Barracks and Watchtower (Physical +1 every 3 owner turns, Loyalty +1 every 4 owner turns); Church and Monastery (Physical +1 every 4 owner turns, Loyalty +1 every 3 owner turns).
- **Status**: Approved
- **Rationale**: Simulates passive institutional maintenance where military sites repair faster physically and religious sites recover spiritual loyalty faster.

### D190: Gauge Behavior When Protection Changes
- **Topic**: Protection Dynamics
- **Decision**: When a protection bonus changes, preserve current gauge points and clamp them to the new effective maximum. Increasing maximum resistance does not automatically restore current points. Reducing maximum resistance must not indirectly destroy or convert a building. Apply independently to both gauges. Example: Current integrity 2/3; new protection increases maximum to 5; resulting integrity is 2/5 (not 4/5 or 5/5).
- **Status**: Approved
- **Rationale**: Prevents defensive buildings from granting free instant healing upon placement, and prevents defensive aura loss from triggering instant deaths.

### D191: Gauge Behavior After Conversion
- **Topic**: Post-Conversion Reset
- **Decision**: Conversion preserves current physical integrity, clamped to the new owner's effective maximum. Religious loyalty is fully restored to its new effective maximum. Recalculate defensive protections according to the new ownership state. Apply D175 for all other preserved or reset state.
- **Status**: Approved
- **Rationale**: Reflects that conversion changes hearts and minds (loyalty fully renewed for the converting player) but does not magically repair cracked masonry or physical damage.

### D192: Independent Natural Recovery Cycles
- **Topic**: Cycle Tracking & Persistence
- **Decision**: Natural recovery cycles are persistent per tile instance and per gauge. Cycles start at construction and progress during owner turns, even when the corresponding gauge is full. Attacks and paid recovery do not reset natural recovery cycles. Conversion preserves recovery cycle progress. Recovery exceeding the effective maximum is discarded.
- **Status**: Approved
- **Rationale**: Ensures deterministic, clockwork recovery cycles unaffected by transient combat interactions.

### D193: Natural Recovery Timing
- **Topic**: Turn-Start Processing
- **Decision**: Natural recovery is processed at the beginning of the owner's turn, before standard drafting and player actions, alongside offensive cooldown updates. Existing end-turn production ordering remains unchanged.
- **Status**: Approved
- **Rationale**: Delivers recovered points and refreshed abilities to the player right as their action phase begins.

### D194: Owner-Turn Counting
- **Topic**: Turn Semantics & Interval Counting
- **Decision**: Construction or activation turn T0 is excluded from subsequent cooldown and natural recovery interval counting. A recurring interval of N owner turns becomes due at T0 + N. Example for a barracks constructed on its owner's turn 1: First offensive activation on turn 2; if activated on turn 2, next activation on turn 4; first natural physical recovery on turn 4, subsequent on turns 7, 10; first natural loyalty recovery on turn 5. Converted offensive abilities become available on the new owner's next turn. Existing bank production cycle semantics remain unchanged.
- **Status**: Approved
- **Rationale**: Provides uniform mathematical clarity on timing intervals across all cyclic gameplay systems.

### D195: Independent Offensive Activation Allowances
- **Topic**: Action Phase Allowances
- **Decision**: There is no global offensive action quota. Each available offensive ability may be activated independently. Offensive actions do not consume construction allowance. Players may combine construction, merchant purchases, repairs, and offensive actions during the same action phase.
- **Status**: Approved
- **Rationale**: Permits multi-front offensives when a player has developed and funded multiple offensive assets.

### D196: Territorial Frontier Targeting
- **Topic**: Targeting Constraints & Frontlines
- **Decision**: An offensive target must satisfy all of the following: (1) Occupied by an opponent; (2) Within the offensive ability's configured range; (3) Within the offensive ability's configured geometry; (4) Orthogonally adjacent to at least one tile owned by the attacking player. The adjacent allied tile does not need to be the offensive source. Empty cells and allied tiles are invalid targets. Line of sight is not required. Disconnected allied territories may establish independent offensive frontiers.
- **Status**: Approved (Restricts D172)
- **Rationale**: Enforces tactical frontlines and territorial contact: you cannot bombard deep enemy territory unless your borders actually reach it, creating realistic siege lines.

### D197: Immediate Frontier Updates
- **Topic**: Dynamic Frontline Recalculation
- **Decision**: Offensive frontiers and target eligibility are recalculated immediately after every relevant board mutation. Construction, destruction, and conversion can change accessible targets during the same turn. Already available offensive abilities may exploit newly accessible targets immediately. Newly constructed or converted offensive buildings remain subject to their initial activation delay.
- **Status**: Approved
- **Rationale**: Allows tactical chain plays (e.g. building a road toward an enemy bastion immediately unlocks an adjacent target for a nearby existing barracks).

### D198: Offensive Interaction Workflow
- **Topic**: User Interface & Control Flow
- **Decision**: Activate offensive abilities from the existing placed-tile inspection panel. Workflow: (1) Select allied offensive building; (2) Inspect ability parameters and availability; (3) Activate ability via contextual button; (4) Display range and valid targets on campaign board; (5) Preview consequences when hovering a valid target; (6) Confirm by left-clicking a valid target; (7) Cancel targeting with right-click or Escape. No global offensive mode button or separate context menus in I08. Reuse existing construction and merchant interaction patterns.
- **Status**: Approved
- **Rationale**: Seamlessly extends the established tile inspection and action workflow (D041, D083) without cluttering the main screen.

### D199: Detailed Deterministic Offensive Preview
- **Topic**: Pre-Attack Inspection
- **Decision**: Hovering a valid target previews: target's intrinsic resistance, applicable defensive protection, current and maximum relevant gauge, expected gauge after attack, expected points lost, activation cost, and deterministic outcome (damage, destruction, loyalty weakening, conversion). Preview is read-only, uses authoritative calculation rules, and must not mutate match state. Indirect strategic simulation (future production, province changes) is not implemented.
- **Status**: Approved
- **Rationale**: Eliminates guesswork and math errors, enabling informed, calculable strategic decisions.

### D200: Hybrid Building-State Presentation
- **Topic**: Board Visualization & Health Gauges
- **Decision**: Preserve pixel-art board readability: original illustration for intact buildings, discrete physical damage overlays, conditional red integrity gauges (displayed only when below effective maximum), discrete violet religious weakening effects, conditional violet loyalty gauges (displayed only when below effective maximum), compact protection indicators, and detailed numerical info in the inspection panel. Reusable graphical overlays are preferred over bespoke damaged illustrations for every definition. Readability of borders, provinces, merchants, and banks must be preserved.
- **Status**: Approved
- **Rationale**: Keeps healthy boards pristine while clearly highlighting damaged or weakened tiles without visual chaos.

### D201: Full Functionality Until Destruction or Conversion
- **Topic**: Degradation Rules
- **Decision**: Partial physical damage or loyalty weakening does not reduce resource production, offensive power or range, defensive bonuses, merchant functionality, territorial expansion capabilities, or province control and production eligibility. Buildings remain fully functional until destroyed or converted. Sabotage, production degradation, and temporary disabling are outside I08 scope.
- **Status**: Approved
- **Rationale**: Avoids fiddly fractional degradation math; structures function completely until they fall or convert.

### D202: Expressive Reusable Confrontation Feedback
- **Topic**: Audiovisual Juice & Game Feel
- **Decision**: I08 uses expressive generic animations and effects reusable across tile definitions: Military damage (localized impact, slight movement, sparks/dust, damage indicator), Military destruction (generic collapse, debris, dust, empty cell reveal), Religious weakening (violet energy, temporary illumination, loyalty loss indicator), Religious conversion (luminous transition, ownership change), and Recovery (positive feedback appropriate to gauge). Target durations: 400–600 ms nonterminal, 800–1200 ms terminal. No forced camera movement or global screen shake. Gameplay resolution remains authoritative and independent of presentation. Effects must clean up safely on restart. During the dedicated future polish phase, selected buildings or tile types may receive bespoke effects and custom animations.
- **Status**: Approved
- **Rationale**: Delivers punchy tactical feedback while maintaining high code reusability and decoupling presentation from authoritative logic.
