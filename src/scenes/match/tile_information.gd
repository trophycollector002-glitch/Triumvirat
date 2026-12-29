class_name TileInformation
extends VBoxContainer

signal rotation_requested(step: int)
signal consult_offers_requested(coords: Vector2i)
signal attack_requested(coords: Vector2i)

enum Context { DRAFT, MERCHANT, RESERVE, PLACED }

const TAB_INFORMATION: StringName = &"information"
const TAB_DETAILS: StringName = &"details"
const PLACEMENT_VALID := BoardView.PLACEMENT_VALID
const PLACEMENT_INVALID := BoardView.PLACEMENT_INVALID
const _MILITARY := Color("#e67c76")
const _RELIGIOUS := Color("#c384f5")
const _MUTED := Color("#d9cbaa")
const _AMBER := Color("#ffbf7d")
const _MILITARY_DARK := Color("#2a1818")
const _RELIGIOUS_DARK := Color("#24162e")
const DEFAULT_SEGMENT_WIDTH: float = 14.0
const SEGMENT_HEIGHT: float = 10.0
const SEGMENT_GAP: float = 3.0
const _ICONS := {
	&"lock": preload("res://assets/icons/tile_card/lock.svg"),
	&"rotation": preload("res://assets/icons/tile_card/rotation.svg"),
	&"construction": preload("res://assets/icons/tile_card/construction.svg"),
	&"shield": preload("res://assets/icons/tile_card/shield.svg"),
	&"power": preload("res://assets/icons/tile_card/power.svg"),
	&"range": preload("res://assets/icons/tile_card/range.svg"),
	&"cooldown": preload("res://assets/icons/tile_card/cooldown.svg"),
	&"commerce": preload("res://assets/icons/tile_card/commerce.svg"),
}

var _context: Context = Context.RESERVE
var _definition: TileDefinition
var _tile: TileInstance
var _orientation: int
var _can_rotate: bool
var _gold: int
var _military: int
var _faith: int
var _condition_met: bool
var _owner_key: String
var _owner_color: Color
var _province_key: StringName
var _is_owned: bool
var _can_act: bool
var _initial_delay: bool
var _tile_key: Array = []
var _active_tab: StringName = TAB_INFORMATION
var _compatibility: Variant = null
var _current_defense: int = 0
var _max_defense: int = 0
var _current_fervor: int = 0
var _max_fervor: int = 0

@onready var _illustration: TextureRect = %Illustration
@onready var _illustration_outline: Panel = %IllustrationOutline
@onready var _tile_name: Label = %TileName
@onready var _cost: Label = %Cost
@onready var _cost_amounts: ResourceAmountsBar = %CostAmounts
@onready var _production: Label = %Production
@onready var _production_amounts: ResourceAmountsBar = %ProductionAmounts


