class_name MatchHud
extends PanelContainer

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
		player_two: PlayerState, playing: bool, active_forecast: int = 0) -> void:
	_round_label.text = "Manche %d" % round_number
	_turn_label.text = "Tour du joueur %d" % active_id if playing else "Partie terminée"
	_show_player(_player_one, player_one, gold_target, playing and active_id == player_one.id,
		active_forecast if (playing and active_id == player_one.id) else 0)
	_show_player(_player_two, player_two, gold_target, playing and active_id == player_two.id,
		active_forecast if (playing and active_id == player_two.id) else 0)


func _show_player(card: PanelContainer, player: PlayerState, gold_target: int, active: bool, forecast: int) -> void:
	var content: VBoxContainer = card.get_node("Content")
	var badge: ColorRect = content.get_node("Row/Color")
	var title: Label = content.get_node("Row/Name")
	var balance: Label = content.get_node("Row/Balance")
	var progress: ProgressBar = content.get_node("Progress")
	var forecast_progress: ProgressBar = progress.get_node_or_null("ForecastProgress")
	var accent: Color = player.color.lightened(0.35)
	badge.color = player.color
	title.text = player.display_name

	if forecast > 0 and active:
		balance.text = tr(&"HUD_BALANCE_FORECAST").format({
			"current": player.gold,
			"target": gold_target,
			"forecast": forecast
		})
	else:
		balance.text = tr(&"HUD_BALANCE").format({
			"current": player.gold,
			"target": gold_target
		})

	progress.max_value = gold_target
	progress.set_value_no_signal(mini(player.gold, gold_target))

	if forecast_progress != null:
		forecast_progress.max_value = gold_target
		if forecast > 0 and active:
			forecast_progress.set_value_no_signal(clampi(player.gold + forecast, 0, gold_target))
			forecast_progress.show()
		else:
			forecast_progress.set_value_no_signal(mini(player.gold, gold_target))
			forecast_progress.hide()

	var frame := card.get_theme_stylebox(&"panel") as StyleBoxFlat
	frame.border_color = accent if active else Color("#4b4135")
	frame.bg_color = Color("#302922") if active else Color("#24211e")
	var fill := progress.get_theme_stylebox(&"fill") as StyleBoxFlat
	fill.bg_color = accent
