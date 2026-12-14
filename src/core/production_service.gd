class_name ProductionService
extends RefCounted

const MAX_TREASURY: int = 2147483647


class ProductionResult extends RefCounted:
	var starting_gold: int = 0
	var credited_gold: int = 0
	var resulting_gold: int = 0
	var is_victory: bool = false


static func calculate_turn_production(board: BoardState, player_id: int, catalog: TileCatalog) -> int:
	if board == null or catalog == null:
		return 0
	var gold: int = 0
	for tile: TileInstance in board.get_player_tiles(player_id):
		var definition: TileDefinition = catalog.get_definition(tile.definition_id)
		if definition != null:
			gold += maxi(0, definition.base_gold_production)
	return gold


static func resolve_production(
	board: BoardState,
	player_id: int,
	current_gold: int,
	victory_threshold: int,
	catalog: TileCatalog
) -> ProductionResult:
	var result := ProductionResult.new()
	result.starting_gold = current_gold
	var raw_production: int = calculate_turn_production(board, player_id, catalog)
	var available_capacity: int = maxi(0, MAX_TREASURY - current_gold)
	var credited: int = mini(raw_production, available_capacity)
	result.credited_gold = credited
	result.resulting_gold = current_gold + credited
	result.is_victory = result.resulting_gold >= victory_threshold
	return result
