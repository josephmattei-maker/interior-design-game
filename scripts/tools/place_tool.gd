# Places copies of one item: click to put one down, or drag to paint a row of them.
class_name PlaceTool
extends BuildTool

var item: ItemDef
## Stays for the next copies.
var rotation := 0.0
var mirrored := false

var _current := {}
# Copies laid down by the drag in progress, under temporary negative ids.
var _stroke: Dictionary[int, PlacedObject] = {}
var _dragging := false


func move(_point: Vector3, _keep_walls: bool) -> void:
	_current = placer.candidate(item, ray_origin, ray_direction, rotation, _stroke)
	if not _current.is_empty():
		_current.object.mirrored = mirrored
	if _dragging:
		_add_current()


func leave() -> void:
	_current = {}


func press() -> HouseEdit:
	_dragging = true
	_add_current()
	return null


## The whole drag is one change, so one undo takes it all back.
func release() -> HouseEdit:
	if not _dragging:
		return null
	_dragging = false
	var edit := HouseEdit.new(floor_index)
	for planned: PlacedObject in _stroke.values():
		planned.id = data.new_object_id()
		edit.set_object(data, planned.id, planned)
	_stroke.clear()
	return edit


func cancel() -> bool:
	var was_dragging := _dragging
	_dragging = false
	_stroke.clear()
	return was_dragging


func turn(direction: int) -> HouseEdit:
	rotation = fposmod(rotation + direction * 90.0, 360.0)
	return null


func mirror() -> HouseEdit:
	mirrored = not mirrored and not item.stairs
	return null


func preview() -> GhostShape:
	var shape := GhostShape.new()
	var key := str(item.id, rotation, mirrored, _stroke.size())
	if not _current.is_empty():
		var object: PlacedObject = _current.object
		key += str(object.position, object.height, object.rotation, _current.valid)
	for planned: PlacedObject in _stroke.values():
		shape.models.append([planned, true])
	# A copy just laid down would show the next one as blocked, so only show free spots.
	if not _current.is_empty() and (not _dragging or _current.valid):
		shape.models.append([_current.object, _current.valid])
	return _cached(key, func() -> GhostShape: return shape)


func wants_roof() -> bool:
	return item.placement_type == ItemDef.PlacementType.SURFACE \
			or item.placement_type == ItemDef.PlacementType.FLOOR and not item.stairs


func wants_wall_grid() -> bool:
	return item.placement_type in [ItemDef.PlacementType.WALL_MOUNTED, ItemDef.PlacementType.IN_WALL]


func hint() -> String:
	if item.placement_type == ItemDef.PlacementType.SURFACE:
		return "%s: click a table, counter or shelf.  Esc to stop." % item.display_name
	if wants_wall_grid():
		return "%s: click a full-height wall.  Esc to stop." % item.display_name
	return "%s: click to place, drag to paint copies.  Q / E turn.  Alt places freely." \
			% item.display_name


func _add_current() -> void:
	if _current.is_empty() or not _current.valid:
		return
	var object: PlacedObject = _current.object
	# Copies are spaced by their size, also where nothing else would keep them apart.
	var spacing := minf(item.footprint.x, item.footprint.y) * HouseSpace.cell - 0.05
	for other: PlacedObject in _stroke.values():
		if other.position.distance_to(object.position) < spacing \
				and absf(other.height - object.height) < 0.05:
			return
	object.id = -_stroke.size() - 1
	_stroke[object.id] = object
