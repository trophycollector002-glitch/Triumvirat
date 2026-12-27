class_name TileInstance
extends RefCounted

var definition_id: StringName:
	get:
		return _definition_id
var owner_id: int:
	get:
		return _owner_id
var grid_coords: Vector2i:
	get:
		return _grid_coords

var placement_sequence: int = 0
var periodic_cycle_progress: int = 0
var orientation: int = 0
var purchase_allowance: int = 0
var merchant_offers: Array[StringName] = []

# Persistent confrontation gauges (D184)
var physical_integrity: int = 1
var religious_loyalty: int = 1

# Offensive cooldown (D167, D168) - owner turns remaining until available (0 = ready)
var offensive_cooldown_turns: int = 0
var has_initial_attack_delay: bool = false

# Natural recovery cycle tracking (D192, D194) - owner turns accumulated in current cycle
var natural_recovery_physical_progress: int = 0
var natural_recovery_loyalty_progress: int = 0

# Converted availability lock (D175) - true if converted this turn
var is_active_ability_locked: bool = false

var _definition_id: StringName
var _owner_id: int
var _grid_coords: Vector2i


func _init(tile_id: StringName, player_id: int, coords: Vector2i, quarter_turns: int = 0) -> void:
	_definition_id = tile_id
	_owner_id = player_id
	_grid_coords = coords
	orientation = quarter_turns


func copy() -> TileInstance:
	var dup := TileInstance.new(_definition_id, _owner_id, _grid_coords, orientation)
	dup.placement_sequence = placement_sequence
	dup.periodic_cycle_progress = periodic_cycle_progress
	dup.purchase_allowance = purchase_allowance
	dup.merchant_offers = merchant_offers.duplicate()
	dup.physical_integrity = physical_integrity
	dup.religious_loyalty = religious_loyalty
	dup.offensive_cooldown_turns = offensive_cooldown_turns
	dup.has_initial_attack_delay = has_initial_attack_delay
	dup.natural_recovery_physical_progress = natural_recovery_physical_progress
	dup.natural_recovery_loyalty_progress = natural_recovery_loyalty_progress
	dup.is_active_ability_locked = is_active_ability_locked
	return dup
