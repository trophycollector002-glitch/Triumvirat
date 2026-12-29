class_name MatchScreen
extends Control

signal quit_requested

const POP_DURATION: float = 0.60
const SPENDING_COUNT_DURATION: float = 0.38
const PRODUCTION_INTERVAL: float = 0.24
const MAX_RESOLUTION_DURATION: float = 1.45

@export_range(0.0, 3.0, 0.1) var economy_animation_scale: float = 1.0
var match_config := MatchConfig.new()
var _match := MatchController.new()
var _board: BoardView
var _refresh_pending: bool = false
var _displayed_turn_id: int = 0
var _last_left_press_in_modal: bool = false
var quit_handler: Callable = Callable()
var _economy_tween: Tween
var _displayed_gold: int = 0
var _displayed_military: int = 0
var _displayed_faith: int = 0
var _animated_player_id: int = 0
var _match_generation: int = -1
var _displayed_generation: int = -1

@onready var _viewport: BoardViewport = %BoardViewport
@onready var _hud: MatchHud = %MatchHud
@onready var _construction: ConstructionPanel = %ConstructionPanel
@onready var _acquisition: AcquisitionModal = %AcquisitionModal
@onready var _replacement: ReplacementModal = %ReplacementModal
@onready var _victory: VictoryModal = %VictoryModal
@onready var _merchant_modal: MerchantModal = %MerchantModal


func _ready() -> void:
	_board = _viewport.get_board_view()
	_viewport.bind_match(_match)
	_match.state_changed.connect(_on_match_state_changed)
	_board.construction_selection_changed.connect(_on_board_construction_selection_changed)
	_board.placement_result.connect(_on_board_placement_result)
	_board.construction_paid.connect(_on_construction_paid)
	_board.board_reset.connect(_on_board_reset)
	_board.tile_inspected.connect(_on_tile_inspected)
	_board.province_inspected.connect(_on_province_inspected)
	_board.inspection_cleared.connect(_on_inspection_cleared)
	_hud.province_view_requested.connect(_on_view_requested)
	_match.merchant_purchase_completed.connect(_on_merchant_purchase_completed)
	_construction.slot_selected.connect(_on_slot_selected)
	_construction.rotation_requested.connect(_on_rotation_requested)
	_construction.end_turn_requested.connect(_on_end_turn_requested)
	_construction.quit_requested.connect(_on_panel_quit_requested)
	_construction.consult_offers_requested.connect(_on_consult_offers_requested)
	_construction.attack_requested.connect(_on_attack_requested)
	_acquisition.offer_requested.connect(_on_offer_requested)
	_acquisition.skip_requested.connect(_on_skip_requested)
	_replacement.replacement_requested.connect(_on_replacement_requested)
	_replacement.cancellation_requested.connect(_on_replacement_cancelled)
	_merchant_modal.purchase_requested.connect(_on_merchant_purchase_requested)
	_merchant_modal.closed.connect(_on_merchant_modal_closed)
	_victory.restart_requested.connect(_match.restart_match)
	_victory.quit_requested.connect(_on_quit_requested)
	_match.province_activated.connect(_on_province_activated)
	_match.initialize_match(match_config)


func _exit_tree() -> void:
	_cancel_economy_animation()
	if is_instance_valid(_board):
		_board.clear_resource_pops()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _board == null:
		return
	var modal_active: bool = _is_acquiring() or _acquisition.visible or _replacement.visible or _merchant_modal.visible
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
			if _replacement.visible:
				_replacement.cancel()
			elif _merchant_modal.visible:
				_merchant_modal.handle_cancel()
		return
	if event.is_action_pressed("ui_cancel"):
		if _board.is_constructing():
			_board.cancel_construction()
			_construction.clear_selection()
			get_viewport().set_input_as_handled()
		elif _board.get_visualization_mode() == BoardView.VisualizationMode.OFFENSIVE_TARGETING:
			_board.cancel_offensive_targeting()
			get_viewport().set_input_as_handled()
		elif _construction.get_selected_slot() >= 0:
			_construction.clear_selection()
			get_viewport().set_input_as_handled()
		elif _board.get_inspected_cell() != BoardView.NO_CELL or _board.get_inspected_province() != &"":
			_board.clear_inspection()
			_construction.clear_selection()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V \
			and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		if _can_switch_view():
			_on_view_requested(not _is_province_view())
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R \
			and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		if _on_rotation_requested(-1 if event.shift_pressed else 1):
			get_viewport().set_input_as_handled()
	elif _construction.is_end_turn_double_click(event):
		# Suppress the platform's second press before BaseButton handles it.
		get_viewport().set_input_as_handled()


