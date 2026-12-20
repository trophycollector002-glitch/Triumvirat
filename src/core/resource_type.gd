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
