extends SceneTree

## Automated Confrontation Simulation for I08-P02
## Simulates a deterministic military scenario using public MatchController commands.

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
	config.proposal_count = 13
	config.enable_provinces = false
	if not engine.initialize_match(config):
		print("FAILED to initialize match")
		quit(1)
		return

	# Force seed for repeatable drafting sequence if needed (not strictly needed with 13 proposals)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	engine.set_rng(rng)

	# --- SCENARIO SCRIPT ---
	# Player 1 starts at (0, 5)
	# Player 2 starts at (11, 5)

	# Round 1: Player 1 builds House at (1, 5)
	var t1: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t1, &"house", Vector2i(1, 5))
	engine.begin_turn_resolution(t1)
	engine.complete_turn_resolution(t1)

	# Round 1: Player 2 builds House at (10, 5)
	var t2: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t2, &"house", Vector2i(10, 5))
	engine.begin_turn_resolution(t2)
	engine.complete_turn_resolution(t2)

	# Round 2: Player 1 builds Barracks at (2, 5). Needs 3 Gold. P1 has 1 (base) + 1 (T1) = 2. Wait, 1 (base) + 1 (start house) + 1 (placed house) = 3 Gold.
	var t3: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t3, &"barracks", Vector2i(2, 5))
	engine.begin_turn_resolution(t3)
	engine.complete_turn_resolution(t3)

	# Round 2: Player 2 builds Bank at (9, 5)
	var t4: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t4, &"bank", Vector2i(9, 5))
	engine.begin_turn_resolution(t4)
	engine.complete_turn_resolution(t4)

	# Round 3: Player 1 builds House at (3, 5)
	var t5: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t5, &"house", Vector2i(3, 5))
	engine.begin_turn_resolution(t5)
	engine.complete_turn_resolution(t5)

	# Round 3: Player 2 builds House at (8, 5)
	var t6: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t6, &"house", Vector2i(8, 5))
	engine.begin_turn_resolution(t6)
	engine.complete_turn_resolution(t6)

	# Round 4: Player 1 expands to (4, 5)
	var t7: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t7, &"house", Vector2i(4, 5))
	engine.begin_turn_resolution(t7)
	engine.complete_turn_resolution(t7)

	# Round 4: Player 2 expands to (7, 5)
	var t8: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t8, &"house", Vector2i(7, 5))
	engine.begin_turn_resolution(t8)
	engine.complete_turn_resolution(t8)

	# Round 5: Player 1 expands to (5, 5)
	var t9: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t9, &"straight_road", Vector2i(5, 5))
	engine.begin_turn_resolution(t9)
	engine.complete_turn_resolution(t9)

	# Round 5: Player 2 expands to (6, 5) -- Meets P1!
	var t10: int = engine.get_turn_id()
	_draft_and_place(engine, 2, t10, &"house", Vector2i(6, 5))
	engine.begin_turn_resolution(t10)
	engine.complete_turn_resolution(t10)

	# Round 6: Player 1 Turn. P1 has a Barracks at (2, 5).
	# Distance from (2,5) to P2's house at (6,5) is |2-6| + |5-5| = 4. Range is 2. Target out of range.
	# So P1 builds another Barracks at (5, 4) - adjacent to their road at (5, 5).
	var t11: int = engine.get_turn_id()
	_draft_and_place(engine, 1, t11, &"barracks", Vector2i(5, 4))
	engine.begin_turn_resolution(t11)
	engine.complete_turn_resolution(t11)

	# Round 6: Player 2 Turn. Skips.
	var t12: int = engine.get_turn_id()
	engine.resolve_acquisition_skip(2, t12)
	engine.begin_turn_resolution(t12)
	engine.complete_turn_resolution(t12)

	# Round 7: Player 1 Turn. The Barracks at (5, 4) was built on P1's turn in Round 6.
	# It is now available.
	# Target: P2's House at (6, 5).
	# 1. Opponent owned: Yes (P2).
	# 2. Range: |5-6| + |4-5| = 1 + 1 = 2. Range 2 is satisfied.
	# 3. Frontier: Is (6, 5) adjacent to any P1 tile? Yes, (5, 5) is owned by P1.
	var t13: int = engine.get_turn_id()
	var barracks_coords := Vector2i(5, 4)
	var target_coords := Vector2i(6, 5)

	# We preview first
	var preview = ConfrontationServiceScript.preview_offensive_action(engine._board, 1, barracks_coords, target_coords, engine._catalog)
	print("Preview Attack: %s" % preview)

	# Execute Attack
	print("Executing Military Attack...")
	var success = engine.try_activate_offensive_ability(1, t13, barracks_coords, target_coords, engine.get_reserve_revision(1))
	print("Attack Success: %s" % success)

	# Verify consequences: House has intrinsic military 1. Power is 2. House should be destroyed.
	var p2_tile = engine._board.get_tile(target_coords)
	if p2_tile == null:
		print("Target at %s successfully DESTROYED!" % target_coords)
	else:
		print("Target still exists! Integrity: %d" % p2_tile.physical_integrity)

	# Player 1 skips construction to end turn
	engine.resolve_acquisition_skip(1, t13)
	engine.begin_turn_resolution(t13)
	engine.complete_turn_resolution(t13)

	print("\nSimulation Finished.")
	quit(0)


func _draft_and_place(engine: MatchController, player_id: int, turn_id: int, pick_id: StringName, coords: Vector2i) -> void:
	var props := engine.get_acquisition_proposals()
	var idx := props.find(pick_id)
	if idx == -1:
		print("FATAL: %s not in proposals" % pick_id)
		return
	engine.resolve_acquisition_pick(player_id, turn_id, idx)
	var slot := engine.get_player_reserve(player_id).find(pick_id)
	var rev := engine.get_reserve_revision(player_id)
	var place_ok := engine.try_place_from_reserve(player_id, turn_id, coords, slot, rev)
	if not place_ok:
		print("FATAL: Failed to place %s at %s" % [pick_id, coords])
