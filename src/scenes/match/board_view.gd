class_name BoardView
extends Node2D

signal construction_selection_changed
signal placement_result(cell: Vector2i, accepted: bool)
signal construction_paid(cell: Vector2i, player_id: int, before: int, after: int, deductions: Dictionary)
signal board_reset(player_one_house_center: Vector2)
signal tile_inspected(coords: Vector2i)
signal province_inspected(province_id: StringName)
signal inspection_cleared

enum VisualizationMode { CAMPAIGN, PROVINCE, OFFENSIVE_TARGETING }

const CELL_SIZE: int = 128
const NO_CELL := Vector2i(-1, -1)

const _GROUND: Texture2D = preload("res://assets/tiles/ground.png")
const PLACEMENT_VALID := Color("#b7ed83")
const PLACEMENT_INVALID := Color("#ff847e")
const _INK := Color("#151921")
const _MISMATCH := Color("#e84a4a")
const _MISMATCH_WIDTH: float = 4.0

# Territorial and provincial boundary styling constants (D153, Section 4, 5, 7, 8, 9)
const BOUNDARY_INSET: float = 3.0
const BOUNDARY_WIDTH: float = 2.5
const BOUNDARY_BACKING_WIDTH: float = 4.5

const PROVINCE_LINE_WIDTH: float = 2.5
const PROVINCE_BACKING_WIDTH: float = 4.5
const PROVINCE_FOREGROUND_WIDTH: float = 2.5
const PROVINCE_DASH_LEN: float = 8.0
const PROVINCE_GAP_LEN: float = 8.0
const PROVINCE_NEUTRAL_COLOR := Color("#dfcca9") # Light warm-neutral (D153 amendment)
const PROVINCE_TINT_GROUND_INACTIVE_ALPHA: float = 0.14
const PROVINCE_TINT_GROUND_PRODUCTIVE_ALPHA: float = 0.20
const PROVINCE_TINT_TILE_INACTIVE_ALPHA: float = 0.08
const PROVINCE_TINT_TILE_PRODUCTIVE_ALPHA: float = 0.12
const _STRATEGIC_GROUND := Color("#2e2a25")
const _STRATEGIC_BOUNDARY := Color("#c7b69a")
const _SELECTED_PROVINCE := Color("#f3c363", 0.90)
const _HOVERED_PROVINCE := Color("#f5e6c8")
const _PROVINCE_CARD_WIDTH: float = 460.0
const _HOVER_FADE_DURATION: float = 0.12
const _VIEW_TRANSITION_DURATION: float = 0.22
const _MATCH_THEME := preload("res://src/scenes/match/match_theme.tres")
const _PROVINCE_ACTIVATION_EFFECT := preload("res://src/scenes/match/province_activation_effect.gd")

enum MerchantIndicatorState {
	NONE = 0,
	READY = 1,        # Green (#44D244): connected with unused allowance
	USED = 2,         # Gray (#888888): connected with exhausted allowance
	DISCONNECTED = 3, # Amber (#E5A024): disconnected
}

var _match: MatchController
var _match_generation: int = -1
var _refresh_pending: bool = false
var _textures: Dictionary[String, Texture2D] = {}
var _selected_slot_index: int = -1
var _selected_id: StringName = &""
var _selected_orientation: int = 0
var _selected_player_id: int = 0
var _selected_turn_id: int = 0
var _selected_reserve_revision: int = -1
var _eligible: Dictionary[Vector2i, bool] = {}
var _preview_cell: Vector2i = NO_CELL
var _preview_diagnostics: PlacementDiagnostics
var _visualization_mode: VisualizationMode = VisualizationMode.CAMPAIGN
var _province_map: ProvinceMap
var _province_cards: Dictionary[StringName, ProvinceInformation] = {}
var _inspected_province: StringName = &""
var _hovered_province: StringName = &""
var _hover_card: PanelContainer
var _hover_card_info: ProvinceInformation
var _view_transition_progress: float = 0.0
var _view_transition_tween: Tween
var _hover_fade_tween: Tween
var _active_province_activations: Array[Node2D] = []
var _province_pulses: Dictionary = {} # StringName -> float (1.0 -> 0.0)
var _pulse_tweens: Dictionary = {} # StringName -> Tween

# Board tile inspection state (D091, D092)
var _inspected_cell: Vector2i = NO_CELL

# Offensive targeting state (I08-P02)
var _offensive_source_cell: Vector2i = NO_CELL
var _offensive_valid_targets: Dictionary[Vector2i, Dictionary] = {} # cell -> preview Dict
var _offensive_hover_cell: Vector2i = NO_CELL
var _offensive_range: int = 0
var _offensive_preview_card: PanelContainer
var _preview_title_label: Label
var _preview_details_label: Label
var _preview_cost_label: Label
var _preview_outcome_label: Label
var _impact_flash_cells: Dictionary[Vector2i, float] = {}


func bind_match(match_engine: MatchController) -> void:
	if _match == match_engine:
		return
	if _match != null:
		_match.state_changed.disconnect(_queue_refresh)
		if _match.tile_attacked.is_connected(_on_tile_attacked):
			_match.tile_attacked.disconnect(_on_tile_attacked)
		if _match.tile_destroyed.is_connected(_on_tile_destroyed):
			_match.tile_destroyed.disconnect(_on_tile_destroyed)
	_match = match_engine
	_match_generation = -1
	_province_map = null
	reset_visualization()
	_textures.clear()
	cancel_construction()
	cancel_offensive_targeting()
	clear_inspection()
	if _match != null:
		_match.state_changed.connect(_queue_refresh)
		_match.tile_attacked.connect(_on_tile_attacked)
		_match.tile_destroyed.connect(_on_tile_destroyed)
		_match.tile_converted.connect(_on_tile_converted)
	_queue_refresh()


func get_board_pixel_size() -> Vector2i:
	return _match.get_board_size() * CELL_SIZE if _match != null else Vector2i.ZERO


func is_within_bounds(cell: Vector2i) -> bool:
	if _match == null:
		return false
	var size: Vector2i = _match.get_board_size()
	return cell.x >= 0 and cell.x < size.x and cell.y >= 0 and cell.y < size.y


func can_select_reserve_slot(slot_index: int) -> bool:
	if _match == null or _visualization_mode == VisualizationMode.PROVINCE:
		return false
	if _match.get_state() != MatchController.State.PLAYER_TURN:
		return false
	if _match.get_turn_phase() != MatchController.TurnPhase.ACTIONS:
		return false
	var pid: int = _match.get_active_player_id()
	var player: PlayerState = _match.get_player(pid)
	if player == null or player.placement_allowance <= 0:
		return false
	if slot_index < 0 or slot_index >= player.reserve.size():
		return false
	var def_id: StringName = player.reserve[slot_index]
	var def: TileDefinition = _match.get_tile_definition(def_id)
	if def == null or player.gold < def.placement_cost_gold or player.military < def.placement_cost_military or player.faith < def.placement_cost_faith:
		return false
	return _get_texture(def_id) != null


func select_reserve_slot(slot_index: int) -> bool:
	if not can_select_reserve_slot(slot_index):
		return false
	clear_inspection()
	var pid: int = _match.get_active_player_id()
	var player: PlayerState = _match.get_player(pid)
	if not is_constructing():
		_preview_cell = NO_CELL
		_selected_orientation = 0
	elif _selected_slot_index != slot_index:
		_selected_orientation = 0
	_selected_slot_index = slot_index
	_selected_player_id = pid
	_selected_turn_id = _match.get_turn_id()
	_selected_reserve_revision = player.reserve_revision
	_selected_id = player.reserve[slot_index]
	_refresh_eligibility()
	construction_selection_changed.emit()
	return true


func get_selected_slot() -> int:
	return _selected_slot_index


func get_selected_building_id() -> StringName:
	return _selected_id


func get_selected_orientation() -> int:
	return _selected_orientation if is_constructing() else 0


func is_constructing() -> bool:
	return (
		_visualization_mode == VisualizationMode.CAMPAIGN
		and _selected_slot_index >= 0
		and _selected_id != &""
		and _match != null
		and _selected_turn_id == _match.get_turn_id()
		and _selected_player_id == _match.get_active_player_id()
		and _selected_reserve_revision == _match.get_reserve_revision(_selected_player_id)
		and _match.get_turn_phase() == MatchController.TurnPhase.ACTIONS
		and _match.get_state() == MatchController.State.PLAYER_TURN
		and _match.get_player(_selected_player_id).placement_allowance > 0
	)


func has_eligible_cells() -> bool:
	return not _eligible.is_empty()