func _on_slot_selected(slot_index: int) -> void:
	if not _allows_actions():
		return
	_board.clear_inspection()
	if not _is_province_view():
		_update_slot_selection_and_restrictions(slot_index)


func _is_province_view() -> bool:
	return _board.get_visualization_mode() == BoardView.VisualizationMode.PROVINCE


func _can_switch_view() -> bool:
	return _board.has_provinces() and _allows_actions() and not _victory.visible


func _on_view_requested(strategic: bool) -> void:
	if _can_switch_view() and strategic != _is_province_view():
		_board.set_visualization_mode(BoardView.VisualizationMode.PROVINCE if strategic
			else BoardView.VisualizationMode.CAMPAIGN)
		if _board.get_inspected_province() == &"":
			_construction.clear_selection()
			_construction.clear_feedback()
		_construction.set_province_view(strategic)
	_hud.update_view_selector(_board.has_provinces(), _is_province_view(), _can_switch_view())


func _on_province_activated(act_record: Dictionary) -> void:
	if _board == null or not _board.has_provinces():
		return
	if act_record.get("match_generation", -1) != _match.get_match_generation():
		return
	_board.play_province_activation(act_record)


func _on_province_inspected(province_id: StringName) -> void:
	if not _allows_board_inspection():
		return
	var map: ProvinceMap = _match.get_province_map()
	var definition: ProvinceDefinition = map.get_province_by_id(province_id) if map != null else null
	var state: ProvinceState = _match.get_province_state(province_id)
	if definition != null and state != null:
		_construction.show_inspected_province(definition, state,
			_match.get_player(1).color, _match.get_player(2).color)


func _update_slot_selection_and_restrictions(slot_index: int) -> void:
	var pid: int = _match.get_active_player_id()
	var player: PlayerState = _match.get_player(pid)
	if player == null or slot_index < 0 or slot_index >= player.reserve.size():
		_board.cancel_construction()
		return

	var def_id: StringName = player.reserve[slot_index]
	var def: TileDefinition = _match.get_tile_definition(def_id)
	if def == null:
		_board.cancel_construction()
		return

	# Priority 1: Insufficient Construction Resources (D108, D140)
	var missing_gold: int = maxi(0, def.placement_cost_gold - player.gold)
	var missing_mil: int = maxi(0, def.placement_cost_military - player.military)
	var missing_faith: int = maxi(0, def.placement_cost_faith - player.faith)
	if missing_gold > 0 or missing_mil > 0 or missing_faith > 0:
		if missing_mil == 0 and missing_faith == 0:
			_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_GOLD, missing_gold)
		else:
			_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_RESOURCES, missing_gold, missing_mil, missing_faith)
		_board.cancel_construction()
		return

	# Priority 2: Placement Allowance Exhausted (D108)
	if player.placement_allowance <= 0:
		_board.cancel_construction()
		_construction.set_restriction(ConstructionPanel.PlacementRestriction.ALLOWANCE_EXHAUSTED)
		return

	# Check if board can select slot (affordability + texture)
	if not _board.can_select_reserve_slot(slot_index):
		_board.cancel_construction()
		return

	# Select on board (calculates eligible cells for current orientation)
	_board.select_reserve_slot(slot_index)

	# Priority 3: No compatible cell in selected orientation (D108)
	if not _board.has_eligible_cells():
		_construction.set_restriction(ConstructionPanel.PlacementRestriction.NO_COMPATIBLE_CELL)
	else:
		_construction.set_restriction(ConstructionPanel.PlacementRestriction.NONE)


func _on_tile_inspected(coords: Vector2i) -> void:
	if not _allows_board_inspection():
		return
	var tile: TileInstance = _match.get_tile(coords)
	if tile == null:
		return
	var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
	if def == null:
		return
	var condition_met: bool = _match.is_tile_condition_met(coords)
	var owner_state: PlayerState = _match.get_player(tile.owner_id)
	var owner_name: String = owner_state.display_name if owner_state != null else ""
	if owner_name == "Joueur %d" % tile.owner_id:
		owner_name = ""
	var owner_color: Color = owner_state.color if owner_state != null else Color.WHITE
	var is_owned: bool = (tile.owner_id == _match.get_active_player_id())
	var can_act: bool = _allows_actions()
	var province_map: ProvinceMap = _match.get_province_map()
	var province: ProvinceDefinition = province_map.get_province_at(coords) if province_map != null else null
	_construction.show_inspected_tile(tile, def, condition_met, owner_name, owner_color, is_owned, can_act,
		province.name_key if province != null else &"",
		owner_state.military if owner_state != null else -1,
		owner_state.faith if owner_state != null else -1)


