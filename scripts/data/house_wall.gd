# One wall on one tile edge. An edge with no HouseWall has no wall.
class_name HouseWall
extends RefCounted

## The wall piece (WallItemDef id). Empty means the plain full wall that comes with a room.
var kind: StringName
## StyleItemDef ids for the face towards lower x or z, and the one towards higher. Empty is plain.
var style_low: StringName
var style_high: StringName


func _init(new_kind: StringName = &"", new_style_low: StringName = &"",
		new_style_high: StringName = &"") -> void:
	kind = new_kind
	style_low = new_style_low
	style_high = new_style_high