func inspect_cell(cell: Vector2i) -> bool:
	if _match == null or not is_within_bounds(cell):
		return false
	if _visualization_mode == VisualizationMode.PROVINCE:
		var definition: ProvinceDefinition = _province_map.get_province_at(cell)
		if definition == null:
			return false
		_inspected_province = definition.id
		province_inspected.emit(definition.id)
		queue_redraw()
		return true
	if _match.get_tile(cell) == null:
		return false
	if is_constructing():
		return false
	_inspected_province = &""
	_inspected_cell = cell
	tile_inspected.emit(cell)
	queue_redraw()
	return true


func clear_inspection() -> void:
	if _inspected_cell != NO_CELL or _inspected_province != &"":
		_inspected_cell = NO_CELL
		_inspected_province = &""
		inspection_cleared.emit()
		queue_redraw()


func get_inspected_cell() -> Vector2i:
	return _inspected_cell


func get_inspected_province() -> StringName:
	return _inspected_province


func has_provinces() -> bool:
	return _province_map != null


func get_visualization_mode() -> VisualizationMode:
	return _visualization_mode


func set_visualization_mode(mode: VisualizationMode) -> void:
	if mode == VisualizationMode.PROVINCE and not has_provinces():
		return
	if mode == VisualizationMode.PROVINCE:
		cancel_construction()
		if _inspected_cell != NO_CELL:
			clear_inspection()
	else:
		clear_hover_province()

	var mode_changed: bool = _visualization_mode != mode
	_visualization_mode = mode
	_refresh_province_cards()

	var target_progress: float = 1.0 if mode == VisualizationMode.PROVINCE else 0.0
	if _view_transition_tween != null and _view_transition_tween.is_valid():
		_view_transition_tween.kill()

	_view_transition_tween = create_tween()
	_view_transition_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_view_transition_tween.tween_method(_set_view_transition_progress, _view_transition_progress, target_progress, _VIEW_TRANSITION_DURATION)

	queue_redraw()


func _set_view_transition_progress(progress: float) -> void:
	_view_transition_progress = progress
	queue_redraw()


func get_view_transition_progress() -> float:
	return _view_transition_progress


func reset_visualization() -> void:
	if _view_transition_tween != null and _view_transition_tween.is_valid():
		_view_transition_tween.kill()
		_view_transition_tween = null
	_view_transition_progress = 0.0
	clear_all_province_feedback()
	clear_inspection()
	_visualization_mode = VisualizationMode.CAMPAIGN
	_refresh_province_cards()
	queue_redraw()


func can_rotate_selection() -> bool:
	if not is_constructing():
		return false
	var definition: TileDefinition = _match.get_tile_definition(_selected_id)
	return definition != null and not definition.orientation_textures.is_empty()


func rotate_selection(step: int) -> bool:
	if not can_rotate_selection() or step == 0:
		return false
	var definition: TileDefinition = _match.get_tile_definition(_selected_id)
	var new_orientation: int = definition.next_orientation(_selected_orientation, step)
	if new_orientation == _selected_orientation:
		return false
	_selected_orientation = new_orientation
	_refresh_eligibility()
	construction_selection_changed.emit()
	return true


func select_building(definition_id: StringName) -> bool:
	if _match == null:
		return false
	var pid: int = _match.get_active_player_id()
	var player: PlayerState = _match.get_player(pid)
	if player == null:
		return false
	var slot: int = player.reserve.find(definition_id)
	return select_reserve_slot(slot) if slot >= 0 else false


func can_select_building(definition_id: StringName) -> bool:
	if _match == null:
		return false
	var pid: int = _match.get_active_player_id()
	var player: PlayerState = _match.get_player(pid)
	if player == null:
		return false
	var slot: int = player.reserve.find(definition_id)
	return can_select_reserve_slot(slot) if slot >= 0 else false


func cancel_construction() -> void:
	var had_selection: bool = is_constructing()
	_selected_slot_index = -1
	_selected_id = &""
	_selected_orientation = 0
	_preview_cell = NO_CELL
	_refresh_eligibility()
	if had_selection:
		construction_selection_changed.emit()


func start_offensive_targeting(source_coords: Vector2i) -> void:
	if _match == null or _visualization_mode == VisualizationMode.PROVINCE:
		return
	cancel_construction()
	clear_inspection()

	var tile: TileInstance = _match._board.get_tile(source_coords)
	if tile == null:
		return
	var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
	if def == null or not def.has_offensive_ability:
		return

	_offensive_source_cell = source_coords
	_offensive_range = def.offensive_range
	_offensive_valid_targets.clear()

	# Pre-calculate valid targets and their previews
	var size := get_board_pixel_size() / CELL_SIZE
	for x in range(size.x):
		for y in range(size.y):
			var cell := Vector2i(x, y)
			if ConfrontationService.is_valid_target(_match._board, tile.owner_id, source_coords, cell, def.offensive_range):
				_offensive_valid_targets[cell] = ConfrontationService.preview_offensive_action(_match._board, tile.owner_id, source_coords, cell, _match._catalog)

	_visualization_mode = VisualizationMode.OFFENSIVE_TARGETING
	_offensive_hover_cell = NO_CELL
	queue_redraw()


func cancel_offensive_targeting() -> void:
	if _visualization_mode == VisualizationMode.OFFENSIVE_TARGETING:
		_visualization_mode = VisualizationMode.CAMPAIGN
		_offensive_source_cell = NO_CELL
		_offensive_valid_targets.clear()
		_offensive_hover_cell = NO_CELL
		_hide_offensive_preview_card(true)
		queue_redraw()


func confirm_offensive_target(viewport_position: Vector2) -> bool:
	if _visualization_mode != VisualizationMode.OFFENSIVE_TARGETING or _match == null:
		return false
	var cell: Vector2i = pick_cell(viewport_position)
	if cell == NO_CELL or not _offensive_valid_targets.has(cell):
		return false
	var preview: Dictionary = _offensive_valid_targets[cell]
	if not preview.get("is_valid", false):
		return false
	var rev: int = _match.get_board_revision()
	var ok: bool = _match.try_activate_offensive_ability(
		_match.get_active_player_id(),
		_match.get_turn_id(),
		_offensive_source_cell,
		cell,
		rev,
		_match.get_match_generation()
	)
	cancel_offensive_targeting()
	return ok


func _on_tile_attacked(source_coords: Vector2i, target_coords: Vector2i, pillar: int, damage: int, attack_data: Dictionary = {}) -> void:
	if pillar == ResourceType.Type.FAITH:
		var cost: int = attack_data.get("cost_faith", 8)
		show_resource_pop(source_coords, -cost, 0.60, _MATCH_THEME, ResourceType.Type.FAITH)
		show_resource_pop(target_coords, -damage, 0.60, _MATCH_THEME, ResourceType.Type.FAITH, Vector2(0, -18))
		_impact_flash_cells[target_coords] = 0.40
	else:
		var cost: int = attack_data.get("cost_military", 5)
		show_resource_pop(source_coords, -cost, 0.60, _MATCH_THEME, ResourceType.Type.MILITARY)
		show_resource_pop(target_coords, -damage, 0.60, _MATCH_THEME, ResourceType.Type.MILITARY, Vector2(0, -18))
		_impact_flash_cells[target_coords] = 0.35
	queue_redraw()


func _on_tile_destroyed(coords: Vector2i, _previous_owner_id: int, _definition_id: StringName, _orientation: int = 0) -> void:
	if _inspected_cell == coords:
		clear_inspection()
	queue_redraw()


func _on_tile_converted(coords: Vector2i, _previous_owner_id: int, _new_owner_id: int, _definition_id: StringName) -> void:
	if _inspected_cell == coords:
		clear_inspection()
	_impact_flash_cells[coords] = 0.50
	queue_redraw()


