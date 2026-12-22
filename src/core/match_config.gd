class_name MatchConfig
extends RefCounted

# Board coordinates and dimensions are represented by Vector2i.
const MAX_BOARD_DIMENSION: int = 2147483647

var board_width: int = 12
var board_height: int = 12

var starting_gold: int = 0
var starting_military: int = 0
var starting_faith: int = 0

var victory_threshold_gold: int = 100
var victory_threshold_military: int = 100
var victory_threshold_faith: int = 100

var max_placements_per_turn: int = 1
var reserve_capacity: int = 6
var proposal_count: int = 3

var province_map: ProvinceMap = null
var enable_provinces: bool = true

# Transitional compatibility accessor
var victory_gold_threshold: int:
	get:
		return victory_threshold_gold
	set(val):
		victory_threshold_gold = val


func is_valid() -> bool:
	return (
		board_width >= 2 and board_width <= MAX_BOARD_DIMENSION
		and board_height >= 1 and board_height <= MAX_BOARD_DIMENSION
		and starting_gold >= 0 and starting_gold <= ProductionService.MAX_TREASURY
		and starting_military >= 0 and starting_military <= ProductionService.MAX_TREASURY
		and starting_faith >= 0 and starting_faith <= ProductionService.MAX_TREASURY
		and victory_threshold_gold > 0 and victory_threshold_gold <= ProductionService.MAX_TREASURY
		and victory_threshold_military > 0 and victory_threshold_military <= ProductionService.MAX_TREASURY
		and victory_threshold_faith > 0 and victory_threshold_faith <= ProductionService.MAX_TREASURY
		and max_placements_per_turn > 0
		and reserve_capacity > 0
		and proposal_count > 0
	)


func get_initial_house_coords(player_id: int) -> Vector2i:
	@warning_ignore("integer_division")
	var row: int = (board_height - 1) / 2
	return Vector2i(0 if player_id == 1 else board_width - 1, row)


func get_starting_resource(type: ResourceType.Type) -> int:
	match type:
		ResourceType.Type.GOLD:
			return starting_gold
		ResourceType.Type.MILITARY:
			return starting_military
		ResourceType.Type.FAITH:
			return starting_faith
		_:
			return 0


func get_victory_threshold(type: ResourceType.Type) -> int:
	match type:
		ResourceType.Type.GOLD:
			return victory_threshold_gold
		ResourceType.Type.MILITARY:
			return victory_threshold_military
		ResourceType.Type.FAITH:
			return victory_threshold_faith
		_:
			return 100


func copy() -> MatchConfig:
	var config := MatchConfig.new()
	config.board_width = board_width
	config.board_height = board_height
	config.starting_gold = starting_gold
	config.starting_military = starting_military
	config.starting_faith = starting_faith
	config.victory_threshold_gold = victory_threshold_gold
	config.victory_threshold_military = victory_threshold_military
	config.victory_threshold_faith = victory_threshold_faith
	config.max_placements_per_turn = max_placements_per_turn
	config.reserve_capacity = reserve_capacity
	config.proposal_count = proposal_count
	config.enable_provinces = enable_provinces
	if province_map != null:
		config.province_map = province_map.copy()
	return config
