class_name TileInformation
extends VBoxContainer

signal rotation_requested(step: int)
signal consult_offers_requested(coords: Vector2i)
signal attack_requested(coords: Vector2i)

const TAB_CONSTRUCTION: StringName = &"construction"
const TAB_DEFENSE: StringName = &"defense"
const TAB_ATTACK: StringName = &"attack"
const TAB_SPECIAL: StringName = &"special"

var _definition: TileDefinition
var _orientation: int = 0
var _can_rotate: bool = false
var _player_gold: int = -1
var _player_military: int = -1
var _player_faith: int = -1
var _max_physical: int = 1
var _max_loyalty: int = 1

# Inspection state
var _is_inspection: bool = false
var _inspected_tile: TileInstance
var _condition_met: bool = false
var _owner_name: String = ""
var _owner_color: Color = Color.WHITE
var _is_owned: bool = false
var _can_act: bool = false

# Tab tracking
var _active_tab: StringName = TAB_CONSTRUCTION
var _last_tile_identity: String = ""

# --- Header Nodes ---
@onready var _illustration: TextureRect = %Illustration
@onready var _tile_name: Label = %TileName
@onready var _owner: Label = %Owner
@onready var _category: Label = %Category
@onready var _description: Label = %Description
@onready var _rotation_controls: HBoxContainer = %RotationControls
@onready var _rotate_ccw: Button = %RotateCounterclockwise
@onready var _rotate_cw: Button = %RotateClockwise

# --- Permanent Summary Nodes ---
@onready var _summary_card: PanelContainer = %SummaryCard
@onready var _summary_cost_badge: HBoxContainer = %SummaryCostBadge
@onready var _summary_cost_icon: TextureRect = %SummaryCostIcon
@onready var _summary_cost_label: Label = %SummaryCostLabel
@onready var _summary_prod_badge: HBoxContainer = %SummaryProdBadge
@onready var _summary_prod_icon: TextureRect = %SummaryProdIcon
@onready var _summary_prod_label: Label = %SummaryProdLabel
@onready var _summary_integrity_badge: HBoxContainer = %SummaryIntegrityBadge
@onready var _summary_integrity_icon: TextureRect = %SummaryIntegrityIcon
@onready var _summary_integrity_label: Label = %SummaryIntegrityLabel

# --- Tab Navigation Nodes ---
@onready var _tab_header: HBoxContainer = %TabHeader
@onready var _tab_construction: Button = %TabConstruction
@onready var _tab_defense: Button = %TabDefense
@onready var _tab_attack: Button = %TabAttack
@onready var _tab_special: Button = %TabSpecial

# --- Panels Container & Detail Panels ---
@onready var _panels_container: PanelContainer = %PanelsContainer
@onready var _panel_construction: VBoxContainer = %ConstructionPanel
@onready var _cost: Label = %Cost
@onready var _cost_amounts: ResourceAmountsBar = %CostAmounts
@onready var _production: Label = %Production
@onready var _production_amounts: ResourceAmountsBar = %ProductionAmounts
@onready var _requirement_label: Label = %RequirementLabel
@onready var _compatibility: Label = %Compatibility

@onready var _panel_defense: VBoxContainer = %DefensePanel
@onready var _resistance_label: Label = %ResistanceLabel
@onready var _integrity: Label = %IntegrityLabel
@onready var _integrity_gauge: ProgressBar = %IntegrityGauge
@onready var _destruction_note: Label = %DestructionNote

@onready var _panel_attack: VBoxContainer = %AttackPanel
@onready var _attack_power_stat: Label = %PowerStat
@onready var _attack_range_stat: Label = %RangeStat
@onready var _attack_cooldown_stat: Label = %CooldownStat
@onready var _confrontation_action: VBoxContainer = %ConfrontationAction
@onready var _ability_name: Label = %AbilityNameLabel
@onready var _ability_details: Label = %AbilityDetailsLabel
@onready var _ability_costs: ResourceAmountsBar = %AbilityCostAmounts
@onready var _ability_status: Label = %AbilityStatusLabel

@onready var _panel_special: VBoxContainer = %SpecialPanel
@onready var _status: Label = %Status
@onready var _special_desc_label: Label = %SpecialDescLabel
@onready var _merchant_action: VBoxContainer = %MerchantAction
@onready var _merchant_status: Label = %MerchantStatusLabel

