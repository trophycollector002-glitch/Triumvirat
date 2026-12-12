class_name PlayerState
extends RefCounted

var id: int
var display_name: String
var color: Color
var gold: int
var placement_allowance: int = 0


func _init(player_id: int, player_color: Color, starting_gold: int) -> void:
	id = player_id
	display_name = "Joueur %d" % player_id
	color = player_color
	gold = starting_gold