func _ensure_offensive_preview_card() -> void:
	if _offensive_preview_card != null and is_instance_valid(_offensive_preview_card):
		return
	_offensive_preview_card = PanelContainer.new()
	_offensive_preview_card.name = "OffensivePreviewCard"
	_offensive_preview_card.theme = _MATCH_THEME
	_offensive_preview_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_offensive_preview_card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_offensive_preview_card.custom_minimum_size = Vector2(360.0, 0)

	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#1e1a16", 0.95)
	surface.border_color = Color("#e05252")
	surface.set_border_width_all(1)
	surface.border_width_top = 3
	surface.set_corner_radius_all(6)
	surface.set_content_margin_all(12)
	surface.shadow_color = Color(0, 0, 0, 0.52)
	surface.shadow_size = 12
	surface.shadow_offset = Vector2(0, 4)
	_offensive_preview_card.add_theme_stylebox_override(&"panel", surface)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 4)
	_offensive_preview_card.add_child(vbox)

	_preview_title_label = Label.new()
	_preview_title_label.add_theme_font_size_override(&"font_size", 17)
	_preview_title_label.modulate = Color("#f5eedb")
	vbox.add_child(_preview_title_label)

	_preview_details_label = Label.new()
	_preview_details_label.add_theme_font_size_override(&"font_size", 14)
	_preview_details_label.modulate = Color("#dfcca9")
	vbox.add_child(_preview_details_label)

	_preview_cost_label = Label.new()
	_preview_cost_label.add_theme_font_size_override(&"font_size", 14)
	_preview_cost_label.modulate = Color("#e05252")
	vbox.add_child(_preview_cost_label)

	_preview_outcome_label = Label.new()
	_preview_outcome_label.add_theme_font_size_override(&"font_size", 15)
	vbox.add_child(_preview_outcome_label)

	var host: Node = get_viewport().get_parent() if get_viewport() != null else null
	if host != null and host is Control:
		host.add_child(_offensive_preview_card)
		(host as Control).resized.connect(_reposition_offensive_preview_card)
	else:
		add_child(_offensive_preview_card)

	_offensive_preview_card.resized.connect(_reposition_offensive_preview_card)
	_offensive_preview_card.hide()


func _reposition_offensive_preview_card() -> void:
	if _offensive_preview_card == null or not is_instance_valid(_offensive_preview_card):
		return
	var host: Control = _offensive_preview_card.get_parent() as Control
	if host != null and host != self:
		var target_x: float = roundf((host.size.x - _offensive_preview_card.size.x) * 0.5)
		_offensive_preview_card.position = Vector2(target_x, 20.0)
	else:
		var max_x: float = maxf(0.0, get_board_pixel_size().x - _offensive_preview_card.size.x)
		_offensive_preview_card.position = Vector2(roundf(max_x * 0.5), 20.0)


func _show_offensive_preview_card(preview: Dictionary) -> void:
	_ensure_offensive_preview_card()
	var def_id: StringName = preview.get("target_definition_id", &"")
	var target_def: TileDefinition = _match.get_tile_definition(def_id) if _match != null else null
	var target_name: String = target_def.display_name if target_def != null else String(def_id)
	var owner_id: int = preview.get("target_owner_id", 0)
	var pillar: int = preview.get("pillar", ResourceType.Type.MILITARY)
	var outcome: String = preview.get("outcome", "")

	_preview_title_label.text = tr(&"PREVIEW_TARGET_TITLE").format({"name": target_name, "player": owner_id})

	var surface := _offensive_preview_card.get_theme_stylebox(&"panel") as StyleBoxFlat
	if pillar == ResourceType.Type.FAITH:
		if surface != null:
			surface.border_color = Color("#c384f5")
		_preview_details_label.text = tr(&"PREVIEW_FERVOR").format({
			"current": preview.get("current_gauge", 0),
			"max": preview.get("max_gauge", 0),
			"post": preview.get("post_gauge", 0),
			"loss": preview.get("actual_damage", 0)
		})
		_preview_cost_label.text = tr(&"PREVIEW_COST_FAITH").format({"cost": preview.get("cost_faith", 8)})
		_preview_cost_label.modulate = Color("#c384f5")

		if outcome == "conversion":
			var post_conv: int = preview.get("post_conversion_gauge", target_def.religious_resistance if target_def != null else 1)
			_preview_outcome_label.text = tr(&"OUTCOME_CONVERSION").format({"post_conv": post_conv})
			_preview_outcome_label.modulate = Color("#c384f5")
		else:
			_preview_outcome_label.text = tr(&"OUTCOME_WEAKENING").format({"loss": preview.get("actual_damage", 0)})
			_preview_outcome_label.modulate = Color("#d8b4f8")
	else:
		if surface != null:
			surface.border_color = Color("#e05252")
		_preview_details_label.text = tr(&"PREVIEW_INTEGRITY").format({
			"current": preview.get("current_gauge", 0),
			"max": preview.get("max_gauge", 0),
			"post": preview.get("post_gauge", 0),
			"damage": preview.get("actual_damage", 0)
		})
		_preview_cost_label.text = tr(&"PREVIEW_COST").format({"cost": preview.get("cost_military", 5)})
		_preview_cost_label.modulate = Color("#e05252")

		if outcome == "destruction":
			_preview_outcome_label.text = tr(&"OUTCOME_DESTRUCTION")
			_preview_outcome_label.modulate = Color("#ff6b6b")
		else:
			_preview_outcome_label.text = tr(&"OUTCOME_DAMAGE").format({"loss": preview.get("actual_damage", 0)})
			_preview_outcome_label.modulate = Color("#ffa94d")

	_reposition_offensive_preview_card()
	_offensive_preview_card.show()


func _hide_offensive_preview_card(_immediate: bool = false) -> void:
	if _offensive_preview_card != null and is_instance_valid(_offensive_preview_card):
		_offensive_preview_card.hide()


func pick_cell(viewport_position: Vector2) -> Vector2i:
	if _match == null or not is_inside_tree() or not get_viewport_rect().has_point(viewport_position):
		return NO_CELL
	var board_position := make_canvas_position_local(viewport_position)
	if not Rect2(Vector2.ZERO, Vector2(get_board_pixel_size())).has_point(board_position):
		return NO_CELL
	return Vector2i((board_position / CELL_SIZE).floor())


func update_preview(viewport_position: Vector2) -> void:
	var cell: Vector2i = pick_cell(viewport_position)
	if _visualization_mode == VisualizationMode.PROVINCE:
		update_hover_province(cell)
	else:
		clear_hover_province()

	if _visualization_mode == VisualizationMode.OFFENSIVE_TARGETING:
		if cell != _offensive_hover_cell:
			_offensive_hover_cell = cell
			if _offensive_hover_cell != NO_CELL and _offensive_valid_targets.has(_offensive_hover_cell):
				_show_offensive_preview_card(_offensive_valid_targets[_offensive_hover_cell])
			else:
				_hide_offensive_preview_card()
			queue_redraw()
		return

	if not is_constructing():
		if _preview_cell != NO_CELL:
			_preview_cell = NO_CELL
			_refresh_preview_diagnostics()
			queue_redraw()
		return

	if cell != _preview_cell:
		_preview_cell = cell
		_refresh_preview_diagnostics()
		queue_redraw()


func _ensure_hover_card() -> void:
	if _hover_card != null and is_instance_valid(_hover_card):
		return
	_hover_card = PanelContainer.new()
	_hover_card.name = "ProvinceHoverCard"
	_hover_card.theme = _MATCH_THEME
	_hover_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_hover_card.custom_minimum_size = Vector2(_PROVINCE_CARD_WIDTH, 0)

	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#1e1a16")
	surface.border_color = Color("#8a755d")
	surface.set_border_width_all(1)
	surface.border_width_top = 3
	surface.border_color = Color("#b89c74")
	surface.set_corner_radius_all(6)
	surface.set_content_margin_all(18)
	surface.shadow_color = Color(0, 0, 0, 0.52)
	surface.shadow_size = 14
	surface.shadow_offset = Vector2(0, 6)
	_hover_card.add_theme_stylebox_override(&"panel", surface)

	_hover_card_info = ProvinceInformation.new()
	_hover_card_info.setup(true)
	_hover_card.add_child(_hover_card_info)

	var host: Node = get_viewport().get_parent() if get_viewport() != null else null
	if host != null and host is Control:
		host.add_child(_hover_card)
		(host as Control).resized.connect(_reposition_hover_card)
	else:
		add_child(_hover_card)

	_hover_card.resized.connect(_reposition_hover_card)
	_hover_card.modulate.a = 0.0
	_hover_card.hide()


func _reposition_hover_card() -> void:
	if _hover_card == null or not is_instance_valid(_hover_card):
		return
	var host: Control = _hover_card.get_parent() as Control
	if host != null and host != self:
		var target_x: float = roundf((host.size.x - _hover_card.size.x) * 0.5)
		_hover_card.position = Vector2(target_x, 20.0)
	else:
		var max_x: float = maxf(0.0, get_board_pixel_size().x - _hover_card.size.x)
		_hover_card.position = Vector2(roundf(max_x * 0.5), 20.0)


func _on_hover_card_resized() -> void:
	_reposition_hover_card()


func _position_province_card(_card: PanelContainer, _anchor: Vector2) -> void:
	_reposition_hover_card()