func _on_inspection_cleared() -> void:
	if not _board.is_constructing() and _construction.get_selected_slot() == -1:
		_construction.clear_inspection()


func _allows_board_inspection() -> bool:
	return _match.get_state() == MatchController.State.PLAYER_TURN \
		and not _is_acquiring() and not _acquisition.visible and not _replacement.visible \
		and not _merchant_modal.visible


func _on_end_turn_requested() -> void:
	if not _allows_actions():
		return
	if is_instance_valid(_board):
		_board.finish_or_cancel_province_activations()
	var turn_id: int = _displayed_turn_id
	var generation: int = _match.get_match_generation()
	var result: ProductionService.ProductionResult = _match.begin_turn_resolution(turn_id)
	if result == null:
		return
	_schedule_production_presentation(generation, turn_id, result)


func _schedule_production_presentation(generation: int, turn_id: int, result: ProductionService.ProductionResult) -> float:
	# Settle displayed resources at starting balances
	_cancel_economy_animation()
	_animated_player_id = _match.get_active_player_id()
	_displayed_gold = result.starting_gold
	_displayed_military = result.starting_military
	_displayed_faith = result.starting_faith
	_board.cancel_construction()
	if _construction.get_selected_slot() >= 0:
		_construction.clear_selection()
	_refresh()

	var count: int = result.gain_records.size()
	if count == 0 or economy_animation_scale <= 0.0:
		_finish_resolution(generation, turn_id, result.resulting_gold, result.resulting_military, result.resulting_faith)
		return 0.0

	var ordinary_records: Array[Dictionary] = []
	var province_records: Array[Dictionary] = []
	var bank_records: Array[Dictionary] = []
	for rec: Dictionary in result.gain_records:
		var cat: String = rec.get("category", "")
		if cat == "interest" or rec.get("is_interest", false):
			bank_records.append(rec)
		elif cat == "province":
			province_records.append(rec)
		else:
			ordinary_records.append(rec)

	var n_ord: int = ordinary_records.size()
	var n_prov: int = province_records.size()
	var n_bank: int = bank_records.size()
	var pop_dur: float = POP_DURATION * economy_animation_scale

	# Adaptive cascade scheduling (D143, D152, Section 11):
	# Ordinary wave -> Provincial wave -> Bank interest wave.
	var max_wave_duration: float = 1.45 if count > 15 else (0.60 + float(count - 1) * 0.24)
	max_wave_duration = minf(max_wave_duration, MAX_RESOLUTION_DURATION)
	var interval: float = minf(PRODUCTION_INTERVAL, (max_wave_duration - POP_DURATION) / maxi(1, count - 1)) * economy_animation_scale

	var ord_span: float = float(maxi(0, n_ord - 1)) * interval
	var prov_wave_start: float = float(n_ord) * interval if n_ord > 0 else 0.0
	var prov_span: float = float(maxi(0, n_prov - 1)) * interval
	var bank_wave_start: float = prov_wave_start + (float(n_prov) * interval if n_prov > 0 else 0.0)
	var total_duration: float = (float(count - 1) * interval) + pop_dur

	# Partition credited amounts by wave
	var ord_gold: int = 0
	var ord_mil: int = 0
	var ord_faith: int = 0
	for rec: Dictionary in ordinary_records:
		var amt: int = rec.get("amount", rec.get("gain", 0))
		match rec.get("resource_type", ResourceType.Type.GOLD):
			ResourceType.Type.GOLD: ord_gold += amt
			ResourceType.Type.MILITARY: ord_mil += amt
			ResourceType.Type.FAITH: ord_faith += amt

	var prov_gold: int = 0
	var prov_mil: int = 0
	var prov_faith: int = 0
	for rec: Dictionary in province_records:
		var amt: int = rec.get("amount", rec.get("gain", 0))
		match rec.get("resource_type", ResourceType.Type.GOLD):
			ResourceType.Type.GOLD: prov_gold += amt
			ResourceType.Type.MILITARY: prov_mil += amt
			ResourceType.Type.FAITH: prov_faith += amt

	var bank_gold: int = 0
	for rec: Dictionary in bank_records:
		bank_gold += rec.get("amount", rec.get("gain", 0))

	_economy_tween = create_tween().set_parallel()
	var cell_pop_counts: Dictionary = {}

	# 1. Schedule ordinary building pops & counter
	for i: int in range(n_ord):
		var rec: Dictionary = ordinary_records[i]
		var gain: int = rec.get("amount", rec.get("gain", 0))
		var cell: Vector2i = rec.coords
		var res_type: ResourceType.Type = rec.get("resource_type", ResourceType.Type.GOLD)
		var pop_idx: int = cell_pop_counts.get(cell, 0)
		cell_pop_counts[cell] = pop_idx + 1
		var pop_offset := Vector2(0, -pop_idx * 16.0)

		var t_start: float = float(i) * interval
		if t_start <= 0.001:
			_board.show_resource_pop(cell, gain, pop_dur, theme, res_type, pop_offset)
		else:
			_economy_tween.tween_callback(_board.show_resource_pop.bind(cell, gain, pop_dur, theme, res_type, pop_offset)).set_delay(t_start)

	var ord_counter_dur: float = (ord_span + interval) if (n_prov > 0 or n_bank > 0) else maxf(0.01, ord_span + pop_dur * 0.5)
	if ord_gold > 0:
		_economy_tween.tween_method(
			_set_displayed_resource.bind(ResourceType.Type.GOLD),
			result.starting_gold,
			result.starting_gold + ord_gold,
			ord_counter_dur
		)
	if ord_mil > 0:
		_economy_tween.tween_method(
			_set_displayed_resource.bind(ResourceType.Type.MILITARY),
			result.starting_military,
			result.starting_military + ord_mil,
			ord_counter_dur
		)
	if ord_faith > 0:
		_economy_tween.tween_method(
			_set_displayed_resource.bind(ResourceType.Type.FAITH),
			result.starting_faith,
			result.starting_faith + ord_faith,
			ord_counter_dur
		)

	# 2. Schedule provincial pulses, pops & counter (D158, Section 9, 10)
	if n_prov > 0:
		var pulsed_provinces: Dictionary = {}
		for rec: Dictionary in province_records:
			var pid: StringName = rec.get("province_id", &"")
			if not pid.is_empty() and not pulsed_provinces.has(pid):
				pulsed_provinces[pid] = true
				if prov_wave_start <= 0.001:
					_board.trigger_province_pulse(pid, 0.38 * economy_animation_scale)
				else:
					_economy_tween.tween_callback(_board.trigger_province_pulse.bind(pid, 0.38 * economy_animation_scale)).set_delay(prov_wave_start)

		for j: int in range(n_prov):
			var rec: Dictionary = province_records[j]
			var gain: int = rec.get("amount", rec.get("gain", 0))
			var cell: Vector2i = rec.coords
			var res_type: ResourceType.Type = rec.get("resource_type", ResourceType.Type.GOLD)
			var pop_idx: int = cell_pop_counts.get(cell, 0)
			cell_pop_counts[cell] = pop_idx + 1
			var pop_offset := Vector2(0, -pop_idx * 20.0)

			var t_start: float = prov_wave_start + float(j) * interval
			_economy_tween.tween_callback(_board.show_resource_pop.bind(cell, gain, pop_dur, theme, res_type, pop_offset)).set_delay(t_start)

		var prov_counter_dur: float = (prov_span + interval) if n_bank > 0 else maxf(0.01, prov_span + pop_dur * 0.5)
		if prov_gold > 0:
			_economy_tween.tween_method(
				_set_displayed_resource.bind(ResourceType.Type.GOLD),
				result.starting_gold + ord_gold,
				result.starting_gold + ord_gold + prov_gold,
				prov_counter_dur
			).set_delay(prov_wave_start)
		if prov_mil > 0:
			_economy_tween.tween_method(
				_set_displayed_resource.bind(ResourceType.Type.MILITARY),
				result.starting_military + ord_mil,
				result.resulting_military,
				prov_counter_dur
			).set_delay(prov_wave_start)
		if prov_faith > 0:
			_economy_tween.tween_method(
				_set_displayed_resource.bind(ResourceType.Type.FAITH),
				result.starting_faith + ord_faith,
				result.resulting_faith,
				prov_counter_dur
			).set_delay(prov_wave_start)

	# 3. Schedule bank interest pops & bank gold counter
	if n_bank > 0:
		for k: int in range(n_bank):
			var rec: Dictionary = bank_records[k]
			var gain: int = rec.get("amount", rec.get("gain", 0))
			var cell: Vector2i = rec.coords
			var res_type: ResourceType.Type = rec.get("resource_type", ResourceType.Type.GOLD)
			var pop_idx: int = cell_pop_counts.get(cell, 0)
			cell_pop_counts[cell] = pop_idx + 1
			var pop_offset := Vector2(0, -pop_idx * 16.0)

			var t_start: float = bank_wave_start + float(k) * interval
			_economy_tween.tween_callback(_board.show_resource_pop.bind(cell, gain, pop_dur, theme, res_type, pop_offset)).set_delay(t_start)

		if bank_gold > 0:
			var bank_span: float = float(maxi(0, n_bank - 1)) * interval
			var bank_counter_dur: float = maxf(0.01, bank_span + minf(0.30 * economy_animation_scale, pop_dur * 0.5))
			_economy_tween.tween_method(
				_set_displayed_resource.bind(ResourceType.Type.GOLD),
				result.starting_gold + ord_gold + prov_gold,
				result.resulting_gold,
				bank_counter_dur
			).set_delay(bank_wave_start)

	# Finish resolution after total presentation completes
	_economy_tween.tween_callback(_finish_resolution.bind(
		generation, turn_id, result.resulting_gold, result.resulting_military, result.resulting_faith
	)).set_delay(total_duration)
	return total_duration


