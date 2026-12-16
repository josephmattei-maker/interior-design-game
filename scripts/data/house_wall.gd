# One wall on one tile edge. An edge with no HouseWall has no wall.
class_name HouseWall
extends RefCounted

## ItemDef ids of the wall styles. Empty means the plain default.
var style_inside: StringName
var style_outside: StringName
## Holes cut for doors and windows. Filled in by ticket 312.
var openings: Array[Dictionary] = []


func _init(new_style_inside: StringName = &"", new_style_outside: StringName = &"") -> void:
	style_inside = new_style_inside
	style_outside = new_style_outside
