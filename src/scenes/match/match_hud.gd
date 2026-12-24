class_name MatchHud
extends PanelContainer

signal province_view_requested(enabled: bool)

var _gold_target: int = 100
var _forecast_player_id: int = 0
var _forecast_gold: int = 0
var _forecast_mil: int = 0
var _forecast_faith: int = 0

var _thresholds: Dictionary = {
	ResourceType.Type.GOLD: 100,
	ResourceType.Type.MILITARY: 100,
	ResourceType.Type.FAITH: 100,
}

var _p1_trackers: Dictionary = {}
var _p2_trackers: Dictionary = {}

@onready var _round_label: Label = %RoundLabel
@onready var _turn_label: Label = %TurnLabel
@onready var _player_one: PanelContainer = %PlayerOne
@onready var _player_two: PanelContainer = %PlayerTwo


func _ready() -> void:
	%CampaignView.pressed.connect(func() -> void: province_view_requested.emit(false))
	%ProvinceView.pressed.connect(func() -> void: province_view_requested.emit(true))
	_init_player_trackers(_player_one, 1, _p1_trackers)
	_init_player_trackers(_player_two, 2, _p2_trackers)

	for card: PanelContainer in [_player_one, _player_two]:
		card.add_theme_stylebox_override(&"panel", card.get_theme_stylebox(&"panel").duplicate())
		var progress: ProgressBar = card.get_node_or_null("Content/Progress")
		if progress != null:
			progress.add_theme_stylebox_override(&"fill", progress.get_theme_stylebox(&"fill").duplicate())
			var forecast_progress: ProgressBar = progress.get_node_or_null("ForecastProgress")
			if forecast_progress != null:
				forecast_progress.add_theme_stylebox_override(&"fill", forecast_progress.get_theme_stylebox(&"fill").duplicate())


func update_view_selector(available: bool, strategic: bool, can_switch: bool) -> void:
	%ViewSelector.visible = available
	%CampaignView.disabled = not can_switch
	%ProvinceView.disabled = not can_switch
	%CampaignView.set_pressed_no_signal(not strategic)
	%ProvinceView.set_pressed_no_signal(strategic)


func _init_player_trackers(card: PanelContainer, _player_id: int, trackers_dict: Dictionary) -> void:
	var content: VBoxContainer = card.get_node("Content")
	var trackers_row: HBoxContainer = content.get_node_or_null("Trackers")
	if trackers_row == null:
		trackers_row = HBoxContainer.new()
		trackers_row.name = "Trackers"
		trackers_row.add_theme_constant_override(&"separation", 14)
		trackers_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(trackers_row)

	for type: ResourceType.Type in ResourceType.ALL:
		var tracker_name: String = ""
		match type:
			ResourceType.Type.GOLD:
				tracker_name = "GoldTracker"
			ResourceType.Type.MILITARY:
				tracker_name = "MilitaryTracker"
			ResourceType.Type.FAITH:
				tracker_name = "FaithTracker"

		var tracker: ResourceTracker = trackers_row.get_node_or_null(tracker_name)
		if tracker == null:
			tracker = ResourceTracker.new()
			tracker.name = tracker_name
			tracker.setup(type)
			trackers_row.add_child(tracker)
		trackers_dict[type] = tracker

	# Hide legacy single-gold progress bar and balance label from visual layout while preserving nodes for tests
	var legacy_bal: Label = content.get_node_or_null("Row/Balance")
	if legacy_bal != null:
		legacy_bal.visible = false
	var legacy_prog: ProgressBar = content.get_node_or_null("Progress")
	if legacy_prog != null:
		legacy_prog.visible = false


func show_match(round_number: int, active_id: int, gold_target: int, player_one: PlayerState,
		player_two: PlayerState, playing: bool, active_forecast: int = 0,
		animated_player_id: int = 0, displayed_gold: int = 0,
		mil_target: int = 100, faith_target: int = 100,
		active_forecast_mil: int = 0, active_forecast_faith: int = 0,
		displayed_mil: int = -1, displayed_faith: int = -1) -> void:
	_gold_target = gold_target
	_thresholds[ResourceType.Type.GOLD] = gold_target
	_thresholds[ResourceType.Type.MILITARY] = mil_target
	_thresholds[ResourceType.Type.FAITH] = faith_target

	_forecast_player_id = active_id if playing else 0
	_forecast_gold = active_forecast
	_forecast_mil = active_forecast_mil
	_forecast_faith = active_forecast_faith

	_round_label.text = "Manche %d" % round_number
	_turn_label.text = "Tour du joueur %d" % active_id if playing else "Partie terminée"

	_show_player(_player_one, player_one, playing and active_id == player_one.id)
	_show_player(_player_two, player_two, playing and active_id == player_two.id)

	var p1_gold: int = displayed_gold if animated_player_id == 1 else player_one.gold
	var p2_gold: int = displayed_gold if animated_player_id == 2 else player_two.gold
	var p1_mil: int = displayed_mil if (animated_player_id == 1 and displayed_mil >= 0) else player_one.military
	var p2_mil: int = displayed_mil if (animated_player_id == 2 and displayed_mil >= 0) else player_two.military
	var p1_faith: int = displayed_faith if (animated_player_id == 1 and displayed_faith >= 0) else player_one.faith
	var p2_faith: int = displayed_faith if (animated_player_id == 2 and displayed_faith >= 0) else player_two.faith

	set_displayed_resources(1, p1_gold, p1_mil, p1_faith)
	set_displayed_resources(2, p2_gold, p2_mil, p2_faith)