func _finish_resolution(generation: int, turn_id: int, resulting_gold: int, res_mil: int = -1, res_faith: int = -1) -> void:
	if not is_inside_tree() or generation != _match.get_match_generation() \
			or turn_id != _match.get_turn_id() or not _is_resolving():
		return
	_displayed_gold = resulting_gold
	if res_mil >= 0:
		_displayed_military = res_mil
	if res_faith >= 0:
		_displayed_faith = res_faith
	_hud.set_displayed_resources(_animated_player_id, _displayed_gold, _displayed_military, _displayed_faith)
	_board.clear_resource_pops()
	_economy_tween = null
	_animated_player_id = 0
	_match.complete_turn_resolution(turn_id)


func _on_construction_paid(cell: Vector2i, player_id: int, before: int, after: int, deductions: Dictionary = {}) -> void:
	if economy_animation_scale <= 0.0:
		return
	if deductions.is_empty():
		deductions[ResourceType.Type.GOLD] = before - after

	_cancel_economy_animation()
	_animated_player_id = player_id

	var player: PlayerState = _match.get_player(player_id)
	if player == null:
		return

	_economy_tween = create_tween().set_parallel()
	var offset_idx: int = 0

	for res_type: ResourceType.Type in deductions:
		var spent_amount: int = deductions[res_type]
		if spent_amount <= 0:
			continue

		var pop_offset := Vector2(0, -offset_idx * 16.0)
		offset_idx += 1
		_board.show_resource_pop(cell, -spent_amount, POP_DURATION * economy_animation_scale, theme, res_type, pop_offset)

		var final_val: int = player.get_resource(res_type)
		var start_val: int = final_val + spent_amount

		match res_type:
			ResourceType.Type.GOLD:
				_displayed_gold = start_val
			ResourceType.Type.MILITARY:
				_displayed_military = start_val
			ResourceType.Type.FAITH:
				_displayed_faith = start_val

		_economy_tween.tween_method(_set_displayed_resource.bind(res_type), start_val, final_val, SPENDING_COUNT_DURATION * economy_animation_scale)

	_economy_tween.chain().tween_callback(_cancel_economy_animation)