# --- Persistent Primary Action ---
@onready var _persistent_action: VBoxContainer = %PersistentAction
@onready var _attack_btn: Button = %AttackButton
@onready var _consult_offers: Button = %ConsultOffersButton


func _ready() -> void:
	_rotate_ccw.pressed.connect(func() -> void: rotation_requested.emit(-1))
	_rotate_cw.pressed.connect(func() -> void: rotation_requested.emit(1))
	_consult_offers.pressed.connect(_on_consult_offers_pressed)
	_attack_btn.pressed.connect(_on_attack_pressed)

	_tab_construction.pressed.connect(select_tab.bind(TAB_CONSTRUCTION))
	_tab_defense.pressed.connect(select_tab.bind(TAB_DEFENSE))
	_tab_attack.pressed.connect(select_tab.bind(TAB_ATTACK))
	_tab_special.pressed.connect(select_tab.bind(TAB_SPECIAL))

	_summary_cost_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.GOLD)) as Texture2D
	_summary_integrity_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.MILITARY)) as Texture2D


func _on_consult_offers_pressed() -> void:
	if _inspected_tile != null and _definition != null and _definition.is_merchant:
		consult_offers_requested.emit(_inspected_tile.grid_coords)


func _on_attack_pressed() -> void:
	if _inspected_tile != null and _definition != null and _definition.has_offensive_ability:
		attack_requested.emit(_inspected_tile.grid_coords)


func show_tile(
	definition: TileDefinition,
	orientation: int = 0,
	can_rotate: bool = false,
	player_gold: int = -1,
	player_military: int = -1,
	player_faith: int = -1
) -> void:
	_is_inspection = false
	_definition = definition
	_orientation = orientation
	_can_rotate = can_rotate
	_player_gold = player_gold
	_player_military = player_military
	_player_faith = player_faith
	_inspected_tile = null
	_is_owned = false
	_can_act = false

	_owner.hide()
	_compatibility.hide()
	_merchant_action.hide()
	_confrontation_action.hide()

	_illustration.texture = load(definition.get_texture_path(orientation)) as Texture2D
	_rotation_controls.visible = can_rotate and not definition.orientation_textures.is_empty()

	_update_available_tabs_and_selection()
	_update_text()


func show_inspected_tile(
	tile: TileInstance,
	definition: TileDefinition,
	condition_met: bool,
	owner_name: String,
	owner_color: Color,
	is_owned: bool = false,
	can_act: bool = false,
	max_physical_integrity: int = 1,
	max_religious_loyalty: int = 1,
	player_military: int = -1,
	player_faith: int = -1
) -> void:
	_is_inspection = true
	_definition = definition
	_inspected_tile = tile
	_orientation = tile.orientation
	_can_rotate = false
	_player_gold = -1
	_player_military = player_military
	_player_faith = player_faith
	_condition_met = condition_met
	_owner_name = owner_name
	_owner_color = owner_color
	_is_owned = is_owned
	_can_act = can_act
	_max_physical = max_physical_integrity
	_max_loyalty = max_religious_loyalty

	_rotation_controls.hide()
	_compatibility.hide()

	_illustration.texture = load(definition.get_texture_path(tile.orientation)) as Texture2D

	_update_available_tabs_and_selection()
	_update_text()


func show_compatibility(placeable: bool) -> void:
	_compatibility.text = "STATUS_COMPATIBLE" if placeable else "STATUS_INCOMPATIBLE"
	_compatibility.modulate = Color("#c4de9f") if placeable else Color("#ffb59c")
	_compatibility.show()


func select_tab(tab_name: StringName) -> void:
	_active_tab = tab_name
	_panel_construction.visible = (_active_tab == TAB_CONSTRUCTION)
	_panel_defense.visible = (_active_tab == TAB_DEFENSE)
	_panel_attack.visible = (_active_tab == TAB_ATTACK)
	_panel_special.visible = (_active_tab == TAB_SPECIAL)

	_tab_construction.button_pressed = (_active_tab == TAB_CONSTRUCTION)
	_tab_defense.button_pressed = (_active_tab == TAB_DEFENSE)
	_tab_attack.button_pressed = (_active_tab == TAB_ATTACK)
	_tab_special.button_pressed = (_active_tab == TAB_SPECIAL)


