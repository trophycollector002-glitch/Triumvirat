class_name ResourceType
extends RefCounted

enum Type {
	GOLD = 0,
	MILITARY = 1,
	FAITH = 2,
}

const GOLD: Type = Type.GOLD
const MILITARY: Type = Type.MILITARY
const FAITH: Type = Type.FAITH

const ALL: Array[Type] = [Type.GOLD, Type.MILITARY, Type.FAITH]


static func to_string_name(resource_type: Type) -> StringName:
	match resource_type:
		Type.GOLD:
			return &"gold"
		Type.MILITARY:
			return &"military"
		Type.FAITH:
			return &"faith"
		_:
			return &"unknown"


static func from_string_name(name: StringName) -> Type:
	match name:
		&"gold":
			return Type.GOLD
		&"military":
			return Type.MILITARY
		&"faith":
			return Type.FAITH
		_:
			return Type.GOLD


static func get_display_name_key(resource_type: Type) -> StringName:
	match resource_type:
		Type.GOLD:
			return &"RES_GOLD"
		Type.MILITARY:
			return &"RES_MILITARY"
		Type.FAITH:
			return &"RES_FAITH"
		_:
			return &"RES_UNKNOWN"


static func get_display_name(resource_type: Type) -> String:
	return TranslationServer.translate(get_display_name_key(resource_type))


static func get_icon_path(resource_type: Type) -> String:
	match resource_type:
		Type.GOLD:
			return "res://assets/icons/resources/gold.png"
		Type.MILITARY:
			return "res://assets/icons/resources/military.png"
		Type.FAITH:
			return "res://assets/icons/resources/faith.png"
		_:
			return "res://assets/icons/resources/gold.png"


static func get_color(resource_type: Type) -> Color:
	match resource_type:
		Type.GOLD:
			return Color("#E5A024")
		Type.MILITARY:
			return Color("#E05252")
		Type.FAITH:
			return Color("#9B5DE5")
		_:
			return Color.WHITE


static func get_pop_gain_color(resource_type: Type) -> Color:
	match resource_type:
		Type.GOLD:
			return Color("#b7ed83") # Preserves backward compatibility for Gold
		Type.MILITARY:
			return Color("#fca5a5") # Light red
		Type.FAITH:
			return Color("#d8b4fe") # Light purple
		_:
			return Color("#b7ed83")


static func get_pop_spend_color(resource_type: Type) -> Color:
	match resource_type:
		Type.GOLD:
			return Color("#ffb59c") # Preserves backward compatibility for Gold
		Type.MILITARY:
			return Color("#e05252") # Red
		Type.FAITH:
			return Color("#9b5de5") # Violet
		_:
			return Color("#ffb59c")