func _on_merchant_purchase_completed(player_id: int, coords: Vector2i, _def_id: StringName, price: int) -> void:
	if economy_animation_scale <= 0.0 or price <= 0:
		return
	var player: PlayerState = _match.get_player(player_id)
	if player == null:
		return
	var after: int = player.gold
	var before: int = after + price
	var from: int = _displayed_gold if _animated_player_id == player_id else before
	_cancel_economy_animation()
	_animated_player_id = player_id
	_displayed_gold = from
	_board.show_resource_pop(coords, -price, POP_DURATION * economy_animation_scale, theme, ResourceType.Type.GOLD)
	_economy_tween = create_tween()
	_economy_tween.tween_method(_set_displayed_gold, from, after, SPENDING_COUNT_DURATION * economy_animation_scale)
	_economy_tween.finished.connect(_cancel_economy_animation)


func _set_displayed_resource(amount: int, res_type: ResourceType.Type) -> void:
	match res_type:
		ResourceType.Type.GOLD:
			_displayed_gold = amount
		ResourceType.Type.MILITARY:
			_displayed_military = amount
		ResourceType.Type.FAITH:
			_displayed_faith = amount
	_hud.set_displayed_resource(_animated_player_id, res_type, amount)


func _set_displayed_gold(gold: int) -> void:
	_set_displayed_resource(gold, ResourceType.Type.GOLD)


