class_name MatchScreen
extends Control

signal quit_requested

var _match := MatchController.new()
var _board: BoardView
var _refresh_pending: bool = false
var _displayed_turn_id: int = 0
var _last_left_press_in_modal: bool = false
var quit_handler: Callable = Callable()

@onready var _viewport: BoardViewport = %BoardViewport
@onready var _hud: MatchHud = %MatchHud
@onready var _construction: ConstructionPanel = %ConstructionPanel
@onready var _acquisition: AcquisitionModal = %AcquisitionModal
@onready var _replacement: ReplacementModal = %ReplacementModal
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
	_construction.quit_requested.connect(_on_panel_quit_requested)
	_acquisition.offer_requested.connect(_on_offer_requested)
	_acquisition.skip_requested.connect(_on_skip_requested)
	_replacement.replacement_requested.connect(_on_replacement_requested)
	_replacement.cancellation_requested.connect(_on_replacement_cancelled)
	_victory.restart_requested.connect(_match.restart_match)
	_victory.quit_requested.connect(_on_quit_requested)
	_construction.show_catalog(_match.get_all_tile_definitions())
	_construction.show_building(TileCatalog.HOUSE_ID)
	_match.initialize_match(MatchConfig.new())


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _board == null:
		return
	var modal_active: bool = _is_acquiring() or _acquisition.visible or _replacement.visible
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# A second press may arrive after the modal's accepting release closed it.
		var block_repeat: bool = event.double_click and (modal_active or _last_left_press_in_modal)
		if block_repeat:
			get_viewport().set_input_as_handled()
			return
		_last_left_press_in_modal = modal_active
	if modal_active:
		if event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			_replacement.cancel()
		return
	if event.is_action_pressed("ui_cancel") and _board.is_constructing():
		_board.cancel_construction()
		get_viewport().set_input_as_handled()
	elif _construction.is_end_turn_double_click(event):
		# Suppress the platform's second press before BaseButton handles it.
		get_viewport().set_input_as_handled()


func _on_selection_requested(building_id: StringName) -> void:
	if not _allows_actions():
		return
	_construction.clear_feedback()
	if _board.is_constructing():
		_board.cancel_construction()
	else:
		_board.select_building(building_id)


func _on_end_turn_requested() -> void:
	if _allows_actions():
		_match.end_turn(_displayed_turn_id)


func _on_catalog_entry_requested(building_id: StringName) -> void:
	if not _allows_actions():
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


func _is_acquiring() -> bool:
	return _match.get_state() == MatchController.State.PLAYER_TURN \
		and _match.get_turn_phase() == MatchController.TurnPhase.ACQUISITION


func _allows_actions() -> bool:
	return _displayed_turn_id == _match.get_turn_id() \
		and _match.get_state() == MatchController.State.PLAYER_TURN \
		and _match.get_turn_phase() == MatchController.TurnPhase.ACTIONS \
		and not _acquisition.visible and not _replacement.visible


func _is_current_acquisition(player_id: int, turn_id: int) -> bool:
	return _is_acquiring() and player_id == _match.get_active_player_id() \
		and turn_id == _match.get_turn_id()


func _on_offer_requested(player_id: int, turn_id: int, index: int) -> void:
	if not _acquisition.visible or not _is_current_acquisition(player_id, turn_id):
		return
	var offers: Array[StringName] = _match.get_acquisition_proposals()
	if index < 0 or index >= offers.size():
		_acquisition.show_rejection()
		return
	if _match.is_reserve_full(player_id):
		var reserve: Array[TileDefinition] = []
		for id: StringName in _match.get_player_reserve(player_id):
			reserve.append(_match.get_tile_definition(id))
		_acquisition.hide()
		_replacement.open(player_id, turn_id, index, _match.get_tile_definition(offers[index]),
			reserve, _match.get_reserve_capacity())
	elif not _match.resolve_acquisition_pick(player_id, turn_id, index):
		_acquisition.show_rejection()


func _on_skip_requested(player_id: int, turn_id: int) -> void:
	if _acquisition.visible and _is_current_acquisition(player_id, turn_id):
		if not _match.resolve_acquisition_skip(player_id, turn_id):
			_acquisition.show_rejection()


func _on_replacement_requested(player_id: int, turn_id: int, index: int, slot: int) -> void:
	if _replacement.visible and _is_current_acquisition(player_id, turn_id):
		if not _match.resolve_acquisition_replace(player_id, turn_id, index, slot):
			_replacement.show_rejection()


func _on_replacement_cancelled() -> void:
	if _is_acquiring() and _displayed_turn_id == _match.get_turn_id():
		_replacement.hide()
		_acquisition.open()


func _show_acquisition(turn_id: int) -> void:
	var player_id: int = _match.get_active_player_id()
	var definitions: Array[TileDefinition] = []
	var compatible: Array[bool] = []
	for id: StringName in _match.get_acquisition_proposals():
		definitions.append(_match.get_tile_definition(id))
		compatible.append(_match.is_definition_placeable_on_board(player_id, id))
	_acquisition.present(_match.get_player(player_id), turn_id, _match.get_reserve_capacity(),
		definitions, compatible)
	_acquisition.open()


func _on_panel_quit_requested() -> void:
	if _allows_actions():
		_on_quit_requested()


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
	var turn_changed: bool = _displayed_turn_id != turn_id
	if turn_changed:
		_displayed_turn_id = turn_id
		_construction.clear_feedback()

	var player_one: PlayerState = _match.get_player(1)
	var player_two: PlayerState = _match.get_player(2)
	var winner_id: int = _match.get_winner_id()
	var playing: bool = _match.get_state() == MatchController.State.PLAYER_TURN
	_hud.show_match(_match.get_round_number(), _match.get_active_player_id(),
		_match.get_victory_gold_threshold(), player_one, player_two, playing)
	var acquiring: bool = _is_acquiring()
	_viewport.input_blocked = acquiring
	$Layout.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if acquiring or not playing \
		else Control.FOCUS_BEHAVIOR_INHERITED
	if acquiring and (turn_changed or not (_acquisition.visible or _replacement.visible)):
		_replacement.hide()
		_show_acquisition(turn_id)
	elif not acquiring:
		_replacement.hide()
		_acquisition.hide()
	_construction.show_turn(playing and not acquiring, _board.is_constructing(),
		_board.can_select_building(_construction.get_building_id()))
	if winner_id != 0:
		_victory.show_winner(_match.get_player(winner_id), _match.get_round_number())
	else:
		_victory.hide()
