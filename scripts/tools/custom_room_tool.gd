# Drags out a room of any rectangle size on the small grid: press on one cell, release on another.
class_name CustomRoomTool
extends RoomTool

## The longest side allowed, in cells.
var max_cells := 60

var _start := Vector2i.ZERO
var _dragging := false


func move(point: Vector3, keep_walls: bool) -> void:
	var cell := grid.world_to_cell(point)
	var from := _start if _dragging else cell
	var reach := Vector2i.ONE * (max_cells - 1)
	cell = cell.clamp(from - reach, from + reach)
	_area = Rect2i(from.min(cell), (cell - from).abs() + Vector2i.ONE)
	_keep_walls = keep_walls


func leave() -> void:
	# A drag keeps its last rectangle while the pointer is over the UI.
	if not _dragging:
		_area = Rect2i()


func press() -> HouseEdit:
	if _area.has_area():
		_start = _area.position
		_dragging = true
	return null


func release() -> HouseEdit:
	if not _dragging:
		return null
	_dragging = false
	return super.press()


func cancel() -> bool:
	var was_dragging := _dragging
	_dragging = false
	return was_dragging


func hint() -> String:
	return "Drag out any size of room, one small square at a time.  Ctrl keeps shared walls."


func _label() -> String:
	if not _dragging:
		return ""
	var meters := Vector2(_area.size) * lot.cell_size
	return "%.1f × %.1f m" % [meters.x, meters.y]