func _cancel_economy_animation() -> void:
	if _economy_tween != null:
		_economy_tween.kill()
		_economy_tween = null
	if _animated_player_id != 0 and _match != null:
		var p: PlayerState = _match.get_player(_animated_player_id)
		if p != null:
			_displayed_gold = p.gold
			_displayed_military = p.military
			_displayed_faith = p.faith
			_hud.set_displayed_resources(_animated_player_id, p.gold, p.military, p.faith)
	_animated_player_id = 0


func _is_resolving() -> bool:
	return _match.get_state() == MatchController.State.PLAYER_TURN \
		and _match.get_turn_phase() == MatchController.TurnPhase.RESOLUTION


func _on_rotation_requested(step: int) -> bool:
	if not _allows_actions():
		return false
	var rotated: bool = _board.rotate_selection(step)
	if rotated:
		var selected_slot: int = _construction.get_selected_slot()
		if selected_slot >= 0:
			var pid: int = _match.get_active_player_id()
			var player: PlayerState = _match.get_player(pid)
			var def: TileDefinition = _construction.get_selected_definition()
			if player != null and def != null:
				var m_gold: int = maxi(0, def.placement_cost_gold - player.gold)
				var m_mil: int = maxi(0, def.placement_cost_military - player.military)
				var m_faith: int = maxi(0, def.placement_cost_faith - player.faith)
				if m_gold > 0 or m_mil > 0 or m_faith > 0:
					if m_mil == 0 and m_faith == 0:
						_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_GOLD, m_gold)
					else:
						_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_RESOURCES, m_gold, m_mil, m_faith)
				elif player.placement_allowance <= 0:
					_construction.set_restriction(ConstructionPanel.PlacementRestriction.ALLOWANCE_EXHAUSTED)
				elif not _board.has_eligible_cells():
					_construction.set_restriction(ConstructionPanel.PlacementRestriction.NO_COMPATIBLE_CELL)
				else:
					_construction.set_restriction(ConstructionPanel.PlacementRestriction.NONE)
	return rotated


func _on_board_placement_result(cell: Vector2i, accepted: bool) -> void:
	_construction.show_placement_result(cell, accepted)
	if accepted:
		_construction.clear_selection()


func _on_board_construction_selection_changed() -> void:
	if not _board.is_constructing():
		var active_player: PlayerState = _match.get_player(_match.get_active_player_id())
		if active_player != null and active_player.placement_allowance > 0 \
				and _construction._restriction == ConstructionPanel.PlacementRestriction.NONE:
			_construction.clear_selection()
	_sync_construction_orientation()
	_queue_refresh()


func _sync_construction_orientation() -> void:
	var orientation: int = _board.get_selected_orientation()
	var definition: TileDefinition = _construction.get_selected_definition()
	var compatibility: int = -1
	if _board.is_constructing() and definition != null:
		compatibility = int(_match.is_definition_placeable_on_board(
			_match.get_active_player_id(), definition.id, orientation))
	_construction.show_construction_orientation(orientation, _board.can_rotate_selection(), compatibility)


func _is_acquiring() -> bool:
	return _match.get_state() == MatchController.State.PLAYER_TURN \
		and (_match.get_turn_phase() == MatchController.TurnPhase.DRAW or _match.get_turn_phase() == MatchController.TurnPhase.ACQUISITION)


func _allows_actions() -> bool:
	return _displayed_turn_id == _match.get_turn_id() \
		and _match.get_state() == MatchController.State.PLAYER_TURN \
		and _match.get_turn_phase() == MatchController.TurnPhase.ACTIONS \
		and not _acquisition.visible and not _replacement.visible and not _merchant_modal.visible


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
		_board.clear_hover_province()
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


