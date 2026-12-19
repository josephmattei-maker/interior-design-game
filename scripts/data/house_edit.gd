# One reversible change to the house: what some tiles, wall edges and objects were, and what
# they become.
# Every tool makes one of these, so undo and redo work the same for all of them.
class_name HouseEdit
extends RefCounted

var floor_index: int
var _tiles_before: Dictionary[Vector2i, HouseTile] = {}
var _tiles_after: Dictionary[Vector2i, HouseTile] = {}
var _walls_before: Dictionary[Vector3i, HouseWall] = {}
var _walls_after: Dictionary[Vector3i, HouseWall] = {}
var _objects_before: Dictionary[int, PlacedObject] = {}
var _objects_after: Dictionary[int, PlacedObject] = {}


func _init(new_floor_index: int = 0) -> void:
	floor_index = new_floor_index


## Plans a tile change. null empties the tile.
func set_tile(data: HouseData, tile: Vector2i, value: HouseTile) -> void:
	if not _tiles_before.has(tile):
		_tiles_before[tile] = data.get_floor(floor_index).tiles.get(tile)
	_tiles_after[tile] = value


## Plans a wall change. null removes the wall.
func set_wall(data: HouseData, edge: Vector3i, value: HouseWall) -> void:
	if not _walls_before.has(edge):
		_walls_before[edge] = data.get_floor(floor_index).walls.get(edge)
	_walls_after[edge] = value


## The tile this edit leaves, or null.
func tile_after(data: HouseData, tile: Vector2i) -> HouseTile:
	return _tiles_after[tile] if _tiles_after.has(tile) else data.get_floor(floor_index).tiles.get(tile)


## The wall this edit leaves on an edge, or null.
func wall_after(data: HouseData, edge: Vector3i) -> HouseWall:
	return _walls_after[edge] if _walls_after.has(edge) else data.get_floor(floor_index).walls.get(edge)


## The part of the same change that happens on the story above, if any.
var upper: HouseEdit


## The roof options this edit sets, or empty to leave the roof alone.
var roof := PackedStringArray()
var _roof_before := PackedStringArray()


## Plans a new roof: shape, covering and chimney.
func set_roof(data: HouseData, options: PackedStringArray) -> void:
	_roof_before = data.roof
	roof = options


# The painted roof squares this edit sets, if it sets any.
var _paint_after: Dictionary[Vector3i, String] = {}
var _paint_before: Dictionary[Vector3i, String] = {}
var _paints := false


## Plans the squares of roof that have a covering of their own.
func set_roof_paint(data: HouseData, paint: Dictionary[Vector3i, String]) -> void:
	_paint_before = data.roof_paint
	_paint_after = paint
	_paints = true


## The wall heights this edit sets, or empty to leave them alone.
var wall_heights := PackedFloat32Array()
var _heights_before := PackedFloat32Array()


## Plans new wall heights for the stories.
func set_wall_heights(data: HouseData, heights: PackedFloat32Array) -> void:
	_heights_before = data.wall_heights
	wall_heights = heights


## True if this edit sets an object down somewhere.
func places_objects() -> bool:
	return _objects_after.values().any(func(object: PlacedObject) -> bool: return object != null)


## True if this edit puts something on land the player does not own yet. Removing is always fine.
func leaves(plots: Plots) -> bool:
	for tile: Vector2i in _tiles_after:
		if _tiles_after[tile] != null and not plots.has_cell(tile):
			return true
	for edge: Vector3i in _walls_after:
		if _walls_after[edge] != null and not WallEdge.tiles_beside(edge).any(plots.has_cell):
			return true
	for object: PlacedObject in _objects_after.values():
		if object == null:
			continue
		# A thing on a wall goes where its wall may go: a wall on the edge of your land stands
		# half over the plot next door.
		if object.side != 0:
			if not WallEdge.tiles_beside(object.edge).any(plots.has_cell):
				return true
		elif not plots.has_point(object.position):
			return true
	return upper != null and upper.leaves(plots)


func is_empty() -> bool:
	if not roof.is_empty() and roof != _roof_before:
		return false
	if _paints and _paint_after != _paint_before:
		return false
	if not wall_heights.is_empty() and wall_heights != _heights_before:
		return false
	if upper != null and not upper.is_empty():
		return false
	return _tiles_after == _tiles_before and _walls_after == _walls_before \
			and _objects_after == _objects_before


func apply(data: HouseData) -> void:
	if not roof.is_empty():
		data.set_roof(roof)
	if _paints:
		data.set_roof_paint(_paint_after)
	if not wall_heights.is_empty():
		data.set_wall_heights(wall_heights)
	data.change_tiles(floor_index, _tiles_after)
	data.change_walls(floor_index, _walls_after)
	data.change_objects(floor_index, _objects_after)
	if upper != null:
		upper.apply(data)


func revert(data: HouseData) -> void:
	if not roof.is_empty():
		data.set_roof(_roof_before)
	if _paints:
		data.set_roof_paint(_paint_before)
	if not wall_heights.is_empty():
		data.set_wall_heights(_heights_before)
	data.change_tiles(floor_index, _tiles_before)
	data.change_walls(floor_index, _walls_before)
	data.change_objects(floor_index, _objects_before)
	if upper != null:
		upper.revert(data)


## Plans an object change. null removes the object.
func set_object(data: HouseData, id: int, value: PlacedObject) -> void:
	if not _objects_before.has(id):
		_objects_before[id] = data.get_floor(floor_index).objects.get(id)
	_objects_after[id] = value


## Every object as it will be after this edit.
func objects_after(data: HouseData) -> Dictionary[int, PlacedObject]:
	var objects := data.get_floor(floor_index).objects.duplicate()
	for id in _objects_after:
		if _objects_after[id] == null:
			objects.erase(id)
		else:
			objects[id] = _objects_after[id]
	return objects


func removed_walls() -> Array[Vector3i]:
	var edges: Array[Vector3i] = []
	for edge in _walls_after:
		if _walls_after[edge] == null and _walls_before[edge] != null:
			edges.append(edge)
	return edges