func get_active_tab() -> StringName:
	return _active_tab


func get_available_tabs() -> Array[StringName]:
	var tabs: Array[StringName] = []
	if _tab_construction.visible:
		tabs.append(TAB_CONSTRUCTION)
	if _tab_defense.visible:
		tabs.append(TAB_DEFENSE)
	if _tab_attack.visible:
		tabs.append(TAB_ATTACK)
	if _tab_special.visible:
		tabs.append(TAB_SPECIAL)
	return tabs


func _update_available_tabs_and_selection() -> void:
	if _definition == null:
		return

	_tab_construction.show()
	_tab_defense.show()

	var has_attack: bool = (_definition.has_offensive_ability and _definition.offensive_pillar == ResourceType.Type.MILITARY)
	_tab_attack.visible = has_attack

	var has_special: bool = (_definition.is_merchant or _definition.is_periodic or _definition.requires_road_connection)
	_tab_special.visible = has_special

	var tile_key: String = ""
	if _is_inspection and _inspected_tile != null:
		tile_key = "inspect_%s_%d_%d" % [_definition.id, _inspected_tile.grid_coords.x, _inspected_tile.grid_coords.y]
	else:
		tile_key = "reserve_%s" % _definition.id

	var is_same_tile: bool = (tile_key == _last_tile_identity)
	_last_tile_identity = tile_key

	if not is_same_tile:
		if not _is_inspection:
			_active_tab = TAB_CONSTRUCTION
		elif has_attack:
			_active_tab = TAB_ATTACK
		elif has_special and _definition.is_merchant:
			_active_tab = TAB_SPECIAL
		else:
			_active_tab = TAB_CONSTRUCTION

	var available: Array[StringName] = get_available_tabs()
	if not available.has(_active_tab):
		_active_tab = available[0] if not available.is_empty() else TAB_CONSTRUCTION

	_tab_header.visible = (available.size() > 1)

	select_tab(_active_tab)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _definition != null:
		_update_text()