func set_displayed_resources(player_id: int, gold: int, military: int, faith: int) -> void:
	set_displayed_gold(player_id, gold)
	set_displayed_resource(player_id, ResourceType.Type.MILITARY, military)
	set_displayed_resource(player_id, ResourceType.Type.FAITH, faith)


func set_displayed_resource(player_id: int, res_type: ResourceType.Type, amount: int) -> void:
	var trackers: Dictionary = _p1_trackers if player_id == 1 else _p2_trackers
	var tracker: ResourceTracker = trackers.get(res_type)
	var forecast: int = 0
	if player_id == _forecast_player_id:
		match res_type:
			ResourceType.Type.GOLD:
				forecast = _forecast_gold
			ResourceType.Type.MILITARY:
				forecast = _forecast_mil
			ResourceType.Type.FAITH:
				forecast = _forecast_faith
	var threshold: int = _thresholds.get(res_type, 100)
	if tracker != null:
		tracker.set_values(amount, threshold, forecast)

	if res_type == ResourceType.Type.GOLD:
		_update_legacy_gold_elements(player_id, amount, forecast)


func set_displayed_gold(player_id: int, gold: int) -> void:
	var forecast: int = _forecast_gold if player_id == _forecast_player_id else 0
	var trackers: Dictionary = _p1_trackers if player_id == 1 else _p2_trackers
	var tracker: ResourceTracker = trackers.get(ResourceType.Type.GOLD)
	if tracker != null:
		tracker.set_values(gold, _thresholds.get(ResourceType.Type.GOLD, 100), forecast)
	_update_legacy_gold_elements(player_id, gold, forecast)


func _update_legacy_gold_elements(player_id: int, gold: int, forecast: int) -> void:
	var card: PanelContainer = _player_one if player_id == 1 else _player_two
	var content: VBoxContainer = card.get_node_or_null("Content")
	if content == null:
		return
	var balance: Label = content.get_node_or_null("Row/Balance")
	var progress: ProgressBar = content.get_node_or_null("Progress")
	var forecast_progress: ProgressBar = progress.get_node_or_null("ForecastProgress") if progress != null else null

	if balance != null:
		if forecast > 0:
			balance.text = tr(&"HUD_BALANCE_FORECAST").format({
				"current": gold,
				"target": _gold_target,
				"forecast": forecast
			})
		else:
			balance.text = tr(&"HUD_BALANCE").format({
				"current": gold,
				"target": _gold_target
			})

	if progress != null:
		progress.max_value = _gold_target
		progress.set_value_no_signal(mini(gold, _gold_target))

	if forecast_progress != null:
		forecast_progress.max_value = _gold_target
		forecast_progress.set_value_no_signal(mini(gold + forecast, _gold_target))
		forecast_progress.visible = forecast > 0


func get_tracker(player_id: int, res_type: ResourceType.Type) -> ResourceTracker:
	var trackers: Dictionary = _p1_trackers if player_id == 1 else _p2_trackers
	return trackers.get(res_type)


func get_threshold(res_type: ResourceType.Type) -> int:
	return _thresholds.get(res_type, 100)


func _show_player(card: PanelContainer, player: PlayerState, active: bool) -> void:
	var badge: ColorRect = card.get_node("Content/Row/Color")
	var title: Label = card.get_node("Content/Row/Name")
	var progress: ProgressBar = card.get_node_or_null("Content/Progress")
	var accent: Color = player.color.lightened(0.35)
	badge.color = player.color
	title.text = player.display_name
	var frame := card.get_theme_stylebox(&"panel") as StyleBoxFlat
	frame.border_color = accent if active else Color("#4b4135")
	frame.bg_color = Color("#302922") if active else Color("#24211e")
	if progress != null:
		var fill := progress.get_theme_stylebox(&"fill") as StyleBoxFlat
		fill.bg_color = accent