func _show_hover_card() -> void:
	if _hover_card == null or not is_instance_valid(_hover_card):
		return
	_reposition_hover_card()
	_hover_card.show()
	if _hover_fade_tween != null and _hover_fade_tween.is_valid():
		_hover_fade_tween.kill()
	if _hover_card.modulate.a >= 1.0:
		return
	_hover_fade_tween = create_tween()
	_hover_fade_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_hover_fade_tween.tween_property(_hover_card, "modulate:a", 1.0, _HOVER_FADE_DURATION).from(_hover_card.modulate.a)


func _hide_hover_card(immediate: bool = false) -> void:
	if _hover_card == null or not is_instance_valid(_hover_card):
		return
	if _hover_fade_tween != null and _hover_fade_tween.is_valid():
		_hover_fade_tween.kill()
		_hover_fade_tween = null
	if immediate or not _hover_card.visible:
		_hover_card.modulate.a = 0.0
		_hover_card.hide()
		return
	_hover_fade_tween = create_tween()
	_hover_fade_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_hover_fade_tween.tween_property(_hover_card, "modulate:a", 0.0, _HOVER_FADE_DURATION)
	_hover_fade_tween.tween_callback(_hover_card.hide)


func update_hover_province(cell: Vector2i) -> void:
	if _visualization_mode != VisualizationMode.PROVINCE or _province_map == null or cell == NO_CELL:
		clear_hover_province()
		return

	var prov: ProvinceDefinition = _province_at(cell)
	var new_id: StringName = prov.id if prov != null else &""
	if new_id == _hovered_province:
		return

	_hovered_province = new_id
	if _hovered_province.is_empty():
		clear_hover_province()
		return

	_ensure_hover_card()
	var state: ProvinceState = _match.get_province_state(_hovered_province) if _match != null else null
	var colors: Array[Color] = _province_player_colors()
	_hover_card_info.show_province(prov, state, colors[1], colors[2])
	_province_cards.clear()
	_province_cards[_hovered_province] = _hover_card_info
	_show_hover_card()
	queue_redraw()


func clear_hover_province(immediate: bool = false) -> void:
	if _hovered_province.is_empty() and (_hover_card == null or not _hover_card.visible):
		return
	_hovered_province = &""
	_province_cards.clear()
	_hide_hover_card(immediate)
	queue_redraw()


func get_hovered_province() -> StringName:
	return _hovered_province


func is_hover_card_visible() -> bool:
	return _hover_card != null and is_instance_valid(_hover_card) and _hover_card.visible and _hovered_province != &""


func get_hover_card_info() -> ProvinceInformation:
	return _hover_card_info if is_hover_card_visible() else null


func play_province_activation(act_record: Dictionary) -> Node2D:
	if _province_map == null:
		return null
	var pid: StringName = act_record.get("province_id", &"")
	var prov: ProvinceDefinition = _province_map.get_province_by_id(pid)
	if prov == null:
		return null

	var effect: ProvinceActivationEffect = _PROVINCE_ACTIVATION_EFFECT.new()
	add_child(effect)
	_active_province_activations.append(effect)
	effect.completed.connect(_on_province_activation_completed.bind(effect))
	effect.terrain_frame_changed.connect(queue_redraw)
	effect.play(prov, act_record, _MATCH_THEME)
	queue_redraw()
	return effect


func _on_province_activation_completed(_pid: StringName, effect: Node2D) -> void:
	_active_province_activations.erase(effect)


func finish_or_cancel_province_activations() -> void:
	var list := _active_province_activations.duplicate()
	_active_province_activations.clear()
	for effect: Node2D in list:
		if is_instance_valid(effect) and effect.has_method("cancel"):
			effect.cancel()


func get_active_province_activations() -> Array[Node2D]:
	var active: Array[Node2D] = []
	for effect: Node2D in _active_province_activations:
		if is_instance_valid(effect) and effect.has_method("is_active") and effect.is_active():
			active.append(effect)
	return active


func trigger_province_pulse(province_id: StringName, duration: float = 0.38) -> void:
	if _province_map == null:
		return
	var prov: ProvinceDefinition = _province_map.get_province_by_id(province_id)
	if prov == null:
		return

	if _pulse_tweens.has(province_id):
		var old_tween: Tween = _pulse_tweens[province_id]
		if is_instance_valid(old_tween):
			old_tween.kill()
		_pulse_tweens.erase(province_id)

	_province_pulses[province_id] = 1.0
	queue_redraw()

	if duration <= 0.001:
		_province_pulses.erase(province_id)
		queue_redraw()
		return

	var pulse_tween := create_tween()
	_pulse_tweens[province_id] = pulse_tween
	pulse_tween.tween_method(_set_province_pulse_intensity.bind(province_id), 1.0, 0.0, duration)
	pulse_tween.tween_callback(_on_province_pulse_finished.bind(province_id))


func _set_province_pulse_intensity(val: float, pid: StringName) -> void:
	_province_pulses[pid] = val
	queue_redraw()


func _on_province_pulse_finished(pid: StringName) -> void:
	_province_pulses.erase(pid)
	_pulse_tweens.erase(pid)
	queue_redraw()


func clear_all_province_feedback() -> void:
	finish_or_cancel_province_activations()
	for t: Tween in _pulse_tweens.values():
		if is_instance_valid(t):
			t.kill()
	_pulse_tweens.clear()
	_province_pulses.clear()
	clear_hover_province(true)
	queue_redraw()


func confirm_placement(viewport_position: Vector2) -> bool:
	if not is_constructing():
		return false
	var cell: Vector2i = pick_cell(viewport_position)
	if cell == NO_CELL:
		return false
	update_preview(viewport_position)
	return confirm_placement_at_cell(cell)


func confirm_placement_at_cell(cell: Vector2i) -> bool:
	if not is_constructing() or cell == NO_CELL:
		return false
	_preview_cell = cell
	var target_slot: int = _selected_slot_index
	var target_rev: int = _selected_reserve_revision
	var target_id: StringName = _selected_id
	var player_id: int = _selected_player_id
	var prev_player: PlayerState = _match.get_player(player_id)
	var previous_gold: int = prev_player.gold if prev_player != null else 0
	var accepted: bool = _match.try_place_from_reserve(
		player_id, _selected_turn_id, cell, target_slot, target_rev, target_id, _selected_orientation)
	if accepted:
		var post_player: PlayerState = _match.get_player(player_id)
		var remaining_gold: int = post_player.gold if post_player != null else 0
		var deductions: Dictionary = {}
		if prev_player != null and post_player != null:
			if post_player.gold < prev_player.gold:
				deductions[ResourceType.Type.GOLD] = prev_player.gold - post_player.gold
			if post_player.military < prev_player.military:
				deductions[ResourceType.Type.MILITARY] = prev_player.military - post_player.military
			if post_player.faith < prev_player.faith:
				deductions[ResourceType.Type.FAITH] = prev_player.faith - post_player.faith

		if not deductions.is_empty():
			construction_paid.emit(cell, player_id, previous_gold, remaining_gold, deductions)
		cancel_construction()
	placement_result.emit(cell, accepted)
	return accepted


func show_resource_pop(
	cell: Vector2i,
	amount: int,
	duration: float,
	game_theme: Theme,
	res_type: ResourceType.Type = ResourceType.Type.GOLD,
	offset: Vector2 = Vector2.ZERO
) -> void:
	if amount == 0 or duration <= 0.0 or not is_within_bounds(cell):
		return
	var pop := ResourcePop.new()
	add_child(pop)
	var anchor := Vector2(cell * CELL_SIZE) + Vector2(CELL_SIZE * 0.5, 24.0) + offset
	# Keep top-row amounts visible inside the viewport when the camera is at its upper bound.
	anchor.y = maxf(anchor.y, 56.0)
	pop.play(cell, anchor, amount, duration, game_theme, res_type)


func clear_resource_pops() -> void:
	for child: Node in get_children():
		if child is ResourcePop:
			child.hide()
			child.queue_free()


func get_resource_pops() -> Array[ResourcePop]:
	var pops: Array[ResourcePop] = []
	for child: Node in get_children():
		if child is ResourcePop and child.visible:
			pops.append(child)
	return pops


func _queue_refresh() -> void:
	if not _refresh_pending:
		_refresh_pending = true
		_refresh_state.call_deferred()