func _on_consult_offers_requested(coords: Vector2i) -> void:
	if not _allows_actions():
		return
	var tile: TileInstance = _match.get_tile(coords)
	if tile == null or tile.owner_id != _match.get_active_player_id():
		return
	var def: TileDefinition = _match.get_tile_definition(tile.definition_id)
	if def == null or not def.is_merchant:
		return
	if tile.purchase_allowance <= 0 or not _match.is_tile_condition_met(coords):
		return

	# Cancel any active construction selection
	_board.cancel_construction()
	_construction.clear_selection()

	var offer_ids: Array[StringName] = _match.get_merchant_offers(coords)
	var offer_defs: Array[TileDefinition] = []
	var offer_compat: Array[bool] = []
	for id: StringName in offer_ids:
		offer_defs.append(_match.get_tile_definition(id))
		offer_compat.append(_match.is_definition_placeable_on_board(_match.get_active_player_id(), id))

	var player: PlayerState = _match.get_player(_match.get_active_player_id())
	if player == null:
		return
	var reserve: Array[TileDefinition] = []
	for res_id: StringName in player.reserve:
		reserve.append(_match.get_tile_definition(res_id))

	_merchant_modal.present(
		coords,
		def,
		player,
		_match.get_turn_id(),
		_match.get_match_generation(),
		player.reserve_revision,
		offer_defs,
		offer_compat,
		reserve,
		_match.get_reserve_capacity()
	)
	_board.clear_hover_province()
	_merchant_modal.open()
	_queue_refresh()


func _on_attack_requested(coords: Vector2i) -> void:
	if not _allows_actions() or _is_province_view():
		return
	if _board != null:
		_board.start_offensive_targeting(coords)


func _on_merchant_purchase_requested(
	coords: Vector2i,
	def_id: StringName,
	generation: int,
	turn_id: int,
	reserve_revision: int,
	replace_index: int,
	player_id: int
) -> void:
	if not _merchant_modal.visible:
		return

	var success: bool = _match.try_purchase_from_merchant(
		coords, def_id, generation, turn_id, reserve_revision, replace_index, player_id
	)
	if success:
		_merchant_modal.close()
		_queue_refresh()
	else:
		_merchant_modal.show_rejection()


func _on_merchant_modal_closed() -> void:
	_queue_refresh()


func _show_acquisition(turn_id: int) -> void:
	var player_id: int = _match.get_active_player_id()
	var definitions: Array[TileDefinition] = []
	var compatible: Array[bool] = []
	for id: StringName in _match.get_acquisition_proposals():
		definitions.append(_match.get_tile_definition(id))
		compatible.append(_match.is_definition_placeable_on_board(player_id, id))
	_board.clear_hover_province()
	_acquisition.present(_match.get_player(player_id), turn_id, _match.get_reserve_capacity(),
		definitions, compatible)
	_acquisition.open()


func _on_panel_quit_requested() -> void:
	if _allows_actions():
		_on_quit_requested()


func _on_board_reset(_house_center: Vector2) -> void:
	_construction.clear_selection()
	_construction.clear_feedback()
	_board.clear_inspection()
	_board.clear_all_province_feedback()
	_queue_refresh()


