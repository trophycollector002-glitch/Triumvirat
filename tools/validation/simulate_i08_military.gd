extends SceneTree

## Automated Confrontation Simulation for I08-P02 (Corrected for I08-P02-F01).
## Executes the mandatory 13-step multi-turn scenario using exclusively public commands.
## Disclosed controlled test configuration: proposal_count = 11 (full catalog availability).

const MatchControllerScript = preload("res://src/core/match_controller.gd")
const MatchConfigScript = preload("res://src/core/match_config.gd")
const TileCatalogScript = preload("res://src/data/tile_catalog.gd")
const ResourceTypeScript = preload("res://src/core/resource_type.gd")
const ConfrontationServiceScript = preload("res://src/core/confrontation_service.gd")
const TileInstanceScript = preload("res://src/core/tile_instance.gd")


func _init() -> void:
	pass


func _initialize() -> void:
	_run_simulation.call_deferred()


func _run_simulation() -> void:
	print("============================================================")
	print("  Triumvirat I08-P02 — Playable Military Confrontation")
	print("============================================================\n")

	var engine: MatchController = MatchControllerScript.new()
	var config: MatchConfig = MatchConfigScript.new()
	config.proposal_count = 11
	config.enable_provinces = false
	if not engine.initialize_match(config):
		_fail("Failed to initialize match")
		return

	# --- Round 1: Turn 1 (Player 1) ---
	var t1: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t1, &"house", Vector2i(1, 5))
	if engine.begin_turn_resolution(t1) == null or not engine.complete_turn_resolution(t1):
		_fail("Turn 1 resolution failed")
		return
	if engine.get_player(1).gold != 2:
		_fail("P1 expected 2 gold after Round 1")
		return

	# --- Round 1: Turn 2 (Player 2) ---
	var t2: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t2, &"house", Vector2i(10, 5))
	if engine.begin_turn_resolution(t2) == null or not engine.complete_turn_resolution(t2):
		_fail("Turn 2 resolution failed")
		return

	# --- Round 2: Turn 3 (Player 1) ---
	var t3: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t3, &"house", Vector2i(2, 5))
	if engine.begin_turn_resolution(t3) == null or not engine.complete_turn_resolution(t3):
		_fail("Turn 3 resolution failed")
		return
	if engine.get_player(1).gold != 5:
		_fail("P1 expected 5 gold after Round 2")
		return

	# --- Round 2: Turn 4 (Player 2) ---
	var t4: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t4, &"house", Vector2i(9, 5))
	if engine.begin_turn_resolution(t4) == null or not engine.complete_turn_resolution(t4):
		_fail("Turn 4 resolution failed")
		return

	# --- Round 3: Turn 5 (Player 1) ---
	# P1 builds Barracks at (3, 5) (costs 3 gold). Cooldown starts at 1 (D168).
	var t5: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t5, &"barracks", Vector2i(3, 5))
	if engine.begin_turn_resolution(t5) == null or not engine.complete_turn_resolution(t5):
		_fail("Turn 5 resolution failed")
		return
	if engine.get_player(1).military != 2:
		_fail("P1 expected 2 military from Barracks")
		return

	# --- Round 3: Turn 6 (Player 2) ---
	var t6: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t6, &"barracks", Vector2i(8, 5))
	if engine.begin_turn_resolution(t6) == null or not engine.complete_turn_resolution(t6):
		_fail("Turn 6 resolution failed")
		return

	# --- Round 4: Turn 7 (Player 1) ---
	# P1 builds House at (4, 5).
	var t7: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t7, &"house", Vector2i(4, 5))
	if engine.begin_turn_resolution(t7) == null or not engine.complete_turn_resolution(t7):
		_fail("Turn 7 resolution failed")
		return
	if engine.get_player(1).military != 4:
		_fail("P1 expected 4 military after Round 4")
		return

	# --- Round 4: Turn 8 (Player 2) ---
	var t8: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t8, &"house", Vector2i(7, 5))
	if engine.begin_turn_resolution(t8) == null or not engine.complete_turn_resolution(t8):
		_fail("Turn 8 resolution failed")
		return

	# --- Round 5: Turn 9 (Player 1) ---
	# P1 builds House at (5, 5). P1 military reaches 6 (>= 5!).
	var t9: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t9, &"house", Vector2i(5, 5))
	if engine.begin_turn_resolution(t9) == null or not engine.complete_turn_resolution(t9):
		_fail("Turn 9 resolution failed")
		return
	if engine.get_player(1).military != 6:
		_fail("P1 expected 6 military after Round 5")
		return

	# --- Round 5: Turn 10 (Player 2) ---
	# P2 places target Barracks at (6, 5), adjacent to P1's road at (5, 5)!
	var t10: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t10, &"barracks", Vector2i(6, 5))
	if engine.begin_turn_resolution(t10) == null or not engine.complete_turn_resolution(t10):
		_fail("Turn 10 resolution failed")
		return

	var target: TileInstance = engine.get_tile(Vector2i(6, 5))
	if target == null or target.physical_integrity != 3:
		_fail("Target Barracks at (6, 5) must have 3 physical integrity")
		return

	# --- Round 6: Turn 11 (Player 1) ---
	# P1 places forward Barracks at (5, 4), adjacent to P1's road at (5, 5).
	# Distance from (5, 4) to (6, 5) is 2 <= 2 (in range!).
	var t11: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t11, &"barracks", Vector2i(5, 4))
	if engine.begin_turn_resolution(t11) == null or not engine.complete_turn_resolution(t11):
		_fail("Turn 11 resolution failed")
		return
	# P1 earned +2 + 2 = +4 military; total = 6 + 4 = 10 military
	if engine.get_player(1).military != 10:
		_fail("P1 expected 10 military after Round 6")
		return

	# --- Round 6: Turn 12 (Player 2) ---
	var t12: int = engine.get_turn_id()
	if not engine.resolve_acquisition_skip(2, t12):
		_fail("Turn 12 acquisition skip failed")
		return
	if engine.begin_turn_resolution(t12) == null or not engine.complete_turn_resolution(t12):
		_fail("Turn 12 resolution failed")
		return

	# --- Round 7: Turn 13 (Player 1) ---
	# Forward Barracks at (5, 4) is ready (cooldown 0).
	var t13: int = engine.get_turn_id()
	var forward_barracks: TileInstance = engine.get_tile(Vector2i(5, 4))
	if forward_barracks == null or forward_barracks.offensive_cooldown_turns != 0:
		_fail("Forward Barracks must have cooldown 0 on Turn 13")
		return

	# Step 6: Resolve acquisition phase before attacking
	if not engine.resolve_acquisition_skip(1, t13):
		_fail("Turn 13 acquisition skip failed")
		return

	# Preview attack
	var preview: Dictionary = ConfrontationServiceScript.preview_offensive_action(
		engine.get_board(), 1, Vector2i(5, 4), Vector2i(6, 5), engine.get_catalog()
	)
	if not preview.get("is_valid", false):
		_fail("Preview must be valid for Turn 13 attack")
		return
	if preview.get("current_gauge", 0) != 3 or preview.get("post_gauge", 0) != 1:
		_fail("Preview gauge calculation mismatch: expected 3 -> 1")
		return

	# Step 7 & 8: First attack against opponent Barracks at (6, 5)
	print("  -> Executing first attack (Power 2 against 3 integrity)...")
	var rev13: int = engine.get_board_revision()
	var gen13: int = engine.get_match_generation()
	if not engine.try_activate_offensive_ability(1, t13, Vector2i(5, 4), Vector2i(6, 5), rev13, gen13):
		_fail("First attack failed to execute")
		return

	target = engine.get_tile(Vector2i(6, 5))
	if target == null or target.physical_integrity != 1:
		_fail("Target Barracks integrity must be exactly 1 after first attack (got %s)" % (str(target.physical_integrity) if target != null else "null"))
		return
	print("  -> First attack succeeded: target integrity reduced to 1/3.")

	# Step 10: Verify cooldown restrictions (cannot attack again on same turn)
	if engine.try_activate_offensive_ability(1, t13, Vector2i(5, 4), Vector2i(6, 5)):
		_fail("Attack must be rejected while on cooldown")
		return

	if engine.begin_turn_resolution(t13) == null or not engine.complete_turn_resolution(t13):
		_fail("Turn 13 resolution failed")
		return

	# --- Round 7: Turn 14 (Player 2) ---
	# Step 9: Verify damage persistence across intervening turns
	target = engine.get_tile(Vector2i(6, 5))
	if target == null or target.physical_integrity != 1:
		_fail("Damage must persist on opponent turn")
		return
	var t14: int = engine.get_turn_id()
	if not engine.resolve_acquisition_skip(2, t14):
		_fail("Turn 14 acquisition skip failed")
		return
	if engine.begin_turn_resolution(t14) == null or not engine.complete_turn_resolution(t14):
		_fail("Turn 14 resolution failed")
		return

	# --- Round 8: Turn 15 (Player 1) ---
	# Cooldown decremented from 2 to 1 -> still cannot attack
	forward_barracks = engine.get_tile(Vector2i(5, 4))
	if forward_barracks == null or forward_barracks.offensive_cooldown_turns != 1:
		_fail("Forward Barracks cooldown must be 1 on Turn 15")
		return
	var t15: int = engine.get_turn_id()
	if not engine.resolve_acquisition_skip(1, t15):
		_fail("Turn 15 acquisition skip failed")
		return
	if engine.try_activate_offensive_ability(1, t15, Vector2i(5, 4), Vector2i(6, 5)):
		_fail("Attack must be rejected while cooldown is 1")
		return
	if engine.begin_turn_resolution(t15) == null or not engine.complete_turn_resolution(t15):
		_fail("Turn 15 resolution failed")
		return

	# --- Round 8: Turn 16 (Player 2) ---
	var t16: int = engine.get_turn_id()
	if not engine.resolve_acquisition_skip(2, t16):
		_fail("Turn 16 acquisition skip failed")
		return
	if engine.begin_turn_resolution(t16) == null or not engine.complete_turn_resolution(t16):
		_fail("Turn 16 resolution failed")
		return

	# --- Round 9: Turn 17 (Player 1) ---
	# Step 11: Retained sufficient military (P1 has >= 5 military)
	forward_barracks = engine.get_tile(Vector2i(5, 4))
	if forward_barracks == null or forward_barracks.offensive_cooldown_turns != 0:
		_fail("Forward Barracks must be ready on Turn 17 (cooldown 0)")
		return
	if engine.get_player(1).military < 5:
		_fail("P1 must have at least 5 military for second attack")
		return

	var t17: int = engine.get_turn_id()
	if not engine.resolve_acquisition_skip(1, t17):
		_fail("Turn 17 acquisition skip failed")
		return

	# Track damage reported on second attack
	var attack_events: Array[Dictionary] = []
	var destroyed_events: Array[Dictionary] = []
	engine.tile_attacked.connect(func(_src: Vector2i, _tgt: Vector2i, _pil: int, dmg: int, data: Dictionary = {}) -> void:
		attack_events.append({"damage": dmg, "data": data})
	)
	engine.tile_destroyed.connect(func(coords: Vector2i, p_owner: int, def_id: StringName, orient: int = 0) -> void:
		destroyed_events.append({"coords": coords, "owner": p_owner, "def_id": def_id, "orient": orient})
	)

	# Step 12: Execute second attack
	print("  -> Executing second attack (Power 2 against 1 integrity)...")
	var rev17: int = engine.get_board_revision()
	var gen17: int = engine.get_match_generation()
	if not engine.try_activate_offensive_ability(1, t17, Vector2i(5, 4), Vector2i(6, 5), rev17, gen17):
		_fail("Second attack failed to execute")
		return

	# Step 13: Verify actual damage of 1 and permanent target destruction
	if attack_events.is_empty() or attack_events[0].damage != 1:
		_fail("Second attack actual damage must be exactly 1 (got %s)" % (str(attack_events[0].damage) if not attack_events.is_empty() else "none"))
		return
	if destroyed_events.is_empty() or destroyed_events[0].coords != Vector2i(6, 5):
		_fail("Destroyed coordinates must be (6, 5)")
		return
	if engine.get_tile(Vector2i(6, 5)) != null:
		_fail("Target at (6, 5) must be permanently removed from board")
		return

	print("  -> Second attack succeeded: target Barracks permanently DESTROYED! (Actual damage: 1)")
	print("\n=== Mandatory Integration Scenario PASSED Cleanly ===\n")
	quit(0)


func _fail(message: String) -> void:
	printerr("SIMULATION FAILED: %s" % message)
	quit(1)


func _draft_and_place(engine: MatchController, player_id: int, turn_id: int, pick_id: StringName, coords: Vector2i) -> void:
	var props := engine.get_acquisition_proposals()
	var idx := props.find(pick_id)
	if idx == -1:
		_fail("%s not found in acquisition proposals" % pick_id)
		return
	if not engine.resolve_acquisition_pick(player_id, turn_id, idx):
		_fail("Failed to pick %s" % pick_id)
		return
	var slot := engine.get_player_reserve(player_id).find(pick_id)
	if slot == -1:
		_fail("%s not found in reserve" % pick_id)
		return
	var rev := engine.get_reserve_revision(player_id)
	if not engine.try_place_from_reserve(player_id, turn_id, coords, slot, rev):
		_fail("Failed to place %s at %s" % [pick_id, coords])