func _refresh_state() -> void:
	_refresh_pending = false
	if _match == null:
		cancel_construction()
		clear_inspection()
		queue_redraw()
		return
	if _selected_slot_index >= 0:
		var player: PlayerState = _match.get_player(_selected_player_id)
		var valid_selection: bool = (
			_match.get_state() == MatchController.State.PLAYER_TURN
			and _match.get_turn_phase() == MatchController.TurnPhase.ACTIONS
			and _selected_player_id == _match.get_active_player_id()
			and _selected_turn_id == _match.get_turn_id()
			and player != null
			and player.placement_allowance > 0
			and player.reserve_revision == _selected_reserve_revision
			and _selected_slot_index < player.reserve.size()
			and player.reserve[_selected_slot_index] == _selected_id
		)
		if not valid_selection:
			cancel_construction()
		else:
			_refresh_eligibility()
	if _match.get_match_generation() != _match_generation:
		_match_generation = _match.get_match_generation()
		_province_map = _match.get_province_map()
		clear_resource_pops()
		reset_visualization()
		var houses: Array[TileInstance] = _match.get_player_tiles(1)
		if not houses.is_empty():
			board_reset.emit(_cell_rect(houses[0].grid_coords).get_center())
	_refresh_province_cards()
	queue_redraw()


func _refresh_eligibility() -> void:
	_eligible.clear()
	if not is_constructing():
		_preview_diagnostics = null
		queue_redraw()
		return
	var size: Vector2i = _match.get_board_size()
	for y: int in range(size.y):
		for x: int in range(size.x):
			var cell := Vector2i(x, y)
			if _match.can_place_from_reserve(_selected_player_id, _selected_turn_id, cell,
					_selected_slot_index, _selected_reserve_revision, _selected_id, _selected_orientation):
				_eligible[cell] = true
	_refresh_preview_diagnostics()
	queue_redraw()


func _refresh_preview_diagnostics() -> void:
	_preview_diagnostics = null
	if is_constructing() and _preview_cell != NO_CELL:
		_preview_diagnostics = _match.get_placement_diagnostics_from_reserve(
			_selected_player_id, _selected_turn_id, _preview_cell,
			_selected_slot_index, _selected_reserve_revision, _selected_id, _selected_orientation)


func _get_texture(definition_id: StringName, orientation: int = 0) -> Texture2D:
	var key := "%s:%d" % [definition_id, orientation]
	if _textures.has(key):
		return _textures[key]
	var definition: TileDefinition = _match.get_tile_definition(definition_id)
	if definition == null or not definition.allows_orientation(orientation):
		return null
	var texture := load(definition.get_texture_path(orientation)) as Texture2D
	_textures[key] = texture
	return texture


## True visual desaturation via cached luminance ImageTexture (D091, Section 9).
func _get_desaturated_texture(definition_id: StringName, orientation: int = 0) -> Texture2D:
	var key := "%s:%d:desat" % [definition_id, orientation]
	if _textures.has(key):
		return _textures[key]
	var base_tex: Texture2D = _get_texture(definition_id, orientation)
	if base_tex == null:
		return null
	var img: Image = base_tex.get_image()
	var width: int = img.get_width()
	var height: int = img.get_height()
	var desat_img := Image.create(width, height, false, img.get_format())
	for py: int in range(height):
		for px: int in range(width):
			var c: Color = img.get_pixel(px, py)
			var lum: float = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			desat_img.set_pixel(px, py, Color(lum, lum, lum, c.a))
	var desat_tex := ImageTexture.create_from_image(desat_img)
	_textures[key] = desat_tex
	return desat_tex


func _get_tile_illustration(cell: Vector2i, tile: TileInstance) -> Texture2D:
	if _match.is_tile_condition_met(cell):
		return _get_texture(tile.definition_id, tile.orientation)
	return _get_desaturated_texture(tile.definition_id, tile.orientation)


func _get_activation_lifts() -> Dictionary[Vector2i, float]:
	var lifts: Dictionary[Vector2i, float] = {}
	for effect: ProvinceActivationEffect in _active_province_activations:
		if not is_instance_valid(effect) or not effect.is_active():
			continue
		for cell: Vector2i in effect.definition.cells:
			var lift := effect.get_tile_lift(cell)
			if lift > 0.0:
				lifts[cell] = maxf(lifts.get(cell, 0.0), lift)
	return lifts


func _process(delta: float) -> void:
	if not _impact_flash_cells.is_empty():
		var to_remove: Array[Vector2i] = []
		for cell: Vector2i in _impact_flash_cells:
			_impact_flash_cells[cell] -= delta
			if _impact_flash_cells[cell] <= 0.0:
				to_remove.append(cell)
		for cell: Vector2i in to_remove:
			_impact_flash_cells.erase(cell)
		queue_redraw()


func _draw() -> void:
	if _match == null:
		return
	var states: Dictionary = _match.get_province_states()
	var colors: Array[Color] = _province_player_colors()
	_draw_board(states, colors, _view_transition_progress)


func _draw_offensive_targeting() -> void:
	if _match == null or _offensive_source_cell == NO_CELL:
		return

	var source_tile: TileInstance = _match._board.get_tile(_offensive_source_cell)
	var source_def: TileDefinition = _match.get_tile_definition(source_tile.definition_id) if source_tile != null else null
	var is_faith: bool = (source_def != null and source_def.offensive_pillar == ResourceType.Type.FAITH)

	var range_tint: Color = Color(0.7, 0.3, 0.9, 0.12) if is_faith else Color(0.8, 0.2, 0.2, 0.1)
	var reticle_color: Color = Color(0.8, 0.4, 0.95, 0.85) if is_faith else Color(0.9, 0.3, 0.3, 0.8)
	var hover_color: Color = Color(0.95, 0.6, 1.0, 1.0) if is_faith else Color(1.0, 0.5, 0.5, 1.0)
	var hover_box: Color = Color(0.8, 0.4, 0.95, 0.35) if is_faith else Color(0.9, 0.3, 0.3, 0.3)

	var size: Vector2i = _match.get_board_size()

	# Draw range tint
	for x in range(size.x):
		for y in range(size.y):
			var cell := Vector2i(x, y)
			var dist := absi(_offensive_source_cell.x - cell.x) + absi(_offensive_source_cell.y - cell.y)
			if dist <= _offensive_range:
				var rect := _cell_rect(cell)
				draw_rect(rect, range_tint)

	# Draw valid target reticles
	for cell: Vector2i in _offensive_valid_targets:
		var rect := _cell_rect(cell)
		var center := rect.get_center()
		var c := reticle_color
		if cell == _offensive_hover_cell:
			c = hover_color
			draw_rect(rect.grow(-4), hover_box, false, 4.0)

		# Draw crosshair
		var cross_size: float = 24.0
		draw_line(center - Vector2(cross_size, 0), center + Vector2(cross_size, 0), c, 4.0)
		draw_line(center - Vector2(0, cross_size), center + Vector2(0, cross_size), c, 4.0)


func _draw_damage_indicators(cell: Vector2i, tile: TileInstance) -> void:
	var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
	if def == null:
		return

	var gauges := ConfrontationService.calculate_effective_max_gauges(_match._board, cell, _match._catalog)

	if tile.physical_integrity < gauges.max_physical:
		# Draw discrete red integrity gauge at the bottom of the cell (D200)
		var rect := _cell_rect(cell)
		var bar_h: float = 6.0
		var margin: float = 8.0
		var bar_w: float = rect.size.x - 2 * margin
		var bar_y: float = rect.end.y - margin - bar_h

		var bg_rect := Rect2(rect.position.x + margin, bar_y, bar_w, bar_h)
		draw_rect(bg_rect, Color(0.1, 0.05, 0.05, 0.8))

		var fill_w: float = bar_w * (float(tile.physical_integrity) / float(gauges.max_physical))
		var fill_rect := Rect2(rect.position.x + margin, bar_y, fill_w, bar_h)
		draw_rect(fill_rect, Color(0.8, 0.2, 0.2, 0.9))

		draw_rect(rect, Color(0.5, 0.1, 0.1, 0.2), true)

	if tile.religious_loyalty < gauges.max_loyalty:
		# Draw discrete violet fervor gauge at the top of the cell (I08-P03)
		var rect := _cell_rect(cell)
		var bar_h: float = 6.0
		var margin: float = 8.0
		var bar_w: float = rect.size.x - 2 * margin
		var bar_y: float = rect.position.y + margin

		var bg_rect := Rect2(rect.position.x + margin, bar_y, bar_w, bar_h)
		draw_rect(bg_rect, Color(0.08, 0.05, 0.12, 0.8))

		var fill_w: float = bar_w * (float(tile.religious_loyalty) / float(gauges.max_loyalty))
		var fill_rect := Rect2(rect.position.x + margin, bar_y, fill_w, bar_h)
		draw_rect(fill_rect, Color(0.76, 0.52, 0.96, 0.9))

		draw_rect(rect, Color(0.6, 0.2, 0.8, 0.15), true)


