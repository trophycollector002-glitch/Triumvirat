class_name ProductionService
extends RefCounted


static func calculate_turn_production(board: BoardState, player_id: int, catalog: TileCatalog) -> int:
	var gold: int = 0
	for tile: TileInstance in board.get_player_tiles(player_id):
		var definition: TileDefinition = catalog.get_definition(tile.definition_id)
		gold += definition.base_gold_production
	return gold
