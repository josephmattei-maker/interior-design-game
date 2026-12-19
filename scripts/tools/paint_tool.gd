# Paints a floor covering or wall finish. How much a click takes is the scope: one small square,
# a room's floor or a stretch of wall (Shift-click: the whole room), or the whole house. Dragging
# brushes single squares.
class_name PaintTool
extends BuildTool

enum Scope { SQUARE, AREA, HOUSE }

## Cells painted around the pointer while brushing; 0 paints single cells.
const BRUSH := 0

var style: StyleItemDef
var scope := Scope.AREA

var _cell := GridService.NO_TILE
var _start := GridService.NO_TILE
var _face := {}
var _dragging := false
# What the drag in progress will paint.
var _cells: Dictionary[Vector2i, bool] = {}
var _faces: Dictionary[Vector3i, bool] = {}


func move(point: Vector3, _keep_walls: bool) -> void:
	if _paints_floor():
		_cell = grid.world_to_cell(point)
		if _dragging and (_cell != _start or not _cells.is_empty()):
			if _cells.is_empty():
				_brush(_start)
			_brush(_cell)
		return
	_face = view.pick_face(floor_index, ray_origin, ray_direction)
	if _dragging and not _face.is_empty():
		_faces[Vector3i(_face.edge.x, _face.edge.y, _key(_face.edge.z, _face.side))] = true


func leave() -> void:
	_face = {}
	_cell = GridService.NO_TILE


func press() -> HouseEdit:
	_dragging = true
	_start = _cell
	if not _paints_floor() and not _face.is_empty():
		_faces[Vector3i(_face.edge.x, _face.edge.y, _key(_face.edge.z, _face.side))] = true
	return null


func release() -> HouseEdit:
	if not _dragging:
		return null
	_dragging = false
	var edit := HouseEdit.new(floor_index)
	if scope == Scope.HOUSE:
		var pointed := data.get_floor(floor_index).tiles.has(_cell) if _paints_floor() \
				else not _face.is_empty()
		if pointed:
			edit = _whole_house()
	elif _paints_floor():
		var cells: Array = _cells.keys()
		if cells.is_empty():
			cells = _room_of(_start) if scope == Scope.AREA else [_start]
		_lay(edit, cells)
	else:
		_coat(edit, _targets())
	_cells.clear()
	_faces.clear()
	return edit


func cancel() -> bool:
	var was_dragging := _dragging
	_dragging = false
	_cells.clear()
	_faces.clear()
	return was_dragging


func preview() -> GhostShape:
	var shape := GhostShape.new()
	shape.state = GhostShape.State.SELECTED
	if _paints_floor():
		if not _cells.is_empty():
			shape.cells.assign(_cells.keys())
		elif data.get_floor(floor_index).tiles.has(_cell):
			match scope:
				Scope.SQUARE:
					shape.cells.assign([_cell])
				Scope.AREA:
					shape.cells.assign(_room_of(_cell))
				Scope.HOUSE:
					shape.cells.assign(data.get_floor(floor_index).tiles.keys())
		return _cached(str(_cell, _cells.size(), scope), func() -> GhostShape: return shape)
	shape.faces = _targets()
	return _cached(str(shape.faces), func() -> GhostShape: return shape)


func wants_floor_grid() -> bool:
	return false


func hint() -> String:
	var choices := ["a small square", "a room to cover all of it", "any floor to cover them all"] \
			if _paints_floor() else ["a small piece of wall",
			"a wall face (Shift: the whole room)", "any wall to paint them all"]
	return "%s: click %s, or drag to brush." % [style.display_name, choices[scope]]


func _paints_floor() -> bool:
	return style.placement_type == ItemDef.PlacementType.STYLE_FLOOR


func _lay(edit: HouseEdit, cells: Array) -> void:
	for cell: Vector2i in cells:
		var tile: HouseTile = data.get_floor(edit.floor_index).tiles.get(cell)
		if tile != null and tile.floor_style != style.id:
			edit.set_tile(data, cell, HouseTile.new(tile.room_id, style.id, tile.open))


func _coat(edit: HouseEdit, faces: Array[Array]) -> void:
	for entry in faces:
		var wall: HouseWall = edit.wall_after(data, entry[0])
		var painted := HouseWall.new(wall.kind, wall.style_low, wall.style_high)
		if entry[1] < 0:
			painted.style_low = style.id
		else:
			painted.style_high = style.id
		if painted.style_low != wall.style_low or painted.style_high != wall.style_high:
			edit.set_wall(data, entry[0], painted)


# Every floor, or both faces of every wall, on both stories.
func _whole_house() -> HouseEdit:
	var edits: Array[HouseEdit] = []
	for story in HouseData.MAX_FLOORS:
		var edit := HouseEdit.new(story)
		if _paints_floor():
			_lay(edit, data.get_floor(story).tiles.keys())
		else:
			_coat(edit, _all_faces(story))
		edits.append(edit)
	edits[0].upper = edits[1]
	return edits[0]


func _all_faces(story: int) -> Array[Array]:
	var found: Array[Array] = []
	for edge: Vector3i in data.get_floor(story).walls:
		found.append([edge, -1])
		found.append([edge, 1])
	return found


## Packs a wall axis and face side into one number.
func _key(axis: int, side: int) -> int:
	return axis * 2 + (1 if side > 0 else 0)


func _brush(middle: Vector2i) -> void:
	for x in range(-BRUSH, BRUSH + 1):
		for y in range(-BRUSH, BRUSH + 1):
			var cell := middle + Vector2i(x, y)
			if data.get_floor(floor_index).tiles.has(cell):
				_cells[cell] = true


func _room_of(cell: Vector2i) -> Array[Vector2i]:
	var tile: HouseTile = data.get_floor(floor_index).tiles.get(cell)
	if tile == null:
		return []
	return RoomPlanner.room_tiles(data, floor_index, [tile.room_id])


## The wall faces that would be painted now, as [edge, side].
func _targets() -> Array[Array]:
	var found: Array[Array] = []
	var walls := data.get_floor(floor_index).walls
	if not _faces.is_empty() and (_faces.size() > 1 or not Input.is_key_pressed(KEY_SHIFT)):
		if _faces.size() > 1:
			for key in _faces:
				var edge := Vector3i(key.x, key.y, key.z / 2)
				if walls.has(edge):
					found.append([edge, 1 if key.z % 2 == 1 else -1])
			return found
	if _face.is_empty() or not walls.has(_face.edge):
		return found
	if scope == Scope.HOUSE:
		return _all_faces(floor_index)
	if scope == Scope.SQUARE:
		found.append([_face.edge, _face.side])
		return found
	if not Input.is_key_pressed(KEY_SHIFT):
		for edge in WallEdge.straight_run(walls, _face.edge):
			found.append([edge, _face.side])
		return found
	# The inside of the whole room on the pointed side (or the other side, from outdoors).
	var beside := WallEdge.tiles_beside(_face.edge)
	var tiles := data.get_floor(floor_index).tiles
	var cell := beside[1] if _face.side > 0 else beside[0]
	if not tiles.has(cell):
		cell = beside[0] if _face.side > 0 else beside[1]
	var room := _room_of(cell)
	var own := {}
	for at in room:
		own[at] = true
	for edge in WallEdge.all(room):
		if walls.has(edge):
			var pair := WallEdge.tiles_beside(edge)
			if own.has(pair[0]):
				found.append([edge, -1])
			if own.has(pair[1]):
				found.append([edge, 1])
	return found