func _ready() -> void:
	%RotateClockwise.pressed.connect(func() -> void: rotation_requested.emit(1))
	%RotateCounterclockwise.pressed.connect(func() -> void: rotation_requested.emit(-1))
	%InformationTab.pressed.connect(select_tab.bind(TAB_INFORMATION))
	%DetailsTab.pressed.connect(select_tab.bind(TAB_DETAILS))
	%IntegrityGauge.draw.connect(_draw_integrity)
	%RangeDiagram.draw.connect(_draw_range)
	%RangeDiagram.resized.connect(%RangeDiagram.queue_redraw)
	%IntegrityGauge.resized.connect(%IntegrityGauge.queue_redraw)
	%FervorGauge.draw.connect(_draw_fervor)
	%FervorGauge.resized.connect(%FervorGauge.queue_redraw)
	%AttackButton.pressed.connect(func() -> void:
		if _tile != null and not %AttackButton.disabled:
			attack_requested.emit(_tile.grid_coords))
	%ConsultOffersButton.pressed.connect(func() -> void:
		if _tile != null and not %ConsultOffersButton.disabled:
			consult_offers_requested.emit(_tile.grid_coords))

	%Glyph.texture = _ICONS[&"construction"]
	%AcquisitionIcon.texture = _ICONS[&"commerce"]
	%DefenseIcon.texture = _ICONS[&"shield"]
	%DefenseIcon.modulate = _MILITARY
	%FervorIcon.texture = _ICONS[&"shield"]
	%FervorIcon.modulate = _RELIGIOUS
	%CommerceIcon.texture = _ICONS[&"commerce"]
	%RotateClockwise.icon = _ICONS[&"rotation"]
	%RotateCounterclockwise.icon = preload("res://assets/icons/tile_card/rotation_reverse.svg")
	%PowerIcon.texture = _ICONS[&"power"]
	%RangeIcon.texture = _ICONS[&"range"]
	%CooldownIcon.texture = _ICONS[&"cooldown"]
	for icon: TextureRect in [%PowerIcon, %RangeIcon, %CooldownIcon]:
		icon.modulate = _MILITARY
	%ActivationIcon.texture = _resource_icon(ResourceType.Type.MILITARY)
	%AttackButton.icon = %ActivationIcon.texture
	%BankIcon.texture = _resource_icon(ResourceType.Type.GOLD)


func show_tile(definition: TileDefinition, orientation: int = 0, can_rotate: bool = false,
		player_gold: int = -1, player_military: int = -1, player_faith: int = -1,
		context: Context = Context.RESERVE, slot: int = -1,
		compatibility: Variant = null) -> void:
	_context = context
	_definition = definition
	_tile = null
	_orientation = orientation
	_can_rotate = can_rotate
	_gold = player_gold
	_military = player_military
	_faith = player_faith
	_compatibility = compatibility
	_update_selection([context, definition.id, slot])


func show_inspected_tile(tile: TileInstance, definition: TileDefinition, condition_met: bool,
		owner_key: String, owner_color: Color, is_owned: bool, can_act: bool,
		player_military: int, province_key: StringName, initial_delay: bool,
		player_faith: int = -1) -> void:
	_context = Context.PLACED
	_definition = definition
	_tile = tile
	_orientation = tile.orientation
	_condition_met = condition_met
	_owner_key = owner_key
	_owner_color = owner_color
	_province_key = province_key
	_is_owned = is_owned
	_can_act = can_act
	_military = player_military
	_faith = player_faith
	_initial_delay = initial_delay
	_compatibility = null
	_update_selection([_context, definition.id, tile.grid_coords, tile.owner_id, tile.placement_sequence])


func clear_tile() -> void:
	_definition = null
	_tile = null
	_compatibility = null
	_tile_key.clear()
	select_tab(TAB_INFORMATION)
	_update_illustration_outline()


func _update_selection(key: Array) -> void:
	if _tile_key != key:
		_active_tab = TAB_INFORMATION
		_tile_key = key
	_illustration.texture = load(_definition.get_texture_path(_orientation)) as Texture2D
	%DetailsTab.visible = has_details()
	if not has_details() and _active_tab == TAB_DETAILS:
		select_tab(TAB_INFORMATION)
	else:
		select_tab(_active_tab)
	_update_text()
	_update_illustration_outline()


func set_compatibility(placeable: Variant) -> void:
	_compatibility = placeable
	_update_illustration_outline()


func get_compatibility() -> Variant:
	return _compatibility


func get_illustration_outline_color() -> Color:
	if is_node_ready() and %IllustrationOutline.visible and %IllustrationOutline.has_theme_stylebox(&"panel"):
		var sb := %IllustrationOutline.get_theme_stylebox(&"panel") as StyleBoxFlat
		if sb != null and sb.border_width_left > 0:
			return sb.border_color
	return Color.TRANSPARENT


func has_illustration_outline() -> bool:
	return is_node_ready() and %IllustrationOutline.visible