func _draw_board(states: Dictionary, colors: Array[Color], p: float) -> void:
	var size: Vector2i = _match.get_board_size()
	var ground_modulate: Color = Color.WHITE.lerp(Color(0.26, 0.25, 0.24, 1.0), p)
	var building_alpha: float = lerpf(1.0, 0.22, p)
	var lifts := _get_activation_lifts()
	# Insertion order follows the ground pass, from the back row to the front.
	var lifted_tints: Dictionary[Vector2i, Color] = {}

	# Offensive Targeting Range Highlight (I08-P02)
	if _visualization_mode == VisualizationMode.OFFENSIVE_TARGETING and _offensive_source_cell != NO_CELL:
		_draw_offensive_targeting()

	for y: int in range(size.y):
		for x: int in range(size.x):
			var cell := Vector2i(x, y)
			var rect := _cell_rect(cell)
			draw_texture(_GROUND, rect.position, ground_modulate)

			var tile: TileInstance = _match.get_tile(cell)
			if tile != null:
				if not lifts.has(cell):
					var texture := _get_tile_illustration(cell, tile)
					if texture != null:
						draw_texture(texture, rect.position, Color(1.0, 1.0, 1.0, building_alpha))

				if p < 0.05:
					_draw_damage_indicators(cell, tile)

			# Localized confrontation impact flash feedback (D202, Section 7)
			if _impact_flash_cells.has(cell):
				draw_rect(rect, Color(1.0, 0.35, 0.1, 0.50))
				draw_rect(rect.grow(-3), Color(1.0, 0.85, 0.3, 0.85), false, 4.0)

			if p < 0.05 and tile != null:
					var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
					if def != null:
						if def.is_periodic and def.periodic_cycle_turns > 0:
							_draw_periodic_pips(rect, tile.periodic_cycle_progress, def.periodic_cycle_turns)
						elif def.is_merchant:
							_draw_merchant_indicator(rect, cell)

			# Province fills and controller tint (blended across transition)
			var prov: ProvinceDefinition = _province_at(cell)
			var blended_tint := Color.TRANSPARENT
			if prov != null:
				var state: ProvinceState = states.get(prov.id)
				var campaign_tint: Color = _province_tint(prov, states, colors, tile != null)

				# Strategic province view fill (Section 6: control colors dominant over dimmed landmarks)
				var strategic_fill: Color = _STRATEGIC_GROUND
				if state != null and state.controller_id > 0:
					var ctrl_color: Color = colors[state.controller_id]
					strategic_fill = ctrl_color.darkened(0.15)
					strategic_fill.a = 0.58 if not state.is_productive else 0.72
				else:
					strategic_fill = Color(0.18, 0.16, 0.15, 0.55)

				# If hovered, highlight this cell; if another province is hovered, slightly attenuate
				if p > 0.05 and _hovered_province != &"":
					if prov.id == _hovered_province:
						strategic_fill = strategic_fill.lerp(Color(1.0, 0.95, 0.85, 0.80), 0.22)
					else:
						strategic_fill.a *= 0.82

				blended_tint = campaign_tint.lerp(strategic_fill, p)
				if blended_tint.a > 0.0:
					draw_rect(rect, blended_tint)

			draw_rect(rect, Color(0.07, 0.09, 0.08, 0.27 * (1.0 - 0.4 * p)), false, 1.0)

			if tile != null and lifts.has(cell):
				lifted_tints[cell] = blended_tint
				_draw_activation_shadow(rect, lifts[cell])

	# Provincial boundaries (dual-stroke Campaign and prominent Strategic contours)
	_draw_province_boundaries(states, colors, p)

	# Province recurring production pulses (D158, Section 9)
	if _province_map != null and not _province_pulses.is_empty():
		for pid: StringName in _province_pulses.keys():
			var pulse_val: float = _province_pulses.get(pid, 0.0)
			if pulse_val > 0.01:
				var p_def: ProvinceDefinition = _province_map.get_province_by_id(pid)
				if p_def != null:
					var st: ProvinceState = states.get(pid)
					var ctrl: int = st.controller_id if st != null else 0
					var p_col: Color = colors[ctrl] if ctrl > 0 else Color("#f3c363")
					for c: Vector2i in p_def.cells:
						draw_rect(_cell_rect(c), Color(p_col.r, p_col.g, p_col.b, 0.28 * pulse_val))
					_draw_province_contour(p_def, Color("#f3c363", 0.90 * pulse_val), 4.5 * pulse_val)

	# Highlight for hovered province contour
	if _province_map != null and p > 0.05 and _hovered_province != &"":
		var h_def: ProvinceDefinition = _province_map.get_province_by_id(_hovered_province)
		if h_def != null:
			_draw_province_contour(h_def, _HOVERED_PROVINCE, 3.5 * p)

	# Highlight for inspected province contour
	if _inspected_province != &"" and _province_map != null and p > 0.05:
		var s_def: ProvinceDefinition = _province_map.get_province_by_id(_inspected_province)
		if s_def != null:
			_draw_province_contour(s_def, _SELECTED_PROVINCE, 3.0)

	# Board tile inspection highlight (Campaign mode)
	if _inspected_cell != NO_CELL and not is_constructing() and p < 0.5:
		var inspect_rect := _cell_rect(_inspected_cell).grow(-2.0)
		draw_rect(inspect_rect, Color("#f3c363"), false, 2.5)

	# Construction preview (Campaign mode only)
	if is_constructing() and p < 0.05:
		_draw_construction()

	# Continuous territorial ownership boundaries (fades with transition, hidden in Province View)
	if p < 0.95:
		_draw_continuous_ownership(1.0 - p)

	# Mismatch segments (Campaign mode only)
	if p < 0.05:
		for segment: Rect2 in _get_mismatch_segments():
			draw_rect(segment, _MISMATCH)


	for cell: Vector2i in lifted_tints:
		_draw_lifted_tile(cell, lifts[cell], ground_modulate, building_alpha, lifted_tints[cell])

	for effect: ProvinceActivationEffect in _active_province_activations:
		if not is_instance_valid(effect) or not effect.is_active():
			continue
		var strength := effect.get_contour_intensity()
		if strength > 0.0:
			_draw_province_contour(effect.definition, Color(ProvinceActivationEffect.GOLD, strength),
				ProvinceActivationEffect.CONTOUR_WIDTH)
		var impulse := effect.get_impulse()
		if impulse > 0.0:
			draw_rect(_cell_rect(effect.get_triggering_cell()).grow(-ProvinceActivationEffect.IMPULSE_INSET),
				Color(ProvinceActivationEffect.IVORY, impulse), false, ProvinceActivationEffect.IMPULSE_WIDTH)


func _draw_activation_shadow(rect: Rect2, lift: float) -> void:
	var strength := lift / ProvinceActivationEffect.MAX_LIFT
	for layer: int in range(ProvinceActivationEffect.SHADOW_LAYERS):
		var inset := ProvinceActivationEffect.SHADOW_INSET + layer * ProvinceActivationEffect.SHADOW_FALLOFF
		var shadow := rect.grow(-inset)
		shadow.position.y += ProvinceActivationEffect.SHADOW_OFFSET
		var color := ProvinceActivationEffect.SHADOW_COLOR
		color.a *= strength / ProvinceActivationEffect.SHADOW_LAYERS
		draw_rect(shadow, color)


func _draw_lifted_tile(cell: Vector2i, lift: float, ground: Color, alpha: float, tint: Color) -> void:
	var rect := _cell_rect(cell)
	rect.position.y -= lift
	var depth := minf(lift, ProvinceActivationEffect.EDGE_DEPTH)
	draw_rect(Rect2(rect.position.x, rect.end.y, rect.size.x, depth),
		ground * ProvinceActivationEffect.EDGE_COLOR)
	var elevation := lift / ProvinceActivationEffect.MAX_LIFT
	var light := Color.WHITE.lerp(ProvinceActivationEffect.LIFT_LIGHT, elevation)
	draw_texture(_GROUND, rect.position, ground * light)
	var texture := _get_tile_illustration(cell, _match.get_tile(cell))
	if texture != null:
		var face_alpha := lerpf(alpha, 1.0, elevation * ProvinceActivationEffect.LANDMARK_EMPHASIS)
		draw_texture(texture, rect.position, Color(light, face_alpha))
	if tint.a > 0.0:
		tint.a *= 1.0 - (1.0 - alpha) * elevation * ProvinceActivationEffect.TINT_REDUCTION
		draw_rect(rect, tint)


func _draw_campaign(states: Dictionary, colors: Array[Color]) -> void:
	_draw_board(states, colors, 0.0)


func _draw_strategic_provinces(states: Dictionary, colors: Array[Color]) -> void:
	_draw_board(states, colors, 1.0)


