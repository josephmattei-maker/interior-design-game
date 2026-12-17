# What makes a room count as one type, for example a bedroom needs a bed and somewhere to put
# clothes. A room can satisfy several rules, so it can be several types at once.
class_name RoomRule
extends Resource

@export var type: StringName
@export var display_name: String
## Everything the room needs. Each entry lists item ids separated by commas, and the room needs
## at least one item from every entry.
@export var needs: Array[String] = []
## Smallest area, in square meters, a room of this type should have.
@export var min_area: float = 4.0


## True if the items in a room, as a set of ids, cover every need.
func satisfied_by(held: Dictionary) -> bool:
	for need in needs:
		var found := false
		for id in need.split(","):
			if held.has(StringName(id.strip_edges())):
				found = true
				break
		if not found:
			return false
	return not needs.is_empty()
