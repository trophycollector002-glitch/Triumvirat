class_name BoardView
extends Node2D

signal construction_selection_changed
signal placement_result(cell: Vector2i, accepted: bool)
signal construction_paid(cell: Vector2i, player_id: int, before: int, after: int, deductions: Dictionary)
signal board_reset(player_one_house_center: Vector2)
signal tile_inspected(coords: Vector2i)
signal province_inspected(province_id: StringName)
signal inspection_cleared

enum VisualizationMode { CAMPAIGN, PROVINCE }

const CELL_SIZE: int = 128
const NO_CELL := Vector2i(-1, -1)

const _GROUND: Texture2D = preload("res://assets/tiles/ground.png")
const _VALID := Color("#b7ed83")
const _INVALID := Color("#ff847e")
const _INK := Color("#151921")
const _MISMATCH := Color("#e84a4a")
const _MISMATCH_WIDTH: float = 4.0

# Territorial and provincial boundary styling constants (D153, Section 4, 5, 7, 8, 9)
const BOUNDARY_INSET: float = 3.0
const BOUNDARY_WIDTH: float = 2.5
const BOUNDARY_BACKING_WIDTH: float = 4.5

const PROVINCE_LINE_WIDTH: float = 2.0
const PROVINCE_DASH_LEN: float = 8.0
const PROVINCE_GAP_LEN: float = 8.0
const PROVINCE_NEUTRAL_COLOR := Color("#8a7b66", 0.70)
const PROVINCE_TINT_GROUND_INACTIVE_ALPHA: float = 0.14
const PROVINCE_TINT_GROUND_PRODUCTIVE_ALPHA: float = 0.20
const PROVINCE_TINT_TILE_INACTIVE_ALPHA: float = 0.08
const PROVINCE_TINT_TILE_PRODUCTIVE_ALPHA: float = 0.12
const _STRATEGIC_GROUND := Color("#494540")
const _STRATEGIC_BOUNDARY := Color("#c7b69a")
const _SELECTED_PROVINCE := Color("#f3c363", 0.82)
const _PROVINCE_CARD_WIDTH: float = 218.0
const _MATCH_THEME := preload("res://src/scenes/match/match_theme.tres")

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

# Board tile inspection state (D091, D092)
var _inspected_cell: Vector2i = NO_CELL


func bind_match(match_engine: MatchController) -> void:
	if _match == match_engine:
		return
	if _match != null:
		_match.state_changed.disconnect(_queue_refresh)
	_match = match_engine
	_match_generation = -1
	_province_map = null
	reset_visualization()
	_textures.clear()
	cancel_construction()
	clear_inspection()
	if _match != null:
		_match.state_changed.connect(_queue_refresh)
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
	if _visualization_mode == mode or (mode == VisualizationMode.PROVINCE and not has_provinces()):
		return
	if mode == VisualizationMode.PROVINCE:
		cancel_construction()
		if _inspected_cell != NO_CELL:
			clear_inspection()
	_visualization_mode = mode
	_refresh_province_cards()
	queue_redraw()


func reset_visualization() -> void:
	clear_inspection()
	set_visualization_mode(VisualizationMode.CAMPAIGN)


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


func pick_cell(viewport_position: Vector2) -> Vector2i:
	if _match == null or not get_viewport_rect().has_point(viewport_position):
		return NO_CELL
	var board_position := make_canvas_position_local(viewport_position)
	if not Rect2(Vector2.ZERO, Vector2(get_board_pixel_size())).has_point(board_position):
		return NO_CELL
	return Vector2i((board_position / CELL_SIZE).floor())


func update_preview(viewport_position: Vector2) -> void:
	var cell: Vector2i = pick_cell(viewport_position) if is_constructing() else NO_CELL
	if cell != _preview_cell:
		_preview_cell = cell
		_refresh_preview_diagnostics()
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


func _draw() -> void:
	if _match == null:
		return
	var states: Dictionary = _match.get_province_states()
	var colors: Array[Color] = _province_player_colors()
	if _visualization_mode == VisualizationMode.PROVINCE:
		_draw_strategic_provinces(states, colors)
	else:
		_draw_campaign(states, colors)
	if _inspected_province != &"" and _province_map != null:
		var selected: ProvinceDefinition = _province_map.get_province_by_id(_inspected_province)
		if selected != null:
			_draw_province_contour(selected, _SELECTED_PROVINCE, 3.0)


func _draw_campaign(states: Dictionary, colors: Array[Color]) -> void:
	var size: Vector2i = _match.get_board_size()
	for y: int in range(size.y):
		for x: int in range(size.x):
			var cell := Vector2i(x, y)
			var rect := _cell_rect(cell)
			draw_texture(_GROUND, rect.position)

			var tile: TileInstance = _match.get_tile(cell)
			if tile != null:
				var is_active: bool = _match.is_tile_condition_met(cell)
				var texture: Texture2D = null
				if is_active:
					texture = _get_texture(tile.definition_id, tile.orientation)
				else:
					texture = _get_desaturated_texture(tile.definition_id, tile.orientation)
				if texture != null:
					draw_texture(texture, rect.position)

				# Subtle province controller tint over building (Section 8)
				var tile_tint: Color = _province_tint(_province_at(cell), states, colors, true)
				if tile_tint.a > 0.0:
					draw_rect(rect, tile_tint)

				# Draw periodic cycle pips for periodic buildings (D091)
				var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
				if def != null:
					if def.is_periodic and def.periodic_cycle_turns > 0:
						_draw_periodic_pips(rect, tile.periodic_cycle_progress, def.periodic_cycle_turns)
					elif def.is_merchant:
						_draw_merchant_indicator(rect, cell)
			else:
				# Subtle province controller tint over empty ground (Section 8)
				var ground_tint: Color = _province_tint(_province_at(cell), states, colors, false)
				if ground_tint.a > 0.0:
					draw_rect(rect, ground_tint)

			draw_rect(rect, Color(0.07, 0.09, 0.08, 0.27), false, 1.0)

	# Provincial boundaries in Campaign View (D153, Section 7)
	for seg: Dictionary in _province_boundary_segments(states, colors):
		_draw_dashed_segment(seg.start, seg.end, seg.color, PROVINCE_LINE_WIDTH)

	# Board tile inspection highlight (D091, D092)
	if _inspected_cell != NO_CELL and not is_constructing():
		var inspect_rect := _cell_rect(_inspected_cell).grow(-2.0)
		draw_rect(inspect_rect, Color("#f3c363"), false, 2.5)

	if is_constructing():
		_draw_construction()
	_draw_continuous_ownership()
	for segment: Rect2 in _get_mismatch_segments():
		draw_rect(segment, _MISMATCH)