func _province_at(cell: Vector2i) -> ProvinceDefinition:
	return _province_map.get_province_at(cell) if _province_map != null else null


func _province_player_colors() -> Array[Color]:
	var colors: Array[Color] = [PROVINCE_NEUTRAL_COLOR]
	for id: int in [1, 2]:
		var player: PlayerState = _match.get_player(id)
		colors.append(player.color if player != null else PROVINCE_NEUTRAL_COLOR)
	return colors


func _draw_province_contour(definition: ProvinceDefinition, color: Color, width: float) -> void:
	const NEIGHBORS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for cell: Vector2i in definition.cells:
		var rect := _cell_rect(cell)
		var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)]
		for side: int in range(4):
			var neighbor: ProvinceDefinition = _province_at(cell + NEIGHBORS[side])
			if neighbor != definition:
				draw_line(corners[side], corners[(side + 1) % 4], color, width)


func _draw_province_boundaries(states: Dictionary, colors: Array[Color], view_blend: float = 0.0) -> void:
	var segs: Array[Dictionary] = _province_boundary_segments(states, colors)
	if view_blend < 0.98:
		var alpha: float = 1.0 - view_blend
		# 1. Dark continuous backing stroke (4.5px) (Section 2)
		var backing_color := Color(_INK.r, _INK.g, _INK.b, _INK.a * alpha)
		for seg: Dictionary in segs:
			draw_line(seg.start, seg.end, backing_color, PROVINCE_BACKING_WIDTH)

		# 2. Light warm-neutral dashed foreground stroke (2.5px) (Section 2)
		for seg: Dictionary in segs:
			var fg_color: Color = seg.color
			fg_color.a *= alpha
			_draw_dashed_segment(seg.start, seg.end, fg_color, PROVINCE_FOREGROUND_WIDTH)

	if view_blend > 0.02 and _province_map != null:
		# Strategic Province View boundaries (Section 6)
		var b_color := Color(_STRATEGIC_BOUNDARY.r, _STRATEGIC_BOUNDARY.g, _STRATEGIC_BOUNDARY.b, _STRATEGIC_BOUNDARY.a * view_blend)
		for definition: ProvinceDefinition in _province_map.provinces:
			_draw_province_contour(definition, b_color, 3.0 * view_blend)


func _refresh_province_cards() -> void:
	if _visualization_mode == VisualizationMode.CAMPAIGN:
		clear_hover_province(true)
		return

	if _hovered_province != &"" and _province_map != null:
		var definition: ProvinceDefinition = _province_map.get_province_by_id(_hovered_province)
		if definition != null:
			_ensure_hover_card()
			var state: ProvinceState = _match.get_province_state(_hovered_province) if _match != null else null
			var colors: Array[Color] = _province_player_colors()
			_hover_card_info.show_province(definition, state, colors[1], colors[2])
			_province_cards.clear()
			_province_cards[_hovered_province] = _hover_card_info
			_show_hover_card()
	else:
		clear_hover_province(true)


func _draw_periodic_pips(rect: Rect2, progress: int, total_steps: int) -> void:
	var pip_size := Vector2(8, 8)
	var pip_spacing: float = 3.0
	var total_width: float = total_steps * pip_size.x + (total_steps - 1) * pip_spacing
	var start_x: float = rect.end.x - 8.0 - total_width
	var start_y: float = rect.end.y - 8.0 - pip_size.y
	for i: int in range(total_steps):
		var pip_rect := Rect2(Vector2(start_x + i * (pip_size.x + pip_spacing), start_y), pip_size)
		draw_rect(pip_rect, Color("#2b241e")) # Dark outline
		var is_completed: bool = (i < progress)
		var fill_color: Color = Color("#b7ed83") if is_completed else Color("#3b322a")
		draw_rect(pip_rect.grow(-1.0), fill_color)


func get_merchant_indicator_state(cell: Vector2i) -> MerchantIndicatorState:
	if _match == null:
		return MerchantIndicatorState.NONE
	var tile: TileInstance = _match.get_tile(cell)
	if tile == null:
		return MerchantIndicatorState.NONE
	var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
	if def == null or not def.is_merchant:
		return MerchantIndicatorState.NONE
	var is_connected: bool = _match.is_tile_condition_met(cell)
	if not is_connected:
		return MerchantIndicatorState.DISCONNECTED
	if tile.purchase_allowance > 0:
		return MerchantIndicatorState.READY
	return MerchantIndicatorState.USED


func _draw_merchant_indicator(rect: Rect2, cell: Vector2i) -> void:
	var state: MerchantIndicatorState = get_merchant_indicator_state(cell)
	if state == MerchantIndicatorState.NONE:
		return

	var badge_size := Vector2(16, 16)
	var badge_pos := Vector2(rect.end.x - 22.0, rect.end.y - 22.0)
	var badge_rect := Rect2(badge_pos, badge_size)

	var color: Color
	match state:
		MerchantIndicatorState.READY:
			color = Color("#44d244") # Green: ready and available
		MerchantIndicatorState.USED:
			color = Color("#888888") # Gray: used this turn
		MerchantIndicatorState.DISCONNECTED:
			color = Color("#e5a024") # Amber: disconnected
		_:
			return

	# Dark outline and colored fill (D125)
	draw_rect(badge_rect, Color("#2b241e"))
	draw_rect(badge_rect.grow(-1.0), color)

	# Inner commercial pip for high pixel-art contrast
	var inner_rect := Rect2(badge_pos + Vector2(4, 4), Vector2(8, 8))
	draw_rect(inner_rect, Color("#2b241e"))


func _draw_construction() -> void:
	for cell: Vector2i in _eligible:
		var rect := _cell_rect(cell).grow(-5.0)
		draw_rect(rect, Color(PLACEMENT_VALID, 0.15))
		draw_rect(rect, PLACEMENT_VALID, false, 2.0)
	if _preview_diagnostics == null:
		return
	var rect := _cell_rect(_preview_cell)
	var valid: bool = _preview_diagnostics.is_valid
	var feedback: Color = PLACEMENT_VALID if valid else PLACEMENT_INVALID
	draw_texture(_get_texture(_selected_id, _selected_orientation), rect.position, Color(1.0, 1.0, 1.0, 0.55))
	draw_rect(rect.grow(-6.0), _INK, false, 6.0)
	draw_rect(rect.grow(-6.0), feedback, false, 3.0)
	var marker := Rect2(rect.position + Vector2(102, 9), Vector2(17, 17))
	_draw_marker(marker, "+" if valid else "×", feedback)


func _get_mismatch_segments() -> Array[Rect2]:
	var segments: Array[Rect2] = []
	if not is_constructing() or _preview_diagnostics == null:
		return segments
	var cell := _cell_rect(_preview_cell)
	for direction: int in _preview_diagnostics.mismatched_directions:
		match direction:
			TileDefinition.Direction.NORTH:
				segments.append(Rect2(cell.position, Vector2(CELL_SIZE, _MISMATCH_WIDTH)))
			TileDefinition.Direction.EAST:
				segments.append(Rect2(cell.end.x - _MISMATCH_WIDTH, cell.position.y, _MISMATCH_WIDTH, CELL_SIZE))
			TileDefinition.Direction.SOUTH:
				segments.append(Rect2(cell.position.x, cell.end.y - _MISMATCH_WIDTH, CELL_SIZE, _MISMATCH_WIDTH))
			TileDefinition.Direction.WEST:
				segments.append(Rect2(cell.position, Vector2(_MISMATCH_WIDTH, CELL_SIZE)))
	return segments


func get_province_tint_for_cell(cell: Vector2i, on_tile: bool = false) -> Color:
	if _match == null:
		return Color(0, 0, 0, 0)
	return _province_tint(_province_at(cell), _match.get_province_states(), _province_player_colors(), on_tile)


func _province_tint(prov: ProvinceDefinition, states: Dictionary, colors: Array[Color], on_tile: bool) -> Color:
	if prov == null:
		return Color(0, 0, 0, 0)
	var pstate: ProvinceState = states.get(prov.id)
	if pstate == null or pstate.controller_id == 0:
		return Color(0, 0, 0, 0)
	var alpha: float
	if on_tile:
		alpha = PROVINCE_TINT_TILE_PRODUCTIVE_ALPHA if pstate.is_productive else PROVINCE_TINT_TILE_INACTIVE_ALPHA
	else:
		alpha = PROVINCE_TINT_GROUND_PRODUCTIVE_ALPHA if pstate.is_productive else PROVINCE_TINT_GROUND_INACTIVE_ALPHA
	return Color(colors[pstate.controller_id], alpha)


