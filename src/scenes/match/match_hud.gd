class_name MatchHud
extends PanelContainer

var _gold_target: int
var _forecast_player_id: int
var _forecast_gold: int

@onready var _round_label: Label = %RoundLabel
@onready var _turn_label: Label = %TurnLabel
@onready var _player_one: PanelContainer = %PlayerOne
@onready var _player_two: PanelContainer = %PlayerTwo


func _ready() -> void:
	for card: PanelContainer in [_player_one, _player_two]:
		card.add_theme_stylebox_override(&"panel", card.get_theme_stylebox(&"panel").duplicate())
		var progress: ProgressBar = card.get_node("Content/Progress")
		progress.add_theme_stylebox_override(&"fill", progress.get_theme_stylebox(&"fill").duplicate())
		var forecast_progress: ProgressBar = progress.get_node_or_null("ForecastProgress")
		if forecast_progress != null:
			forecast_progress.add_theme_stylebox_override(&"fill", forecast_progress.get_theme_stylebox(&"fill").duplicate())


func show_match(round_number: int, active_id: int, gold_target: int, player_one: PlayerState,
		player_two: PlayerState, playing: bool, active_forecast: int = 0,
		animated_player_id: int = 0, displayed_gold: int = 0) -> void:
	_gold_target = gold_target
	_forecast_player_id = active_id if playing else 0
	_forecast_gold = active_forecast
	_round_label.text = "Manche %d" % round_number
	_turn_label.text = "Tour du joueur %d" % active_id if playing else "Partie terminée"
	_show_player(_player_one, player_one, playing and active_id == player_one.id)
	_show_player(_player_two, player_two, playing and active_id == player_two.id)
	set_displayed_gold(1, displayed_gold if animated_player_id == 1 else player_one.gold)
	set_displayed_gold(2, displayed_gold if animated_player_id == 2 else player_two.gold)


func set_displayed_gold(player_id: int, gold: int) -> void:
	var card: PanelContainer = _player_one if player_id == 1 else _player_two
	var content: VBoxContainer = card.get_node("Content")
	var balance: Label = content.get_node("Row/Balance")
	var progress: ProgressBar = content.get_node("Progress")
	var forecast_progress: ProgressBar = progress.get_node_or_null("ForecastProgress")
	var forecast: int = _forecast_gold if player_id == _forecast_player_id else 0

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

	progress.max_value = _gold_target
	progress.set_value_no_signal(mini(gold, _gold_target))

	if forecast_progress != null:
		forecast_progress.max_value = _gold_target
		forecast_progress.set_value_no_signal(mini(gold + forecast, _gold_target))
		forecast_progress.visible = forecast > 0


func _show_player(card: PanelContainer, player: PlayerState, active: bool) -> void:
	var badge: ColorRect = card.get_node("Content/Row/Color")
	var title: Label = card.get_node("Content/Row/Name")
	var progress: ProgressBar = card.get_node("Content/Progress")
	var accent: Color = player.color.lightened(0.35)
	badge.color = player.color
	title.text = player.display_name
	var frame := card.get_theme_stylebox(&"panel") as StyleBoxFlat
	frame.border_color = accent if active else Color("#4b4135")
	frame.bg_color = Color("#302922") if active else Color("#24211e")
	var fill := progress.get_theme_stylebox(&"fill") as StyleBoxFlat
	fill.bg_color = accent
