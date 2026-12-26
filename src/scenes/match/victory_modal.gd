class_name VictoryModal
extends ColorRect

signal restart_requested
signal quit_requested

var _winner: PlayerState
var _round_number: int = 0
var _victory_paths: Array[ResourceType.Type] = []
var _is_territorial_victory: bool = false
var _thresholds: Dictionary = {}
var _entrance_tween: Tween

@onready var _card: PanelContainer = %VictoryCard
@onready var _accent: ColorRect = %WinnerColor
@onready var _title: Label = %WinnerTitle
@onready var _victory_path_title: Label = %VictoryPathTitle
@onready var _pillars_container: VBoxContainer = %PillarsContainer
@onready var _gold: Label = %WinnerGold
@onready var _round: Label = %FinalRound
@onready var _restart: Button = %Restart
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_card.add_theme_stylebox_override(&"panel", _card.get_theme_stylebox(&"panel").duplicate())
	_restart.pressed.connect(_on_restart_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_quit_pressed() -> void:
	quit_requested.emit()


func show_winner(
	winner: PlayerState,
	round_number: int,
	victory_paths: Array[ResourceType.Type] = [],
	thresholds: Dictionary = {},
	is_territorial: bool = false
) -> void:
	_winner = winner
	_round_number = round_number
	_is_territorial_victory = is_territorial
	_victory_paths = victory_paths.duplicate()
	if not _is_territorial_victory and _victory_paths.is_empty():
		_victory_paths = [ResourceType.Type.GOLD]
	_thresholds = thresholds.duplicate()

	# Deterministic resource ordering: Gold -> Military -> Faith (D138, D140)
	_victory_paths.sort()

	# Player ownership accent preserved independently from resource colors (D137, D142)
	_accent.color = winner.color
	var frame := _card.get_theme_stylebox(&"panel") as StyleBoxFlat
	frame.border_color = winner.color.lightened(0.35)

	# Winner Title (e.g. "Victoire du joueur 1")
	_title.text = tr(&"VICTORY_WINNER").format({"player": winner.id})

	# Path Title & Thematic Accent
	_update_victory_path_presentation()

	# Build achieved pillar cards
	_build_pillar_cards()

	# Compatibility labels
	_gold.text = "%d or" % winner.gold
	_round.text = tr(&"VICTORY_FINAL_ROUND").format({"round": round_number})

	if not visible:
		show()
		_restart.grab_focus()
		_animate_entrance()


func _update_victory_path_presentation() -> void:
	if _is_territorial_victory:
		_victory_path_title.text = tr(&"VICTORY_TITLE_TERRITORIAL")
		_victory_path_title.modulate = Color("#E05252")
		return

	match _victory_paths.size():
		1:
			var pillar: ResourceType.Type = _victory_paths[0]
			match pillar:
				ResourceType.Type.GOLD:
					_victory_path_title.text = tr(&"VICTORY_TITLE_ECONOMIC")
					_victory_path_title.modulate = Color("#E5A024")
				ResourceType.Type.MILITARY:
					_victory_path_title.text = tr(&"VICTORY_TITLE_MILITARY")
					_victory_path_title.modulate = Color("#E05252")
				ResourceType.Type.FAITH:
					_victory_path_title.text = tr(&"VICTORY_TITLE_RELIGIOUS")
					_victory_path_title.modulate = Color("#9B5DE5")
		2:
			_victory_path_title.text = tr(&"VICTORY_TITLE_DOUBLE")
			_victory_path_title.modulate = Color("#f5eedb")
		3:
			_victory_path_title.text = tr(&"VICTORY_TITLE_TRIUMPH")
			_victory_path_title.modulate = Color("#f3c053")
		_:
			_victory_path_title.text = tr(&"VICTORY_TITLE_ECONOMIC")
			_victory_path_title.modulate = Color("#E5A024")


func _build_pillar_cards() -> void:
	for child: Node in _pillars_container.get_children():
		_pillars_container.remove_child(child)
		child.queue_free()

	if _is_territorial_victory:
		var panel := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.11, 0.09, 0.08, 0.92)
		box.border_width_left = 1
		box.border_width_top = 1
		box.border_width_right = 1
		box.border_width_bottom = 1
		box.border_color = Color("#E05252").darkened(0.2)
		box.corner_radius_top_left = 6
		box.corner_radius_top_right = 6
		box.corner_radius_bottom_left = 6
		box.corner_radius_bottom_right = 6
		box.content_margin_left = 14.0
		box.content_margin_top = 8.0
		box.content_margin_right = 14.0
		box.content_margin_bottom = 8.0
		panel.add_theme_stylebox_override(&"panel", box)

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		panel.add_child(row)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = load(ResourceType.get_icon_path(ResourceType.Type.MILITARY)) as Texture2D
		row.add_child(icon)

		var titles_box := VBoxContainer.new()
		titles_box.add_theme_constant_override(&"separation", 2)
		row.add_child(titles_box)

		var pillar_title := Label.new()
		pillar_title.add_theme_font_size_override(&"font_size", 17)
		pillar_title.modulate = Color("#E05252")
		pillar_title.text = tr(&"VICTORY_PILLAR_TERRITORIAL")
		titles_box.add_child(pillar_title)

		var status_label := Label.new()
		status_label.add_theme_font_size_override(&"font_size", 13)
		status_label.modulate = Color("#c4de9f")
		status_label.text = tr(&"VICTORY_OBJECTIVE_ELIMINATION")
		titles_box.add_child(status_label)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)

		var val_label := Label.new()
		val_label.add_theme_font_size_override(&"font_size", 18)
		val_label.modulate = Color("#f5eedb")
		val_label.text = tr(&"VICTORY_CONQUEST_COMPLETE")
		row.add_child(val_label)

		_pillars_container.add_child(panel)
		return

	for pillar: ResourceType.Type in _victory_paths:
		var panel := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.11, 0.09, 0.08, 0.92)
		box.border_width_left = 1
		box.border_width_top = 1
		box.border_width_right = 1
		box.border_width_bottom = 1
		box.border_color = ResourceType.get_color(pillar).darkened(0.2)
		box.corner_radius_top_left = 6
		box.corner_radius_top_right = 6
		box.corner_radius_bottom_left = 6
		box.corner_radius_bottom_right = 6
		box.content_margin_left = 14.0
		box.content_margin_top = 8.0
		box.content_margin_right = 14.0
		box.content_margin_bottom = 8.0
		panel.add_theme_stylebox_override(&"panel", box)

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		panel.add_child(row)

		# 1. Pillar Icon
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = load(ResourceType.get_icon_path(pillar)) as Texture2D
		row.add_child(icon)

		# 2. Titles
		var titles_box := VBoxContainer.new()
		titles_box.add_theme_constant_override(&"separation", 2)
		row.add_child(titles_box)

		var pillar_title := Label.new()
		pillar_title.add_theme_font_size_override(&"font_size", 17)
		pillar_title.modulate = ResourceType.get_color(pillar)
		match pillar:
			ResourceType.Type.GOLD:
				pillar_title.text = tr(&"VICTORY_PILLAR_ECONOMIC")
			ResourceType.Type.MILITARY:
				pillar_title.text = tr(&"VICTORY_PILLAR_MILITARY")
			ResourceType.Type.FAITH:
				pillar_title.text = tr(&"VICTORY_PILLAR_RELIGIOUS")
		titles_box.add_child(pillar_title)

		var status_label := Label.new()
		status_label.add_theme_font_size_override(&"font_size", 13)
		status_label.modulate = Color("#c4de9f")
		status_label.text = tr(&"VICTORY_OBJECTIVE_REACHED")
		titles_box.add_child(status_label)

		# 3. Spacer
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)

		# 4. Balance & Threshold
		var val_label := Label.new()
		val_label.add_theme_font_size_override(&"font_size", 18)
		val_label.modulate = Color("#f5eedb")
		var bal: int = _winner.get_resource(pillar) if _winner != null else 0
		var thresh: int = _thresholds.get(pillar, 100)
		val_label.text = "%d / %d" % [bal, thresh]
		row.add_child(val_label)

		_pillars_container.add_child(panel)


func _animate_entrance() -> void:
	if _entrance_tween != null:
		_entrance_tween.kill()
	_card.scale = Vector2(0.92, 0.92)
	_card.pivot_offset = Vector2(280.0, 180.0)
	modulate.a = 0.0
	_entrance_tween = create_tween().set_parallel()
	_entrance_tween.tween_property(self, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_entrance_tween.tween_property(_card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		if _entrance_tween != null:
			_entrance_tween.kill()
			_entrance_tween = null


func get_victory_path_title() -> String:
	return _victory_path_title.text


func get_achieved_pillars() -> Array[ResourceType.Type]:
	return _victory_paths.duplicate()


func get_pillar_balance(type: ResourceType.Type) -> int:
	return _winner.get_resource(type) if _winner != null else 0


func get_pillar_threshold(type: ResourceType.Type) -> int:
	return _thresholds.get(type, 100)
