# Draws or erases walls along the small grid. The full eraser takes whole straight walls, every
# one you click or drag across; the fine eraser takes only the pieces themselves.
class_name WallTool
extends BuildTool

## The WallItemDef id to draw.
var kind: StringName
## The eraser button. Holding Shift while pressing erases too.
var eraser := false
## With the eraser: one small piece at a time.
var fine := false

var _start := HouseView.NO_EDGE
var _end := HouseView.NO_EDGE
var _pointed := HouseView.NO_EDGE
var _dragging := false
var _erasing := false


func aim(origin: Vector3, direction: Vector3) -> void:
	super(origin, direction)
	_pointed = view.pick_wall(floor_index, origin, direction) if _wants_to_erase() \
			else HouseView.NO_EDGE


func move(point: Vector3, _keep_walls: bool) -> void:
	var at := (Vector2(point.x, point.z) + lot.size_m() / 2.0) / lot.cell_size
	var edge := WallEdge.nearest(at) if _pointed == HouseView.NO_EDGE else _pointed
	if not _dragging:
		_start = edge if _on_lot(edge) else HouseView.NO_EDGE
		_end = _start
		return
	# The run stays on the line where it started.
	var along_x := _start.z == WallEdge.Axis.X
	var to := floori(at.x if along_x else at.y)
	if _pointed != HouseView.NO_EDGE and _pointed.z == _start.z:
		to = _pointed.x if along_x else _pointed.y
	to = clampi(to, 0, (lot.lot_cells().x if along_x else lot.lot_cells().y) - 1)
	_end = Vector3i(to, _start.y, _start.z) if along_x else Vector3i(_start.x, to, _start.z)


func leave() -> void:
	if not _dragging:
		_start = HouseView.NO_EDGE


func press() -> HouseEdit:
	if _start != HouseView.NO_EDGE:
		_erasing = _wants_to_erase()
		_dragging = true
	return null


func release() -> HouseEdit:
	if not _dragging:
		return null
	var run := _run(_erasing)
	_dragging = false
	var edit := HouseEdit.new(floor_index)
	for edge in run:
		var taken := data.get_floor(floor_index).walls.has(edge)
		if _erasing and taken:
			edit.set_wall(data, edge, null)
		elif not _erasing and not taken:
			edit.set_wall(data, edge, HouseWall.new(kind))
	return edit


func cancel() -> bool:
	var was_dragging := _dragging
	_dragging = false
	return was_dragging


func preview() -> GhostShape:
	if _start == HouseView.NO_EDGE:
		return null
	var erasing := _erasing if _dragging else _wants_to_erase()
	return _cached(str(_start, _end, erasing), _make_preview.bind(erasing))


func hint() -> String:
	if eraser:
		if fine:
			return "Click one small piece of wall, or drag along several.  Ctrl+Z brings them back."
		return "Click a wall to erase all of it, or drag across several.  Ctrl+Z brings them back."
	return "Drag along the grid to draw a wall.  Shift erases.  Esc to stop."


func _make_preview(erasing: bool) -> GhostShape:
	var shape := GhostShape.new()
	for edge in _run(erasing):
		var taken := data.get_floor(floor_index).walls.has(edge)
		# Red marks a wall in the way, or one about to be erased.
		if taken:
			shape.blocked_walls.append(edge)
		elif not erasing:
			shape.walls.append(edge)
	return shape


## The edges the tool is on: from start to end, or for the full eraser every straight wall that
## stretch touches.
func _run(erasing: bool) -> Array[Vector3i]:
	var walls := data.get_floor(floor_index).walls
	var step := WallEdge.step(_start)
	var length := (_end.x - _start.x) + (_end.y - _start.y)
	var run: Array[Vector3i] = []
	for i in absi(length) + 1:
		var edge := _start + step * i * signi(length)
		if _on_lot(edge):
			run.append(edge)
	if not erasing or fine:
		return run
	var whole: Dictionary[Vector3i, bool] = {}
	for edge in run:
		if walls.has(edge) and not whole.has(edge):
			for piece in WallEdge.straight_run(walls, edge):
				whole[piece] = true
	var found: Array[Vector3i] = []
	found.assign(whole.keys())
	return found


func _wants_to_erase() -> bool:
	return eraser or Input.is_key_pressed(KEY_SHIFT)


func _on_lot(edge: Vector3i) -> bool:
	var end := WallEdge.corners(edge)[1]
	var limit := lot.lot_cells()
	return edge.x >= 0 and edge.y >= 0 and end.x <= limit.x and end.y <= limit.y
