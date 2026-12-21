class_name ResourceAmountsBar
extends HBoxContainer

## Reusable minimal component displaying resource icons and amounts (D139, D140).
## Orders resources deterministically (Gold -> Military -> Faith), omits zero entries,
## and highlights insufficient resources in red (#ff847e).

var _amounts: Dictionary = {} # ResourceType.Type -> int
var _player_balances: Dictionary = {} # ResourceType.Type -> int
var _is_production: bool = false
var _insufficient_types: Array[ResourceType.Type] = []


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", 10)


func clear_amounts() -> void:
	_amounts.clear()
	_player_balances.clear()
	_insufficient_types.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	hide()


func set_resources(
	gold: int,
	military: int,
	faith: int,
	player_gold: int = -1,
	player_military: int = -1,
	player_faith: int = -1,
	is_production: bool = false,
	font_size: int = 16
) -> void:
	var amounts: Dictionary = {}
	if gold > 0:
		amounts[ResourceType.Type.GOLD] = gold
	if military > 0:
		amounts[ResourceType.Type.MILITARY] = military
	if faith > 0:
		amounts[ResourceType.Type.FAITH] = faith

	var balances: Dictionary = {
		ResourceType.Type.GOLD: player_gold,
		ResourceType.Type.MILITARY: player_military,
		ResourceType.Type.FAITH: player_faith,
	}

	set_amounts(amounts, balances, is_production, font_size)


func set_amounts(
	amounts: Dictionary,
	player_balances: Dictionary = {},
	is_production: bool = false,
	font_size: int = 16
) -> void:
	clear_amounts()
	_amounts = amounts.duplicate()
	_player_balances = player_balances.duplicate()
	_is_production = is_production

	if amounts.is_empty():
		hide()
		return

	# Deterministic ordering: Gold -> Military -> Faith (D138, D140)
	for res_type: ResourceType.Type in ResourceType.ALL:
		var amount: int = amounts.get(res_type, 0)
		if amount <= 0:
			continue

		var entry := HBoxContainer.new()
		entry.name = "Res_%s" % ResourceType.to_string_name(res_type)
		entry.add_theme_constant_override(&"separation", 4)
		entry.alignment = BoxContainer.ALIGNMENT_CENTER

		# 1. Resource Icon
		var icon := TextureRect.new()
		icon.name = "Icon"
		var icon_size: int = roundi(float(font_size) * 1.125)
		icon.custom_minimum_size = Vector2(icon_size, icon_size)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = load(ResourceType.get_icon_path(res_type)) as Texture2D
		entry.add_child(icon)

		# 2. Amount Label
		var label := Label.new()
		label.name = "Amount"
		label.add_theme_font_size_override(&"font_size", font_size)
		label.text = ("+%d" % amount) if is_production else ("%d" % amount)

		var is_insufficient: bool = false
		if not is_production:
			var player_balance: int = player_balances.get(res_type, -1)
			if player_balance >= 0 and player_balance < amount:
				is_insufficient = true
				_insufficient_types.append(res_type)

		if is_insufficient:
			label.modulate = Color("#ff847e") # Red highlight for missing resources
		else:
			label.modulate = Color("#d9cbaa") # Normal muted color

		entry.add_child(label)
		add_child(entry)

	show()


func has_insufficient_resources() -> bool:
	return not _insufficient_types.is_empty()


func is_resource_insufficient(type: ResourceType.Type) -> bool:
	return _insufficient_types.has(type)


func get_entry_count() -> int:
	return get_child_count()


func get_displayed_resource_types() -> Array[ResourceType.Type]:
	var types: Array[ResourceType.Type] = []
	for res_type: ResourceType.Type in ResourceType.ALL:
		if _amounts.get(res_type, 0) > 0:
			types.append(res_type)
	return types


func get_amount(type: ResourceType.Type) -> int:
	return _amounts.get(type, 0)
