class_name PlacementDiagnostics
extends RefCounted

var is_valid: bool = false
var is_in_bounds: bool = false
var is_empty: bool = false
var has_allowance: bool = false
var has_sufficient_gold: bool = true
var has_friendly_neighbor: bool = false
var is_match_active: bool = true
var is_action_phase: bool = true
var is_turn_valid: bool = true
var is_player_active: bool = true
var is_reserve_revision_valid: bool = true
var is_definition_valid: bool = true
var is_orientation_valid: bool = true
var not_reentrant: bool = true
var mismatched_directions: Array[int] = []


func copy() -> PlacementDiagnostics:
	var dup := PlacementDiagnostics.new()
	dup.is_valid = is_valid
	dup.is_in_bounds = is_in_bounds
	dup.is_empty = is_empty
	dup.has_allowance = has_allowance
	dup.has_sufficient_gold = has_sufficient_gold
	dup.has_friendly_neighbor = has_friendly_neighbor
	dup.is_match_active = is_match_active
	dup.is_action_phase = is_action_phase
	dup.is_turn_valid = is_turn_valid
	dup.is_player_active = is_player_active
	dup.is_reserve_revision_valid = is_reserve_revision_valid
	dup.is_definition_valid = is_definition_valid
	dup.is_orientation_valid = is_orientation_valid
	dup.not_reentrant = not_reentrant
	dup.mismatched_directions = mismatched_directions.duplicate()
	return dup
