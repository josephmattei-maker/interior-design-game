# Places rooms of one fixed size, centered on the mouse and lined up with the large squares.
class_name RoomTool
extends BuildTool

## In large squares.
var size := Vector2i.ONE
## The garage or outdoor area being placed, or null for a plain room.
var kind: RoomItemDef

var _area := Rect2i()
var _keep_walls := false


func move(point: Vector3, keep_walls: bool) -> void:
	var half := Vector3(size.x - 1, 0.0, size.y - 1) * lot.tile_size / 2.0
	var per_tile := lot.cells_per_tile()
	var corner := _on_your_land(grid.world_to_tile(point - half), grid.world_to_tile(point))
	_area = Rect2i(corner * per_tile, size * per_tile)
	_keep_walls = keep_walls


# A big room pointed near the edge of your land slides back onto it, still under the pointer.
func _on_your_land(wanted: Vector2i, pointed: Vector2i) -> Vector2i:
	if plots == null:
		return wanted
	var best := wanted
	var best_distance := INF
	for x in range(pointed.x - size.x + 1, pointed.x + 1):
		for y in range(pointed.y - size.y + 1, pointed.y + 1):
			var corner := Vector2i(x, y)
			var away := Vector2(corner - wanted).length()
			if away < best_distance and RoomPlanner.rectangle(Rect2i(corner, size)).all(plots.has_tile):
				best = corner
				best_distance = away
	return best


func leave() -> void:
	_area = Rect2i()


func press() -> HouseEdit:
	if not _area.has_area():
		return null
	var cells := RoomPlanner.rectangle(_area)
	if not RoomPlanner.fits(data, lot, floor_index, cells):
		return null
	return RoomPlanner.place(data, floor_index, cells, _keep_walls, kind)


func preview() -> GhostShape:
	if not _area.has_area():
		return null
	return _cached(str(_area, _keep_walls, _label()), _make_preview)


func hint() -> String:
	return "Click to place a room.  Hold Ctrl to keep the wall between rooms.  Esc to stop."


func _label() -> String:
	return ""


## The footprint with the walls it would end up with, red if it does not fit.
func _make_preview() -> GhostShape:
	var shape := GhostShape.new()
	shape.areas = [_area]
	shape.label = _label()
	var cells := RoomPlanner.rectangle(_area)
	var outline := WallEdge.outline(cells)
	if not RoomPlanner.fits(data, lot, floor_index, cells):
		shape.state = GhostShape.State.INVALID
		shape.walls = outline
		return shape
	var edit := RoomPlanner.place(data, floor_index, cells, _keep_walls, kind)
	for edge in outline:
		if edit.wall_after(data, edge) != null:
			shape.walls.append(edge)
	return shape
