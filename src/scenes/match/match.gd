class_name MatchScreen
extends Control

signal quit_requested

var _match := MatchController.new()
var _board: BoardView
var _refresh_pending: bool = false
var _displayed_turn_id: int = 0
var quit_handler: Callable = Callable()

@onready var _viewport: BoardViewport = %BoardViewport
@onready var _hud: MatchHud = %MatchHud
@onready var _construction: ConstructionPanel = %ConstructionPanel
@onready var _victory: VictoryModal = %VictoryModal


func _ready() -> void:
	_board = _viewport.get_board_view()
	_viewport.bind_match(_match)
	_match.state_changed.connect(_queue_refresh)
	_board.construction_selection_changed.connect(_queue_refresh)
	_board.placement_result.connect(_construction.show_placement_result)
	_board.board_reset.connect(_on_board_reset)
	_construction.catalog_entry_requested.connect(_on_catalog_entry_requested)
	_construction.selection_requested.connect(_on_selection_requested)
	_construction.end_turn_requested.connect(_on_end_turn_requested)
	_construction.quit_requested.connect(_on_quit_requested)
	_victory.restart_requested.connect(_match.restart_match)
	_victory.quit_requested.connect(_on_quit_requested)
	_construction.show_catalog(_match.get_all_tile_definitions())
	_construction.show_building(TileCatalog.HOUSE_ID)
	_match.initialize_match(MatchConfig.new())


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _board == null:
		return
	if event.is_action_pressed("ui_cancel") and _board.is_constructing():
		_board.cancel_construction()
		get_viewport().set_input_as_handled()
	elif _construction.is_end_turn_double_click(event):
		# Suppress the platform's second press before BaseButton handles it.
		get_viewport().set_input_as_handled()


func _on_selection_requested(building_id: StringName) -> void:
	if _displayed_turn_id != _match.get_turn_id():
		return
	_construction.clear_feedback()
	if _board.is_constructing():
		_board.cancel_construction()
	else:
		_board.select_building(building_id)


func _on_end_turn_requested() -> void:
	_match.end_turn(_displayed_turn_id)


func _on_catalog_entry_requested(building_id: StringName) -> void:
	if _displayed_turn_id != _match.get_turn_id() or _match.get_state() != MatchController.State.PLAYER_TURN:
		_construction.show_building(_construction.get_building_id())
		return
	if building_id == _construction.get_building_id():
		return
	if _board.is_constructing() and not _board.select_building(building_id):
		_construction.show_building(_construction.get_building_id())
		return
	_construction.show_building(building_id)
	_construction.clear_feedback()
	_queue_refresh()


func _on_board_reset(_house_center: Vector2) -> void:
	_construction.show_building(TileCatalog.HOUSE_ID)
	_construction.clear_feedback()
	_queue_refresh()


func quit_game() -> void:
	_on_quit_requested()


func _on_quit_requested() -> void:
	quit_requested.emit()
	if quit_handler.is_valid():
		quit_handler.call()
	else:
		var tree := get_tree()
		if tree != null:
			tree.quit()


func _queue_refresh() -> void:
	if not _refresh_pending:
		_refresh_pending = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_pending = false
	var turn_id: int = _match.get_turn_id()
	if _displayed_turn_id != turn_id:
		_displayed_turn_id = turn_id
		_construction.clear_feedback()

	var player_one: PlayerState = _match.get_player(1)
	var player_two: PlayerState = _match.get_player(2)
	var winner_id: int = _match.get_winner_id()
	var playing: bool = _match.get_state() == MatchController.State.PLAYER_TURN
	_hud.show_match(_match.get_round_number(), _match.get_active_player_id(),
		_match.get_victory_gold_threshold(), player_one, player_two, playing)
	_construction.show_turn(playing, _board.is_constructing(),
		_board.can_select_building(_construction.get_building_id()))
	if winner_id != 0:
		_victory.show_winner(_match.get_player(winner_id), _match.get_round_number())
	else:
		_victory.hide()