func _update_illustration_outline() -> void:
	if not is_node_ready():
		return
	var placeable_val: Variant = _compatibility
	var show_outline: bool = (_tile == null and placeable_val != null and _context != Context.PLACED)
	%IllustrationOutline.visible = show_outline
	if show_outline:
		var style: StyleBoxFlat
		if %IllustrationOutline.has_theme_stylebox_override(&"panel"):
			style = (%IllustrationOutline.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		elif %IllustrationOutline.has_theme_stylebox(&"panel"):
			style = (%IllustrationOutline.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		else:
			style = StyleBoxFlat.new()
			style.bg_color = Color.TRANSPARENT
		style.border_color = compatibility_color(bool(placeable_val))
		style.set_border_width_all(2)
		%IllustrationOutline.add_theme_stylebox_override(&"panel", style)


static func compatibility_color(placeable: bool) -> Color:
	return PLACEMENT_VALID if placeable else PLACEMENT_INVALID


static func show_compatibility(target: Control, placeable: bool) -> void:
	if target is TileInformation:
		(target as TileInformation).set_compatibility(placeable)
	elif target != null:
		var info: TileInformation = target.find_child("TileInformation", true, false) as TileInformation
		if info == null:
			for child: Node in target.find_children("*", "TileInformation", true, false):
				info = child as TileInformation
				break
		if info != null:
			info.set_compatibility(placeable)


func has_details() -> bool:
	if _definition == null:
		return false
	var has_targeting: bool = _definition.has_offensive_ability
	var has_conditional_road: bool = _definition.requires_road_connection
	var has_merchant_rules: bool = _definition.is_merchant
	return has_targeting or has_conditional_road or has_merchant_rules


func select_tab(tab: StringName) -> void:
	if tab not in [TAB_INFORMATION, TAB_DETAILS]:
		return
	if tab == TAB_DETAILS and not has_details():
		tab = TAB_INFORMATION
	_active_tab = tab
	%Information.visible = tab == TAB_INFORMATION
	%Details.visible = tab == TAB_DETAILS
	%InformationTab.set_pressed_no_signal(tab == TAB_INFORMATION)
	%DetailsTab.set_pressed_no_signal(tab == TAB_DETAILS)


func get_active_tab() -> StringName:
	return _active_tab


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _definition != null:
		_update_text()


func _update_text() -> void:
	_tile_name.text = _definition.name_key
	%Category.text = _category()
	%Category.visible = not %Category.text.is_empty() and _tile == null
	%Owner.visible = _tile != null
	%Province.visible = _tile != null and not _province_key.is_empty()
	if _tile != null:
		var owner_name: String = tr(&"ACTIVE_PLAYER").format({"player": _tile.owner_id}) if _owner_key.is_empty() else _owner_key
		%Owner.text = tr(&"INSPECTION_OWNER").format({"owner": owner_name})
		%Owner.modulate = _owner_color.lightened(0.35)
		%Province.text = tr(_province_key) if not _province_key.is_empty() else ""

	var rotatable: bool = _definition.get_allowed_orientations().size() > 1
	%Orientation.visible = _tile == null
	%OrientationIcon.visible = not _can_rotate or not rotatable
	%OrientationIcon.texture = _ICONS[&"rotation"] if rotatable else _ICONS[&"lock"]
	%OrientationIcon.tooltip_text = tr(&"CARD_ROTATABLE" if rotatable else &"CARD_FIXED")
	%RotateClockwise.visible = _can_rotate and rotatable
	%RotateClockwise.tooltip_text = tr(&"ROTATE_CLOCKWISE")
	%RotateCounterclockwise.visible = _can_rotate and rotatable
	%RotateCounterclockwise.tooltip_text = tr(&"ROTATE_COUNTERCLOCKWISE")

	_update_costs()
	_update_production()
	_update_defense()
	_update_offense()
	_update_commerce()
	_update_details()


func _category() -> String:
	if _definition.has_offensive_ability:
		return tr(&"CATEGORY_MILITARY")
	if _definition.is_merchant:
		return tr(&"CATEGORY_MERCHANT")
	if _definition.is_periodic or _definition.requires_road_connection:
		return tr(&"CATEGORY_ECONOMIC")
	if _definition.id == &"church":
		return tr(&"CATEGORY_RELIGIOUS")
	if _definition.id == &"house":
		return tr(&"CATEGORY_RESIDENTIAL")
	if _definition.id in [&"straight_road", &"road_curve", &"road_end"]:
		return tr(&"CATEGORY_ROAD")
	return ""


func _update_costs() -> void:
	%Costs.visible = _tile == null
	%CostRow.visible = _tile == null
	_cost.visible = _tile == null
	%AcquisitionRow.visible = _context == Context.MERCHANT
	%Acquisition.text = tr(&"CARD_ACQUISITION")
	_cost.text = tr(&"CARD_CONSTRUCTION")
	%FreeCost.text = tr(&"CARD_FREE")
	if _context == Context.MERCHANT:
		%AcquisitionAmounts.set_resources(_definition.purchase_price, 0, 0, _gold)
	else:
		%AcquisitionAmounts.clear_amounts()
	if _tile == null:
		_cost_amounts.set_resources(_definition.placement_cost_gold, _definition.placement_cost_military,
			_definition.placement_cost_faith, _gold, _military, _faith)
	else:
		_cost_amounts.clear_amounts()
	%FreeCost.visible = _tile == null and _cost_amounts.get_entry_count() == 0
	_cost.modulate = PLACEMENT_INVALID if _cost_amounts.has_insufficient_resources() else _MUTED


func _update_production() -> void:
	var def := _definition
	var periodic: bool = def.is_periodic
	var conditional: bool = def.requires_road_connection
	var yields: bool = def.production_gold > 0 or def.production_military > 0 or def.production_faith > 0
	var producing: bool = _tile == null or not conditional or _condition_met
	%ProductionBlock.visible = yields or periodic
	_production.text = tr(&"CARD_INTEREST" if periodic else &"CARD_PER_TURN")
	%Status.text = ""
	%ProductionDetails.text = ""
	%BankIcon.visible = periodic
	%BankYield.visible = periodic
	if periodic:
		_production_amounts.clear_amounts()
		%BankYield.text = "%d%%" % def.periodic_interest_rate_percent
		%Status.text = tr(&"CARD_EVERY_OWNER_TURNS").format({"turns": def.periodic_cycle_turns})
		%Status.modulate = _MUTED
		if _tile != null:
			var progress: int = _tile.periodic_cycle_progress
			%Status.text = "%s  ·  %d/%d" % [%Status.text, progress, def.periodic_cycle_turns]
			%ProductionDetails.text = tr(&"CARD_BANK_PROGRESS").format({
				"progress": progress, "turns": def.periodic_cycle_turns})
			if progress >= def.periodic_cycle_turns - 1:
				%Status.text += "  ·  " + tr(&"CARD_DUE")
				%Status.modulate = PLACEMENT_VALID
				%ProductionDetails.text += "\n" + tr(&"CARD_BANK_DUE")
	else:
		if producing:
			_production_amounts.set_resources(def.production_gold, def.production_military, def.production_faith,
				-1, -1, -1, true)
		else:
			_production_amounts.clear_amounts()
			_production.text = tr(&"CARD_PRODUCTION")
		if conditional and yields:
			%ProductionDetails.text = tr(&"SPECIAL_ROAD_REQ_DESC")
			%Status.text = tr(&"CARD_ROAD_REQUIRED" if _tile == null else (
				&"CARD_PRODUCTION_ACTIVE" if producing else &"CARD_PRODUCTION_INACTIVE"))
			%Status.modulate = PLACEMENT_VALID if _tile != null and producing else _AMBER
	%Status.visible = not %Status.text.is_empty()
	%ProductionDetails.visible = not %ProductionDetails.text.is_empty()


func _update_defense() -> void:
	if _definition == null:
		return

	var def := _definition
	_max_defense = def.military_resistance
	_max_fervor = def.religious_resistance

	if _tile != null:
		_current_defense = _tile.physical_integrity
		_current_fervor = _tile.religious_loyalty
	else:
		_current_defense = _max_defense
		_current_fervor = _max_fervor

	%IntegrityLabel.text = tr(&"CARD_DEFENSE")
	%FervorLabel.text = tr(&"CARD_FERVOR")

	%IntegrityGauge.show()
	%FervorGauge.show()

	var defense_tooltip: String = tr(&"CARD_DEFENSE_VALUE_TOOLTIP").format({
		"current": _current_defense,
		"max": _max_defense,
	})
	var fervor_tooltip: String = tr(&"CARD_FERVOR_VALUE_TOOLTIP").format({
		"current": _current_fervor,
		"max": _max_fervor,
	})

	%IntegrityGauge.tooltip_text = defense_tooltip
	%DefenseRow.tooltip_text = defense_tooltip
	%DefenseIcon.tooltip_text = defense_tooltip
	%IntegrityLabel.tooltip_text = defense_tooltip

	%FervorGauge.tooltip_text = fervor_tooltip
	%FervorRow.tooltip_text = fervor_tooltip
	%FervorIcon.tooltip_text = fervor_tooltip
	%FervorLabel.tooltip_text = fervor_tooltip

	%IntegrityGauge.queue_redraw()
	%FervorGauge.queue_redraw()

	# Details view: Clear redundant defense text (Section 4)
	%DefenseDetails.text = ""
	%DefenseDetails.hide()


func _update_offense() -> void:
	var def := _definition
	var has_attack: bool = def.has_offensive_ability
	%Offense.visible = has_attack
	%Targeting.visible = has_attack
	%AttackDetails.visible = false
	%AttackButton.visible = has_attack and _tile != null and _is_owned and _can_act
	if not has_attack:
		return

	var is_faith: bool = (def.offensive_pillar == ResourceType.Type.FAITH)
	var cost: int = def.offensive_cost_faith if is_faith else def.offensive_cost_military

	%PowerStat.text = str(def.offensive_power)
	%RangeStat.text = str(def.offensive_range)
	%CooldownStat.text = str(def.offensive_cooldown_turns)
	%ActivationStat.text = str(cost)
	%ActivationIcon.texture = _resource_icon(def.offensive_pillar)
	%ActivationIcon.modulate = _RELIGIOUS if is_faith else _MILITARY
	%ActivationIcon.tooltip_text = tr(&"CARD_ATTACK_COST_FAITH_TOOLTIP" if is_faith else &"CARD_ATTACK_COST_TOOLTIP")

	%PowerCaption.text = tr(&"CARD_POWER")
	%RangeCaption.text = tr(&"CARD_RANGE")
	%CooldownCaption.text = tr(&"CARD_COOLDOWN")
	%ActivationCaption.text = tr(&"CARD_ACTIVATION")
	%PowerIcon.tooltip_text = %PowerCaption.text
	%RangeIcon.tooltip_text = tr(&"CARD_RANGE_TOOLTIP")
	%CooldownIcon.tooltip_text = tr(&"CARD_COOLDOWN_TOOLTIP")
	%TargetingDetails.text = tr(&"CARD_TARGETING_DETAILS")
	%RangeDiagram.queue_redraw()

	var status: String = ""
	var ready: bool = false
	if _tile != null:
		if _initial_delay:
			status = tr(&"CARD_INITIAL_DELAY")
		elif _tile.is_active_ability_locked:
			status = tr(&"STATUS_ABILITY_LOCKED")
		elif _tile.offensive_cooldown_turns > 0:
			status = tr(&"CARD_COOLDOWN_LEFT").format({"turns": _tile.offensive_cooldown_turns})
		elif is_faith and _faith >= 0 and _faith < cost:
			status = tr(&"STATUS_INSUFFICIENT_FAITH")
		elif not is_faith and _military >= 0 and _military < cost:
			status = tr(&"STATUS_INSUFFICIENT_MILITARY")
		elif _is_owned and not _can_act:
			status = tr(&"CARD_ACTION_PHASE_ONLY")
		else:
			status = tr(&"STATUS_READY")
			ready = true
	%AbilityStatusLabel.visible = _tile != null
	%AbilityStatusLabel.text = status
	%AbilityStatusLabel.modulate = PLACEMENT_VALID if ready else _AMBER

	# Details view: Clear redundant attack stats (Section 4)
	%AttackDetails.text = ""
	%AttackDetails.hide()

	var action_key: StringName = &"CARD_CONVERT_ACTION" if is_faith else &"CARD_ATTACK_ACTION"
	%AttackButton.text = tr(action_key).format({"cost": cost})
	%AttackButton.disabled = not ready


func _update_details() -> void:
	var can_show: bool = has_details()
	%DetailsTab.visible = can_show
	if not can_show:
		%DetailBlock.hide()
		%Targeting.hide()
		if _active_tab == TAB_DETAILS:
			select_tab(TAB_INFORMATION)
		return

	var def := _definition
	var has_targeting: bool = def.has_offensive_ability
	%Targeting.visible = has_targeting
	if has_targeting:
		%TargetingDetails.text = tr(&"CARD_TARGETING_DETAILS")
		%RangeDiagram.queue_redraw()

	var has_prod_details: bool = def.requires_road_connection
	%ProductionDetails.visible = has_prod_details
	if has_prod_details:
		%ProductionDetails.text = tr(&"SPECIAL_ROAD_REQ_DESC")

	var has_special_details: bool = def.is_merchant
	%SpecialDetails.visible = has_special_details
	if has_special_details:
		%SpecialDetails.text = tr(&"SPECIAL_MERCHANT_DESC")

	%DefenseDetails.text = ""
	%DefenseDetails.hide()
	%AttackDetails.text = ""
	%AttackDetails.hide()

	%DetailBlock.visible = has_prod_details or has_special_details


func _update_commerce() -> void:
	var merchant: bool = _definition.is_merchant
	%Commerce.visible = merchant
	%SpecialDetails.visible = merchant
	%SpecialDetails.text = tr(&"SPECIAL_MERCHANT_DESC") if merchant else ""
	%CommerceIcon.tooltip_text = tr(&"CARD_COMMERCE")
	%ConsultOffersButton.visible = merchant and _tile != null and _is_owned and _can_act
	%ConsultOffersButton.text = tr(&"MERCHANT_CONSULT_OFFERS")
	var available: bool = merchant and _tile != null and _condition_met and _tile.purchase_allowance > 0
	%ConsultOffersButton.disabled = not available
	%Action.visible = _context in [Context.RESERVE, Context.PLACED]
	if merchant:
		var key: StringName = &"CARD_MERCHANT_OFFERS"
		if _tile != null:
			if not _condition_met:
				key = &"MERCHANT_STATUS_DISCONNECTED"
			elif not available:
				key = &"MERCHANT_STATUS_USED"
			else:
				key = &"CARD_TRADES_LEFT"
		%MerchantStatusLabel.text = tr(key)
		if available:
			%MerchantStatusLabel.text = %MerchantStatusLabel.text.format({"count": _tile.purchase_allowance})
		%MerchantStatusLabel.modulate = PLACEMENT_VALID if available else _MUTED


func _resource_icon(type: ResourceType.Type) -> Texture2D:
	return load(ResourceType.get_icon_path(type)) as Texture2D


func _get_segment_width(gauge: Control, maximum: int) -> float:
	if maximum <= 0:
		return DEFAULT_SEGMENT_WIDTH
	var available_width: float = gauge.size.x
	var total_needed: float = maximum * DEFAULT_SEGMENT_WIDTH + (maximum - 1) * SEGMENT_GAP
	if available_width > 0.0 and total_needed > available_width:
		return maxf(2.0, (available_width - (maximum - 1) * SEGMENT_GAP) / maximum)
	return DEFAULT_SEGMENT_WIDTH


func _draw_gauge(gauge: Control, current: int, maximum: int, fill_color: Color, dark_interior: Color) -> void:
	if maximum <= 0:
		return
	var seg_width: float = _get_segment_width(gauge, maximum)
	var y_offset: float = maxf(0.0, (gauge.size.y - SEGMENT_HEIGHT) / 2.0)
	for i: int in range(maximum):
		var rect := Rect2(i * (seg_width + SEGMENT_GAP), y_offset, seg_width, SEGMENT_HEIGHT)
		if i < current:
			gauge.draw_rect(rect, fill_color, true)
		else:
			gauge.draw_rect(rect, dark_interior, true)
			gauge.draw_rect(rect, fill_color, false, 1.0)


func _draw_integrity() -> void:
	if _definition == null:
		return
	_draw_gauge(%IntegrityGauge, _current_defense, _max_defense, _MILITARY, _MILITARY_DARK)


func _draw_fervor() -> void:
	if _definition == null:
		return
	_draw_gauge(%FervorGauge, _current_fervor, _max_fervor, _RELIGIOUS, _RELIGIOUS_DARK)


func get_defense_gauge_data() -> Dictionary:
	return {
		"current": _current_defense,
		"maximum": _max_defense,
		"segments_total": _max_defense,
		"segments_filled": _current_defense,
		"segments_empty": _max_defense - _current_defense,
		"segment_width": _get_segment_width(%IntegrityGauge, _max_defense),
		"segment_height": SEGMENT_HEIGHT,
		"segment_gap": SEGMENT_GAP,
		"tooltip": %IntegrityGauge.tooltip_text,
	}


func get_fervor_gauge_data() -> Dictionary:
	return {
		"current": _current_fervor,
		"maximum": _max_fervor,
		"segments_total": _max_fervor,
		"segments_filled": _current_fervor,
		"segments_empty": _max_fervor - _current_fervor,
		"segment_width": _get_segment_width(%FervorGauge, _max_fervor),
		"segment_height": SEGMENT_HEIGHT,
		"segment_gap": SEGMENT_GAP,
		"tooltip": %FervorGauge.tooltip_text,
	}


static func calculate_gauge_segments(current: int, maximum: int, available_width: float = 180.0) -> Dictionary:
	var total: int = maxi(0, maximum)
	var filled: int = clampi(current, 0, total)
	var empty: int = total - filled
	var seg_width: float = DEFAULT_SEGMENT_WIDTH
	var total_needed: float = total * DEFAULT_SEGMENT_WIDTH + (total - 1) * SEGMENT_GAP
	if available_width > 0.0 and total_needed > available_width:
		seg_width = maxf(2.0, (available_width - (total - 1) * SEGMENT_GAP) / total)
	return {
		"total": total,
		"filled": filled,
		"empty": empty,
		"segment_width": seg_width,
		"segment_height": SEGMENT_HEIGHT,
		"segment_gap": SEGMENT_GAP,
	}


func _draw_range() -> void:
	if _definition == null:
		return
	var diagram: Control = %RangeDiagram
	var radius: int = _definition.offensive_range
	var step: float = diagram.size.x / (2 * radius + 1)
	var gap: float = minf(1.0, step * 0.2)
	var center: Vector2 = diagram.size / 2.0
	var is_faith: bool = (_definition.offensive_pillar == ResourceType.Type.FAITH)
	var outer_color: Color = Color("#5a2e72") if is_faith else Color("#7d4740")
	for y: int in range(-radius, radius + 1):
		for x: int in range(-(radius - absi(y)), radius - absi(y) + 1):
			var color: Color = Color("#d8bc85") if x == 0 and y == 0 else outer_color
			var position: Vector2 = center + Vector2(x - 0.5, y - 0.5) * step
			diagram.draw_rect(Rect2(position, Vector2.ONE * (step - gap)), color)
