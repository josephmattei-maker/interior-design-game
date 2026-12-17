# One floor tile of the house: which room it belongs to and what covers it.
class_name HouseTile
extends RefCounted

var room_id: int
## The ItemDef id of the floor style. Empty means the plain default floor.
var floor_style: StringName


## Part of a driveway, patio or porch rather than indoors.
var open := false


func _init(new_room_id: int, new_floor_style: StringName = &"", new_open := false) -> void:
	room_id = new_room_id
	floor_style = new_floor_style
	open = new_open
