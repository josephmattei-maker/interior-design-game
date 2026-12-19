# One thing placed in the house. Treat it as read only: to change it, put a changed copy in.
class_name PlacedObject
extends RefCounted

var id: int
var item_id: StringName
## Where it stands, in meters on the ground (x, z).
var position := Vector2.ZERO
## Turn around the up axis, in degrees.
var rotation: float = 0.0
## Height of its origin above the floor.
var height: float = 0.0
## The wall edge it is fixed to, for mounted items, doors and windows.
var edge := Vector3i.ZERO
## Which face of that edge: -1 towards lower x or z, 1 towards higher, 0 if not on a wall.
var side := 0
## Flipped left to right (Alt+Q).
var mirrored := false
## Standing on the roof; its height is then above the roof under it, not above the floor.
var on_roof := false
## The object it stands on, or 0.
var parent_id := 0
## A dye for the main material of the model. Alpha 0 means it keeps its own colour.
var tint := Color(0.0, 0.0, 0.0, 0.0)


func copy() -> PlacedObject:
	var other := PlacedObject.new()
	for property in [&"id", &"item_id", &"position", &"rotation", &"height", &"edge", &"side",
			&"parent_id", &"tint",
			&"mirrored", &"on_roof"]:
		other.set(property, get(property))
	return other