func _update_text() -> void:
	if _definition == null:
		return

	# Set raw keys so Godot / tests can read either key or translated string
	_tile_name.text = _definition.name_key
	_category.text = _get_category_text()

	if _is_inspection:
		_owner.text = tr(&"INSPECTION_OWNER").format({"owner": _owner_name})
		_owner.modulate = _owner_color.lightened(0.35)
		_owner.show()
	else:
		_owner.hide()

	if _definition.has_description():
		_description.text = _definition.description_key
		_description.show()
	else:
		_description.text = ""
		_description.hide()

	# Production text & amounts (exact formula from I06)
	if _definition.requires_road_connection:
		_production.text = tr(&"PROD_ROAD_CONNECTED").format({"amount": _definition.production_gold})
		_production_amounts.clear_amounts()
	elif _definition.is_periodic:
		_production.text = tr(&"PROD_PERIODIC_INTEREST").format({
			"rate": _definition.periodic_interest_rate_percent,
			"turns": _definition.periodic_cycle_turns
		})
		_production_amounts.clear_amounts()
	elif _definition.production_gold == 0 and _definition.production_military == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_NONE")
		_production_amounts.clear_amounts()
	elif _definition.production_gold > 0 and _definition.production_military == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_GOLD_PER_TURN").format({"amount": _definition.production_gold})
		_production_amounts.set_resources(_definition.production_gold, 0, 0, -1, -1, -1, true)
	elif _definition.production_military > 0 and _definition.production_gold == 0 and _definition.production_faith == 0:
		_production.text = tr(&"PROD_MILITARY_PER_TURN").format({"amount": _definition.production_military})
		_production_amounts.set_resources(0, _definition.production_military, 0, -1, -1, -1, true)
	elif _definition.production_faith > 0 and _definition.production_gold == 0 and _definition.production_military == 0:
		_production.text = tr(&"PROD_FAITH_PER_TURN").format({"amount": _definition.production_faith})
		_production_amounts.set_resources(0, 0, _definition.production_faith, -1, -1, -1, true)
	else:
		_production.text = tr(&"PROD_PREFIX")
		_production_amounts.set_resources(
			_definition.production_gold,
			_definition.production_military,
			_definition.production_faith,
			-1, -1, -1,
			true
		)

	# Construction Cost text & amounts (exact formula from I06)
	var cost_gold: int = _definition.placement_cost_gold
	var cost_mil: int = _definition.placement_cost_military
	var cost_faith: int = _definition.placement_cost_faith

	if cost_gold == 0 and cost_mil == 0 and cost_faith == 0:
		_cost.text = tr(&"COST_FREE")
		_cost.modulate = Color("#d9cbaa")
		_cost_amounts.clear_amounts()
	else:
		if cost_mil == 0 and cost_faith == 0:
			_cost.text = tr(&"COST_AMOUNT").format({"cost": cost_gold})
		else:
			_cost.text = tr(&"COST_MULTI_PREFIX")

		_cost_amounts.set_resources(
			cost_gold, cost_mil, cost_faith,
			_player_gold, _player_military, _player_faith,
			false
		)

		var affordable: bool = true
		if _player_gold >= 0 and _player_gold < cost_gold:
			affordable = false
		if _player_military >= 0 and _player_military < cost_mil:
			affordable = false
		if _player_faith >= 0 and _player_faith < cost_faith:
			affordable = false

		if affordable:
			_cost.modulate = Color("#d9cbaa")
		else:
			_cost.modulate = Color("#ff847e")

	_cost.visible = not _is_inspection
	_production.show()

	# Inspection status (exact formula from I05/I06)
	if _is_inspection and _inspected_tile != null:
		if _definition.is_merchant:
			if _definition.base_gold_production > 0:
				if _condition_met:
					_status.text = tr(&"INSPECTION_CONDITION_ACTIVE").format({"amount": _definition.base_gold_production})
					_status.modulate = Color("#c4de9f")
				else:
					_status.text = tr(&"INSPECTION_CONDITION_INACTIVE")
					_status.modulate = Color("#ffb59c")
				_status.show()
			else:
				_status.hide()

			_merchant_action.show()
			_consult_offers.text = tr(&"MERCHANT_CONSULT_OFFERS")
			if _is_owned and _can_act:
				_consult_offers.show()
				if _condition_met and _inspected_tile.purchase_allowance > 0:
					_consult_offers.disabled = false
					_merchant_status.text = tr(&"MERCHANT_STATUS_READY")
					_merchant_status.modulate = Color("#c4de9f")
				elif not _condition_met:
					_consult_offers.disabled = true
					_merchant_status.text = tr(&"RESTRICTION_MERCHANT_DISCONNECTED")
					_merchant_status.modulate = Color("#ffb59c")
				else:
					_consult_offers.disabled = true
					_merchant_status.text = tr(&"RESTRICTION_MERCHANT_ALREADY_USED")
					_merchant_status.modulate = Color("#d9cbaa")
			else:
				_consult_offers.hide()
				if not _condition_met:
					_merchant_status.text = tr(&"MERCHANT_STATUS_DISCONNECTED")
					_merchant_status.modulate = Color("#ffb59c")
				elif _inspected_tile.purchase_allowance > 0:
					_merchant_status.text = tr(&"MERCHANT_STATUS_READY")
					_merchant_status.modulate = Color("#c4de9f")
				else:
					_merchant_status.text = tr(&"MERCHANT_STATUS_USED")
					_merchant_status.modulate = Color("#d9cbaa")
		elif _definition.requires_road_connection:
			_merchant_action.hide()
			if _condition_met:
				_status.text = tr(&"INSPECTION_CONDITION_ACTIVE").format({"amount": _definition.base_gold_production})
				_status.modulate = Color("#c4de9f")
			else:
				_status.text = tr(&"INSPECTION_CONDITION_INACTIVE")
				_status.modulate = Color("#ffb59c")
			_status.show()
		elif _definition.is_periodic:
			_merchant_action.hide()
			if _inspected_tile.periodic_cycle_progress >= _definition.periodic_cycle_turns - 1:
				_status.text = tr(&"INSPECTION_CYCLE_DUE").format({"rate": _definition.periodic_interest_rate_percent})
				_status.modulate = Color("#c4de9f")
			else:
				_status.text = tr(&"INSPECTION_CYCLE_PROGRESS").format({
					"progress": _inspected_tile.periodic_cycle_progress,
					"turns": _definition.periodic_cycle_turns
				})
				_status.modulate = Color("#d9cbaa")
			_status.show()
		else:
			_merchant_action.hide()
			_status.hide()
	else:
		_merchant_action.hide()
		_status.hide()

	# Summary Badges
	_update_summary()

	# Detail Panels
	_update_defense_panel()
	_update_attack_panel()
	_update_special_panel()

	# Primary Action
	_update_persistent_action()


