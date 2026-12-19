# The house itself, as pure data with no nodes. Change it only through these functions,
# so the signals tell everyone else what changed.
class_name HouseData
extends Resource

signal room_added(floor_index: int, room_id: int, tiles: Array[Vector2i])
signal room_removed(floor_index: int, room_id: int, tiles: Array[Vector2i])
## Walls were added, replaced or removed on these edges.
signal walls_changed(floor_index: int, edges: Array[Vector3i])
## Objects were added or replaced, or removed.
signal objects_changed(floor_index: int, ids: Array[int])

## The roof shape, covering, chimney or a painted square changed.
signal roof_changed
## The wall height of a story changed.
signal heights_changed

const MAX_FLOORS := 2
const NO_ROOM := 0

## Goes up with every change, so previews know when to work themselves out again.
var revision := 0

var _floors: Array[FloorData] = []
var _next_room_id := NO_ROOM + 1
var _next_object_id := 1


func _init() -> void:
	for i in MAX_FLOORS:
		_floors.append(FloorData.new())


## Read only: use the functions below to change what is in it.
func get_floor(floor_index: int) -> FloorData:
	return _floors[floor_index]


## The roof: shape, covering and chimney style as ids, then its height in percent of normal.
var roof := PackedStringArray(["hip", "terracotta", "brick", "100"])
## Coverings painted over single squares of roof, by (cell x, cell y, story).
var roof_paint: Dictionary[Vector3i, String] = {}


## Sets the squares of roof with a covering of their own.
func set_roof_paint(paint: Dictionary[Vector3i, String]) -> void:
	if paint != roof_paint:
		roof_paint = paint
		roof_changed.emit()


func set_roof(options: PackedStringArray) -> void:
	if options != roof:
		roof = options
		roof_changed.emit()


## How tall the walls of each story are, in meters. 0 means the standard height of HouseLook.
var wall_heights := PackedFloat32Array([0.0, 0.0])


func set_wall_heights(heights: PackedFloat32Array) -> void:
	if heights != wall_heights:
		wall_heights = heights
		heights_changed.emit()




## True if a cell is inside the house: it has a floor and is not an outdoor area.
func indoor(floor_index: int, cell: Vector2i) -> bool:
	var tile: HouseTile = _floors[floor_index].tiles.get(cell)
	return tile != null and not tile.open


## Groups of floor tiles you can walk between without crossing a wall.
func get_spaces(floor_index: int) -> Array[Array]:
	var floor_data := _floors[floor_index]
	var spaces: Array[Array] = []
	var visited: Dictionary[Vector2i, bool] = {}
	for start in floor_data.tiles:
		if visited.has(start):
			continue
		visited[start] = true
		var space: Array[Vector2i] = [start]
		var next := 0
		while next < space.size():
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var edge := WallEdge.of_tile(space[next], side)
				if floor_data.walls.has(edge):
					continue
				for tile in WallEdge.tiles_beside(edge):
					if floor_data.tiles.has(tile) and not visited.has(tile):
						visited[tile] = true
						space.append(tile)
			next += 1
		spaces.append(space)
	return spaces


## A room id that has never been used.
func new_room_id() -> int:
	_next_room_id += 1
	return _next_room_id - 1


## Writes tiles. A null value empties that tile.
func change_tiles(floor_index: int, changes: Dictionary[Vector2i, HouseTile]) -> void:
	var floor_tiles := _floors[floor_index].tiles
	var removed: Dictionary[int, Array] = {}
	var added: Dictionary[int, Array] = {}
	for tile in changes:
		var old: HouseTile = floor_tiles.get(tile)
		var new: HouseTile = changes[tile]
		if old == new:
			continue
		if old != null:
			_group(removed, old.room_id, tile)
			floor_tiles.erase(tile)
		if new != null:
			_group(added, new.room_id, tile)
			floor_tiles[tile] = new
	if not (removed.is_empty() and added.is_empty()):
		revision += 1
	for room_id in removed:
		room_removed.emit(floor_index, room_id, removed[room_id])
	for room_id in added:
		room_added.emit(floor_index, room_id, added[room_id])


## Writes walls. A null value removes the wall on that edge.
func change_walls(floor_index: int, changes: Dictionary[Vector3i, HouseWall]) -> void:
	var walls := _floors[floor_index].walls
	var changed: Array[Vector3i] = []
	for edge in changes:
		var new: HouseWall = changes[edge]
		if walls.get(edge) == new:
			continue
		if new == null:
			walls.erase(edge)
		else:
			walls[edge] = new
		changed.append(edge)
	if not changed.is_empty():
		revision += 1
		walls_changed.emit(floor_index, changed)


func _group(groups: Dictionary[int, Array], room_id: int, tile: Vector2i) -> void:
	if not groups.has(room_id):
		var empty: Array[Vector2i] = []
		groups[room_id] = empty
	groups[room_id].append(tile)


## An object id that has never been used.
func new_object_id() -> int:
	_next_object_id += 1
	return _next_object_id - 1


## Writes objects. A null value removes that object.
func change_objects(floor_index: int, changes: Dictionary[int, PlacedObject]) -> void:
	var objects := _floors[floor_index].objects
	var changed: Array[int] = []
	for id in changes:
		var new: PlacedObject = changes[id]
		if objects.get(id) == new:
			continue
		if new == null:
			objects.erase(id)
		else:
			objects[id] = new
		changed.append(id)
	if not changed.is_empty():
		revision += 1
		objects_changed.emit(floor_index, changed)