func _get_province_boundary_color(prov_a: ProvinceDefinition, prov_b: ProvinceDefinition,
		states: Dictionary, colors: Array[Color]) -> Color:
	var st_a: ProvinceState = states.get(prov_a.id)
	var st_b: ProvinceState = states.get(prov_b.id)
	var ctrl_a: int = st_a.controller_id if st_a != null else 0
	var ctrl_b: int = st_b.controller_id if st_b != null else 0

	if ctrl_a == ctrl_b and ctrl_a > 0:
		return colors[ctrl_a].lightened(0.40)
	elif ctrl_a > 0 and ctrl_b == 0:
		return colors[ctrl_a].lightened(0.35)
	elif ctrl_b > 0 and ctrl_a == 0:
		return colors[ctrl_b].lightened(0.35)
	elif ctrl_a > 0 and ctrl_b > 0 and ctrl_a != ctrl_b:
		return Color("#f5e6c8")

	return PROVINCE_NEUTRAL_COLOR


func get_province_boundary_segments() -> Array[Dictionary]:
	if _match == null:
		return []
	return _province_boundary_segments(_match.get_province_states(), _province_player_colors())


func _province_boundary_segments(states: Dictionary, colors: Array[Color]) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	if _province_map == null:
		return segments
	var size: Vector2i = _match.get_board_size()

	# 1. Horizontal shared edges between row y and row y + 1
	for y: int in range(size.y - 1):
		for x: int in range(size.x):
			var cell_a := Vector2i(x, y)
			var cell_b := Vector2i(x, y + 1)
			var prov_a: ProvinceDefinition = _province_at(cell_a)
			var prov_b: ProvinceDefinition = _province_at(cell_b)
			if prov_a != null and prov_b != null and prov_a.id != prov_b.id:
				var y_pos: float = float((y + 1) * CELL_SIZE)
				var start_pt := Vector2(float(x * CELL_SIZE), y_pos)
				var end_pt := Vector2(float((x + 1) * CELL_SIZE), y_pos)
				var color: Color = _get_province_boundary_color(prov_a, prov_b, states, colors)
				segments.append({
					"orientation": "H",
					"cell_a": cell_a,
					"cell_b": cell_b,
					"province_a": prov_a.id,
					"province_b": prov_b.id,
					"start": start_pt,
					"end": end_pt,
					"color": color,
				})

	# 2. Vertical shared edges between col x and col x + 1
	for x: int in range(size.x - 1):
		for y: int in range(size.y):
			var cell_a := Vector2i(x, y)
			var cell_b := Vector2i(x + 1, y)
			var prov_a: ProvinceDefinition = _province_at(cell_a)
			var prov_b: ProvinceDefinition = _province_at(cell_b)
			if prov_a != null and prov_b != null and prov_a.id != prov_b.id:
				var x_pos: float = float((x + 1) * CELL_SIZE)
				var start_pt := Vector2(x_pos, float(y * CELL_SIZE))
				var end_pt := Vector2(x_pos, float((y + 1) * CELL_SIZE))
				var color: Color = _get_province_boundary_color(prov_a, prov_b, states, colors)
				segments.append({
					"orientation": "V",
					"cell_a": cell_a,
					"cell_b": cell_b,
					"province_a": prov_a.id,
					"province_b": prov_b.id,
					"start": start_pt,
					"end": end_pt,
					"color": color,
				})

	return segments


func _draw_dashed_segment(from: Vector2, to: Vector2, color: Color, width: float = PROVINCE_LINE_WIDTH) -> void:
	var total_len: float = from.distance_to(to)
	if total_len <= 0.0:
		return
	var dir: Vector2 = (to - from).normalized()
	var traveled: float = 0.0
	while traveled < total_len:
		var seg_len: float = mini(PROVINCE_DASH_LEN, total_len - traveled)
		var p_start: Vector2 = from + dir * traveled
		var p_end: Vector2 = p_start + dir * seg_len
		draw_line(p_start, p_end, color, width)
		traveled += PROVINCE_DASH_LEN + PROVINCE_GAP_LEN


func get_ownership_boundary_segments(player_id: int) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	if _match == null:
		return segments

	var player_tiles: Array[TileInstance] = _match.get_player_tiles(player_id)
	if player_tiles.is_empty():
		return segments

	var tile_map: Dictionary = {} # Vector2i -> bool
	for t: TileInstance in player_tiles:
		tile_map[t.grid_coords] = true

	var is_same_owner := func(c: Vector2i) -> bool:
		return tile_map.has(c)

	for tile: TileInstance in player_tiles:
		var cell: Vector2i = tile.grid_coords
		var x: int = cell.x
		var y: int = cell.y
		var x0: float = float(x * CELL_SIZE)
		var x1: float = float((x + 1) * CELL_SIZE)
		var y0: float = float(y * CELL_SIZE)
		var y1: float = float((y + 1) * CELL_SIZE)

		var north_ext: bool = not is_same_owner.call(Vector2i(x, y - 1))
		var south_ext: bool = not is_same_owner.call(Vector2i(x, y + 1))
		var west_ext: bool = not is_same_owner.call(Vector2i(x - 1, y))
		var east_ext: bool = not is_same_owner.call(Vector2i(x + 1, y))

		# NORTH edge
		if north_ext:
			var start_x: float = x0 + (BOUNDARY_INSET if west_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x - 1, y - 1)) else 0.0))
			var end_x: float = x1 - (BOUNDARY_INSET if east_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x + 1, y - 1)) else 0.0))
			segments.append({
				"edge": "N",
				"cell": cell,
				"player_id": player_id,
				"start": Vector2(start_x, y0 + BOUNDARY_INSET),
				"end": Vector2(end_x, y0 + BOUNDARY_INSET),
			})

		# SOUTH edge
		if south_ext:
			var start_x: float = x0 + (BOUNDARY_INSET if west_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x - 1, y + 1)) else 0.0))
			var end_x: float = x1 - (BOUNDARY_INSET if east_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x + 1, y + 1)) else 0.0))
			segments.append({
				"edge": "S",
				"cell": cell,
				"player_id": player_id,
				"start": Vector2(start_x, y1 - BOUNDARY_INSET),
				"end": Vector2(end_x, y1 - BOUNDARY_INSET),
			})

		# WEST edge
		if west_ext:
			var start_y: float = y0 + (BOUNDARY_INSET if north_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x - 1, y - 1)) else 0.0))
			var end_y: float = y1 - (BOUNDARY_INSET if south_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x - 1, y + 1)) else 0.0))
			segments.append({
				"edge": "W",
				"cell": cell,
				"player_id": player_id,
				"start": Vector2(x0 + BOUNDARY_INSET, start_y),
				"end": Vector2(x0 + BOUNDARY_INSET, end_y),
			})

		# EAST edge
		if east_ext:
			var start_y: float = y0 + (BOUNDARY_INSET if north_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x + 1, y - 1)) else 0.0))
			var end_y: float = y1 - (BOUNDARY_INSET if south_ext else (-BOUNDARY_INSET if is_same_owner.call(Vector2i(x + 1, y + 1)) else 0.0))
			segments.append({
				"edge": "E",
				"cell": cell,
				"player_id": player_id,
				"start": Vector2(x1 - BOUNDARY_INSET, start_y),
				"end": Vector2(x1 - BOUNDARY_INSET, end_y),
			})

	return segments


func _draw_continuous_ownership(alpha_multiplier: float = 1.0) -> void:
	if alpha_multiplier <= 0.01:
		return
	for player_id: int in [1, 2]:
		var player: PlayerState = _match.get_player(player_id)
		if player == null:
			continue
		var segments: Array[Dictionary] = get_ownership_boundary_segments(player_id)
		# 1. Dark backing stroke for contrast against pixel art (D153)
		var backing_color := Color(_INK.r, _INK.g, _INK.b, _INK.a * alpha_multiplier)
		for seg: Dictionary in segments:
			draw_line(seg.start, seg.end, backing_color, BOUNDARY_BACKING_WIDTH)
		# 2. Player-colored ownership stroke
		var player_col := Color(player.color.r, player.color.g, player.color.b, player.color.a * alpha_multiplier)
		for seg: Dictionary in segments:
			draw_line(seg.start, seg.end, player_col, BOUNDARY_WIDTH)


func _draw_ownership() -> void:
	_draw_continuous_ownership()


func has_permanent_player_markers() -> bool:
	return false


func _draw_marker(rect: Rect2, label: String, accent: Color) -> void:
	draw_rect(rect, _INK)
	draw_rect(rect, accent, false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, rect.size.y - 5),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, accent)


static func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
