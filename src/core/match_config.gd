class_name MatchConfig
extends RefCounted

# Board coordinates and dimensions are represented by Vector2i.
const MAX_BOARD_DIMENSION: int = 2147483647

var board_width: int = 12
var board_height: int = 12
var starting_gold: int = 0
var victory_gold_threshold: int = 100
var max_placements_per_turn: int = 1
var reserve_capacity: int = 6
var proposal_count: int = 3


func is_valid() -> bool:
	return (
		board_width >= 2 and board_width <= MAX_BOARD_DIMENSION
		and board_height >= 1 and board_height <= MAX_BOARD_DIMENSION
		and starting_gold >= 0 and starting_gold <= ProductionService.MAX_TREASURY
		and victory_gold_threshold > 0 and victory_gold_threshold <= ProductionService.MAX_TREASURY
		and max_placements_per_turn > 0
		and reserve_capacity > 0
		and proposal_count > 0
	)


func get_initial_house_coords(player_id: int) -> Vector2i:
	@warning_ignore("integer_division")
	var row: int = (board_height - 1) / 2
	return Vector2i(0 if player_id == 1 else board_width - 1, row)


func copy() -> MatchConfig:
	var config := MatchConfig.new()
	config.board_width = board_width
	config.board_height = board_height
	config.starting_gold = starting_gold
	config.victory_gold_threshold = victory_gold_threshold
	config.max_placements_per_turn = max_placements_per_turn
	config.reserve_capacity = reserve_capacity
	config.proposal_count = proposal_count
	return config
