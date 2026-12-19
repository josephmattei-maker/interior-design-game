# Paints a covering onto single small squares of the roof: click one, or drag across several.
class_name RoofPaintTool
extends BuildTool

var roof: HouseRoof
var covering: StringName

var _square: Variant = null
var _dragging := false
var _painted: Dictionary[Vector3i, bool] = {}


func move(_point: Vector3, _keep_walls: bool) -> void:
	var hit := roof.pick(ray_origin, ray_direction)
	_square = hit.get("square")
	if _dragging and _square != null:
		_painted[_square] = true


func leave() -> void:
	_square = null


func press() -> HouseEdit:
	_dragging = true
	if _square != null:
		_painted[_square] = true
	return null


## The whole drag is one change, so one undo takes it all back.
func release() -> HouseEdit:
	if not _dragging:
		return null
	_dragging = false
	var paint := data.roof_paint.duplicate()
	for square in _painted:
		# A square in the roof's own covering needs no note of its own.
		if String(covering) == data.roof[1]:
			paint.erase(square)
		else:
			paint[square] = String(covering)
	_painted.clear()
	var edit := HouseEdit.new(floor_index)
	edit.set_roof_paint(data, paint)
	return edit


func cancel() -> bool:
	var was_dragging := _dragging
	_dragging = false
	_painted.clear()
	roof.highlight([])
	return was_dragging


func preview() -> GhostShape:
	var squares: Array[Vector3i] = []
	squares.assign(_painted.keys())
	if _square != null:
		squares.append(_square)
	roof.highlight(squares)
	return null


func wants_roof() -> bool:
	return true


func wants_floor_grid() -> bool:
	return false


func hint() -> String:
	return "%s: click a square of roof, or drag to brush.  Esc to stop." \
			% HouseRoof.MATERIALS[covering].name