func _get_category_text() -> String:
	if _definition == null:
		return ""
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


func _update_summary() -> void:
	var cost_gold: int = _definition.placement_cost_gold
	var cost_mil: int = _definition.placement_cost_military
	var cost_faith: int = _definition.placement_cost_faith
	if cost_gold == 0 and cost_mil == 0 and cost_faith == 0:
		_summary_cost_label.text = tr(&"COST_FREE")
	elif cost_mil == 0 and cost_faith == 0:
		_summary_cost_label.text = "%d" % cost_gold
	else:
		_summary_cost_label.text = "%d/%d/%d" % [cost_gold, cost_mil, cost_faith]
	_summary_cost_badge.show()

	if _definition.production_gold > 0:
		_summary_prod_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.GOLD)) as Texture2D
		_summary_prod_label.text = "+%d/t" % _definition.production_gold
		_summary_prod_badge.show()
	elif _definition.production_military > 0:
		_summary_prod_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.MILITARY)) as Texture2D
		_summary_prod_label.text = "+%d/t" % _definition.production_military
		_summary_prod_badge.show()
	elif _definition.production_faith > 0:
		_summary_prod_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.FAITH)) as Texture2D
		_summary_prod_label.text = "+%d/t" % _definition.production_faith
		_summary_prod_badge.show()
	elif _definition.requires_road_connection and _definition.base_gold_production > 0:
		_summary_prod_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.GOLD)) as Texture2D
		_summary_prod_label.text = "+%d/t" % _definition.base_gold_production
		_summary_prod_badge.show()
	elif _definition.is_periodic:
		_summary_prod_icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.GOLD)) as Texture2D
		_summary_prod_label.text = "+%d%%" % _definition.periodic_interest_rate_percent
		_summary_prod_badge.show()
	else:
		_summary_prod_badge.hide()

	if _is_inspection and _inspected_tile != null:
		_summary_integrity_label.text = "%d/%d" % [_inspected_tile.physical_integrity, _max_physical]
		if _inspected_tile.physical_integrity < _max_physical:
			_summary_integrity_label.modulate = Color("#ffa94d")
		else:
			_summary_integrity_label.modulate = Color("#c4de9f")
	else:
		_summary_integrity_label.text = "%d" % _definition.military_resistance
		_summary_integrity_label.modulate = Color("#dfcca9")
	_summary_integrity_badge.show()


func _update_defense_panel() -> void:
	_resistance_label.text = tr(&"DEFENSE_MIL_RESISTANCE").format({"res": _definition.military_resistance})

	if _is_inspection and _inspected_tile != null:
		_integrity.text = tr(&"INSPECTION_INTEGRITY").format({
			"current": _inspected_tile.physical_integrity,
			"max": _max_physical
		})
		_integrity_gauge.max_value = _max_physical
		_integrity_gauge.value = _inspected_tile.physical_integrity
		_integrity_gauge.show()
	else:
		_integrity.text = tr(&"DEFENSE_INITIAL_INTEGRITY").format({"max": _definition.military_resistance})
		_integrity_gauge.max_value = _definition.military_resistance
		_integrity_gauge.value = _definition.military_resistance
		_integrity_gauge.show()

	_integrity.show()
	_destruction_note.text = tr(&"DEFENSE_DESTRUCTION_NOTE")


