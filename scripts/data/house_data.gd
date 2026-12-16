# The house itself, as pure data with no nodes. Change it only through these functions,
# so the signals tell everyone else what changed.
class_name HouseData
extends Resource

signal room_added(floor_index: int, room_id: int, tiles: Array[Vector2i])
signal room_removed(floor_index: int, room_id: int, tiles: Array[Vector2i])
## Walls were added, restyled or removed on these edges.
signal walls_changed(floor_index: int, edges: Array[Vector3i])
# The two object signals are sent once objects can be placed (E3).
@warning_ignore("unused_signal")
signal object_placed(floor_index: int, object_id: int)
@warning_ignore("unused_signal")
signal object_removed(floor_index: int, object_id: int)

const MAX_FLOORS := 2
const NO_ROOM := 0

var _floors: Array[FloorData] = []
var _next_room_id := NO_ROOM + 1


func _init() -> void:
	for i in MAX_FLOORS:
		_floors.append(FloorData.new())


## Read only: use the functions below to change what is in it.
func get_floor(floor_index: int) -> FloorData:
	return _floors[floor_index]


## True if none of these tiles belongs to a room yet. Lot limits are not checked here.
func can_add_room(floor_index: int, tiles: Array[Vector2i]) -> bool:
	var taken := _floors[floor_index].tiles
	return not tiles.is_empty() and not tiles.any(func(tile: Vector2i) -> bool: return taken.has(tile))


## Adds a room's floor and returns its id, or NO_ROOM if a tile is taken. Walls are separate.
func add_room(floor_index: int, tiles: Array[Vector2i], floor_style: StringName = &"") -> int:
	if not can_add_room(floor_index, tiles):
		return NO_ROOM
	var room_id := _next_room_id
	_next_room_id += 1
	for tile in tiles:
		_floors[floor_index].tiles[tile] = HouseTile.new(room_id, floor_style)
	room_added.emit(floor_index, room_id, tiles.duplicate())
	return room_id


## Removes a room's floor. Walls are separate.
func remove_room(floor_index: int, room_id: int) -> void:
	var floor_tiles := _floors[floor_index].tiles
	var removed: Array[Vector2i] = []
	for tile in floor_tiles:
		if floor_tiles[tile].room_id == room_id:
			removed.append(tile)
	if removed.is_empty():
		return
	for tile in removed:
		floor_tiles.erase(tile)
	room_removed.emit(floor_index, room_id, removed)


## Adds walls, replacing any already on those edges.
func set_walls(floor_index: int, walls: Dictionary[Vector3i, HouseWall]) -> void:
	if walls.is_empty():
		return
	_floors[floor_index].walls.merge(walls, true)
	walls_changed.emit(floor_index, walls.keys() as Array[Vector3i])


func remove_walls(floor_index: int, edges: Array[Vector3i]) -> void:
	var removed: Array[Vector3i] = []
	for edge in edges:
		if _floors[floor_index].walls.erase(edge):
			removed.append(edge)
	if not removed.is_empty():
		walls_changed.emit(floor_index, removed)
