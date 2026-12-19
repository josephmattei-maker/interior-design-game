# What makes a room count as one type, for example a bedroom needs a bed and somewhere to put
# clothes. A room can satisfy several rules, so it can be several types at once.
class_name RoomRule
extends Resource

## Where it can be: an indoor room, an open one (porch or patio), either, or the land behind the
## house.
enum Place { INSIDE, OPEN, ANY, BACKYARD }

@export var type: StringName
@export var display_name: String
@export var place: Place = Place.INSIDE
## Everything the room needs. Each entry lists item ids separated by commas, and the room needs
## at least one item from every entry, or one that counts the same (see ItemKinds).
@export var needs: Array[String] = []
## Smallest area, in square meters, a room of this type should have.
@export var min_area: float = 4.0


## True if the items in a room, as a set of ids, cover every need.
func satisfied_by(held: Dictionary) -> bool:
	for need in needs:
		if not ItemKinds.any_covers(Array(need.split(",")), held.keys()):
			return false
	return not needs.is_empty()