func _update_attack_panel() -> void:
	if not _definition.has_offensive_ability or _definition.offensive_pillar != ResourceType.Type.MILITARY:
		_confrontation_action.hide()
		return

	_confrontation_action.show()
	_attack_power_stat.text = tr(&"ATTACK_POWER_STAT").format({"power": _definition.offensive_power})
	_attack_range_stat.text = tr(&"ATTACK_RANGE_STAT").format({"range": _definition.offensive_range})
	_attack_cooldown_stat.text = tr(&"ATTACK_COOLDOWN_STAT").format({"turns": _definition.offensive_cooldown_turns})

	_ability_name.text = tr(&"ABILITY_NAME_MILITARY")
	_ability_name.hide()
	_ability_details.text = tr(&"ABILITY_DETAILS").format({
		"power": _definition.offensive_power,
		"range": _definition.offensive_range
	})
	_ability_details.hide()
	_ability_costs.set_resources(0, _definition.offensive_cost_military, 0, -1, _player_military, -1, false, 13)

	if _is_inspection and _inspected_tile != null:
		if _is_owned and _can_act:
			if _inspected_tile.is_active_ability_locked:
				_ability_status.text = tr(&"STATUS_ABILITY_LOCKED")
				_ability_status.modulate = Color("#ffa94d")
			elif _inspected_tile.offensive_cooldown_turns > 0:
				_ability_status.text = tr(&"STATUS_COOLDOWN").format({"turns": _inspected_tile.offensive_cooldown_turns})
				_ability_status.modulate = Color("#ffa94d")
			elif _player_military >= 0 and _player_military < _definition.offensive_cost_military:
				_ability_status.text = tr(&"STATUS_INSUFFICIENT_MILITARY")
				_ability_status.modulate = Color("#ff847e")
			else:
				_ability_status.text = tr(&"STATUS_READY")
				_ability_status.modulate = Color("#c4de9f")
		else:
			if _inspected_tile.is_active_ability_locked:
				_ability_status.text = tr(&"STATUS_ABILITY_LOCKED")
				_ability_status.modulate = Color("#ffa94d")
			elif _inspected_tile.offensive_cooldown_turns > 0:
				_ability_status.text = tr(&"STATUS_COOLDOWN").format({"turns": _inspected_tile.offensive_cooldown_turns})
				_ability_status.modulate = Color("#ffa94d")
			else:
				_ability_status.text = tr(&"STATUS_READY")
				_ability_status.modulate = Color("#c4de9f")
	else:
		_ability_status.text = tr(&"STATUS_READY")
		_ability_status.modulate = Color("#c4de9f")
	_ability_status.show()


func _update_special_panel() -> void:
	if _definition.is_merchant:
		_special_desc_label.text = tr(&"SPECIAL_MERCHANT_DESC")
	elif _definition.is_periodic:
		_special_desc_label.text = tr(&"SPECIAL_BANK_DESC").format({
			"rate": _definition.periodic_interest_rate_percent,
			"turns": _definition.periodic_cycle_turns
		})
	elif _definition.requires_road_connection:
		_special_desc_label.text = tr(&"SPECIAL_ROAD_REQ_DESC")
	else:
		_special_desc_label.text = ""


func _update_persistent_action() -> void:
	_attack_btn.hide()
	_consult_offers.hide()

	if not _is_inspection or _inspected_tile == null:
		_persistent_action.hide()
		return

	if _definition.has_offensive_ability and _definition.offensive_pillar == ResourceType.Type.MILITARY:
		_persistent_action.show()
		_attack_btn.show()
		_attack_btn.text = tr(&"BTN_ATTACK_WITH_COST").format({"cost": _definition.offensive_cost_military})

		if _is_owned and _can_act:
			if _inspected_tile.is_active_ability_locked:
				_attack_btn.disabled = true
			elif _inspected_tile.offensive_cooldown_turns > 0:
				_attack_btn.disabled = true
			else:
				var affordable: bool = (_player_military < 0 or _player_military >= _definition.offensive_cost_military)
				_attack_btn.disabled = not affordable
		else:
			_attack_btn.disabled = true
			_attack_btn.hide()
			_persistent_action.hide()
	elif _definition.is_merchant:
		_persistent_action.show()
		_consult_offers.show()
		_consult_offers.text = tr(&"MERCHANT_CONSULT_OFFERS")
		if _is_owned and _can_act:
			if _condition_met and _inspected_tile.purchase_allowance > 0:
				_consult_offers.disabled = false
			else:
				_consult_offers.disabled = true
		else:
			_consult_offers.disabled = true
			_consult_offers.hide()
			_persistent_action.hide()
	else:
		_persistent_action.hide()