func _province_at(cell: Vector2i) -> ProvinceDefinition:
	return _province_map.get_province_at(cell) if _province_map != null else null


func _province_player_colors() -> Array[Color]:
	var colors: Array[Color] = [PROVINCE_NEUTRAL_COLOR]
	for id: int in [1, 2]:
		var player: PlayerState = _match.get_player(id)
		colors.append(player.color if player != null else PROVINCE_NEUTRAL_COLOR)
	return colors


func _draw_strategic_provinces(states: Dictionary, colors: Array[Color]) -> void:
	for definition: ProvinceDefinition in _province_map.provinces:
		var state: ProvinceState = states.get(definition.id)
		var fill: Color = _STRATEGIC_GROUND
		if state != null and state.controller_id > 0:
			fill = fill.lerp(colors[state.controller_id], 0.80 if state.is_productive else 0.46)
		for cell: Vector2i in definition.cells:
			draw_rect(_cell_rect(cell), fill)
	# All province fills precede the outlines so adjoining province fills cannot mask them.
	for definition: ProvinceDefinition in _province_map.provinces:
		_draw_province_contour(definition, _STRATEGIC_BOUNDARY, 3.0)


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


func _refresh_province_cards() -> void:
	if _visualization_mode == VisualizationMode.CAMPAIGN:
		for info: ProvinceInformation in _province_cards.values():
			var card: Control = info.get_parent()
			card.hide()
			card.queue_free()
		_province_cards.clear()
		return

	var states: Dictionary = _match.get_province_states()
	var colors: Array[Color] = _province_player_colors()
	for definition: ProvinceDefinition in _province_map.provinces:
		var state: ProvinceState = states.get(definition.id)
		if state == null:
			continue
		var info: ProvinceInformation = _province_cards.get(definition.id)
		if info == null:
			var card := PanelContainer.new()
			card.name = definition.id
			card.theme = _MATCH_THEME
			card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
			card.custom_minimum_size.x = _PROVINCE_CARD_WIDTH
			var surface := StyleBoxFlat.new()
			surface.bg_color = Color("#25211d")
			surface.border_color = Color("#81705c")
			surface.set_border_width_all(1)
			surface.set_corner_radius_all(5)
			surface.set_content_margin_all(5)
			card.add_theme_stylebox_override(&"panel", surface)
			info = ProvinceInformation.new()
			info.setup(true)
			card.add_child(info)
			add_child(card)
			var anchor: Vector2 = _cell_rect(definition.representative_anchor).get_center()
			card.resized.connect(_position_province_card.bind(card, anchor))
			_province_cards[definition.id] = info
		info.show_province(definition, state, colors[1], colors[2])
		var card: PanelContainer = info.get_parent()
		_position_province_card(card, _cell_rect(definition.representative_anchor).get_center())


func _position_province_card(card: PanelContainer, anchor: Vector2) -> void:
	var maximum: Vector2 = (Vector2(get_board_pixel_size()) - card.size).max(Vector2.ZERO)
	card.position = (anchor - card.size * 0.5).clamp(Vector2.ZERO, maximum)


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
		draw_rect(rect, Color(_VALID, 0.15))
		draw_rect(rect, _VALID, false, 2.0)
	if _preview_diagnostics == null:
		return
	var rect := _cell_rect(_preview_cell)
	var valid: bool = _preview_diagnostics.is_valid
	var feedback: Color = _VALID if valid else _INVALID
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
		return colors[ctrl_a].lightened(0.2)
	elif ctrl_a > 0 and ctrl_b == 0:
		return colors[ctrl_a].lightened(0.15)
	elif ctrl_b > 0 and ctrl_a == 0:
		return colors[ctrl_b].lightened(0.15)
	elif ctrl_a > 0 and ctrl_b > 0 and ctrl_a != ctrl_b:
		return Color("#b8a892", 0.85)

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


func _draw_continuous_ownership() -> void:
	for player_id: int in [1, 2]:
		var player: PlayerState = _match.get_player(player_id)
		if player == null:
			continue
		var segments: Array[Dictionary] = get_ownership_boundary_segments(player_id)
		# 1. Dark backing stroke for contrast against pixel art (D153)
		for seg: Dictionary in segments:
			draw_line(seg.start, seg.end, _INK, BOUNDARY_BACKING_WIDTH)
		# 2. Player-colored ownership stroke
		for seg: Dictionary in segments:
			draw_line(seg.start, seg.end, player.color, BOUNDARY_WIDTH)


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
