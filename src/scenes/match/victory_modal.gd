class_name VictoryModal
extends ColorRect

signal restart_requested
signal quit_requested

@onready var _card: PanelContainer = %VictoryCard
@onready var _accent: ColorRect = %WinnerColor
@onready var _title: Label = %WinnerTitle
@onready var _gold: Label = %WinnerGold
@onready var _round: Label = %FinalRound
@onready var _restart: Button = %Restart
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_card.add_theme_stylebox_override(&"panel", _card.get_theme_stylebox(&"panel").duplicate())
	_restart.pressed.connect(func() -> void: restart_requested.emit())
	_quit_button.pressed.connect(func() -> void: quit_requested.emit())


func show_winner(winner: PlayerState, round_number: int) -> void:
	_accent.color = winner.color
	var frame := _card.get_theme_stylebox(&"panel") as StyleBoxFlat
	frame.border_color = winner.color.lightened(0.35)
	_title.text = "Victoire du joueur %d" % winner.id
	_gold.text = "%d or" % winner.gold
	_round.text = "Manche %d" % round_number
	if not visible:
		show()
		_restart.grab_focus()