func _on_match_state_changed() -> void:
	if _match_generation != _match.get_match_generation():
		_match_generation = _match.get_match_generation()
		_cancel_economy_animation()
		_board.clear_all_province_feedback()
		_board.clear_resource_pops()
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
	if not is_inside_tree():
		return
	var turn_id: int = _match.get_turn_id()
	var generation: int = _match.get_match_generation()
	var turn_changed: bool = _displayed_turn_id != turn_id
	var generation_changed: bool = _displayed_generation != generation
	if turn_changed or generation_changed:
		_displayed_turn_id = turn_id
		_displayed_generation = generation
		_construction.clear_feedback()
		_construction.clear_selection()
		_board.cancel_construction()
		_board.reset_visualization()
		_construction.set_province_view(false)

	var player_one: PlayerState = _match.get_player(1)
	var player_two: PlayerState = _match.get_player(2)
	var winner_id: int = _match.get_winner_id()
	var playing: bool = _match.get_state() == MatchController.State.PLAYER_TURN
	var active_id: int = _match.get_active_player_id()
	var resolving: bool = _is_resolving()

	var active_forecast_gold: int = 0
	var active_forecast_mil: int = 0
	var active_forecast_faith: int = 0
	if playing and not resolving:
		var forecast_res: ProductionService.ProductionResult = _match.forecast_turn_production(active_id)
		if forecast_res != null:
			active_forecast_gold = forecast_res.credited_gold
			active_forecast_mil = forecast_res.credited_military
			active_forecast_faith = forecast_res.credited_faith

	_hud.show_match(
		_match.get_round_number(),
		active_id,
		_match.get_victory_threshold_gold(),
		player_one,
		player_two,
		playing,
		active_forecast_gold,
		_animated_player_id,
		_displayed_gold,
		_match.get_victory_threshold_military(),
		_match.get_victory_threshold_faith(),
		active_forecast_mil,
		active_forecast_faith,
		_displayed_military if _animated_player_id > 0 else -1,
		_displayed_faith if _animated_player_id > 0 else -1
	)

	var acquiring: bool = _is_acquiring()
	var modal_open: bool = acquiring or _merchant_modal.visible
	_viewport.input_blocked = modal_open
	$Layout.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if modal_open or not playing \
		else Control.FOCUS_BEHAVIOR_INHERITED

	if acquiring and (turn_changed or not (_acquisition.visible or _replacement.visible)):
		_replacement.hide()
		_show_acquisition(turn_id)
	elif not acquiring:
		_replacement.hide()
		_acquisition.hide()

	if _merchant_modal.visible:
		if turn_changed or generation_changed or _merchant_modal.get_captured_generation() != generation \
				or _match.get_turn_phase() != MatchController.TurnPhase.ACTIONS or not playing:
			_merchant_modal.close()

	var active_player: PlayerState = _match.get_player(active_id)
	var reserve_defs: Array[TileDefinition] = []
	var reserve_compatibility: Dictionary = {}
	var allowance: int = 0
	if active_player != null:
		allowance = active_player.placement_allowance
		for def_id: StringName in active_player.reserve:
			var def: TileDefinition = _match.get_tile_definition(def_id)
			if def != null:
				reserve_defs.append(def)
				if not reserve_compatibility.has(def_id):
					reserve_compatibility[def_id] = _match.is_definition_placeable_on_board(active_id, def_id)

	var can_act: bool = playing and _match.get_turn_phase() == MatchController.TurnPhase.ACTIONS
	_construction.update_reserve(
		reserve_defs,
		_match.get_reserve_capacity(),
		allowance,
		can_act,
		acquiring,
		active_player.gold if active_player != null else 0,
		resolving,
		active_player.military if active_player != null else 0,
		active_player.faith if active_player != null else 0,
		reserve_compatibility
	)
	if _construction.get_selected_slot() >= 0:
		_sync_construction_orientation()

	var selected_slot: int = _construction.get_selected_slot()
	if can_act and not _is_province_view() and selected_slot >= 0 and active_player != null and selected_slot < active_player.reserve.size():
		var def: TileDefinition = _match.get_tile_definition(active_player.reserve[selected_slot])
		if def != null:
			var m_gold: int = maxi(0, def.placement_cost_gold - active_player.gold)
			var m_mil: int = maxi(0, def.placement_cost_military - active_player.military)
			var m_faith: int = maxi(0, def.placement_cost_faith - active_player.faith)
			if m_gold > 0 or m_mil > 0 or m_faith > 0:
				if m_mil == 0 and m_faith == 0:
					_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_GOLD, m_gold)
				else:
					_construction.set_restriction(ConstructionPanel.PlacementRestriction.INSUFFICIENT_RESOURCES, m_gold, m_mil, m_faith)
			elif active_player.placement_allowance <= 0:
				_construction.set_restriction(ConstructionPanel.PlacementRestriction.ALLOWANCE_EXHAUSTED)
			elif not _board.has_eligible_cells():
				_construction.set_restriction(ConstructionPanel.PlacementRestriction.NO_COMPATIBLE_CELL)
			else:
				_construction.set_restriction(ConstructionPanel.PlacementRestriction.NONE)

	if _board.get_inspected_province() != &"":
		_on_province_inspected(_board.get_inspected_province())
	elif _construction.is_inspecting_board() and _board.get_inspected_cell() != BoardView.NO_CELL:
		_on_tile_inspected(_board.get_inspected_cell())

	if not playing and winner_id != 0:
		var thresholds: Dictionary = {
			ResourceType.Type.GOLD: _match.get_victory_threshold_gold(),
			ResourceType.Type.MILITARY: _match.get_victory_threshold_military(),
			ResourceType.Type.FAITH: _match.get_victory_threshold_faith(),
		}
		_board.clear_hover_province()
		_victory.show_winner(
			_match.get_player(winner_id),
			_match.get_round_number(),
			_match.get_winner_victory_paths(),
			thresholds,
			_match.is_territorial_victory()
		)
	else:
		_victory.hide()
	_hud.update_view_selector(_board.has_provinces(), _is_province_view(), _can_switch_view())
