# The tool in hand when nothing else is. Click an object to select it (Shift adds, Shift-drag
# draws a box on the screen), drag to move, R for the rotation wheel. Click a floor to select
# its room.
class_name SelectTool
extends BuildTool

enum Drag { NONE, OBJECTS, ROOM, BOX, WHEEL }

## The first selected object changed, for the camera's F key. null means nothing is selected.
signal focus_changed(node: Node3D)

const WHEEL_STEP := 15.0
const MOVE_THRESHOLD := 0.12
## A Shift press that moves less than this many pixels is a click, not a box.
const BOX_PIXELS := 8.0

## Selected object ids.
var selected: Array[int] = []

# Selected rooms, by id. Shift adds more.
var _rooms: Array[int] = []
# Where on a wall item the pointer took hold: along the wall and up it, in meters.
var _grab := Vector2.ZERO
var _drag := Drag.NONE
var _point := Vector2.ZERO
var _grabbed := Vector2.ZERO
var _keep_walls := false
var _wheel := false
var _angle := 0.0
var _cells: Array[Vector2i] = []
var _cells_key := ""
# Where on screen the box was started.
var _box_from := Vector2.ZERO


## The box being drawn on screen, empty when there is none.
func drag_box() -> Rect2:
	if _drag != Drag.BOX:
		return Rect2()
	var box := Rect2(_box_from, pointer - _box_from).abs()
	return box if box.size.length() > BOX_PIXELS else Rect2()


func move(point: Vector3, keep_walls: bool) -> void:
	_point = Vector2(point.x, point.z)
	_keep_walls = keep_walls
	if _drag == Drag.WHEEL:
		var object := _object(selected[0])
		var away := _point - object.position
		_angle = fposmod(rad_to_deg(atan2(away.x, away.y)), 360.0)
		if _square(object) or not Input.is_key_pressed(KEY_SHIFT):
			_angle = fposmod(snappedf(_angle, 90.0 if _square(object) else WHEEL_STEP), 360.0)


func wants_roof() -> bool:
	return true


func leave() -> void:
	# Off the pointer, a drag shows things where they came from.
	_point = _grabbed


func press() -> HouseEdit:
	if _wheel:
		var radius := _wheel_radius(_object(selected[0]))
		if absf(_point.distance_to(_object(selected[0]).position) - radius) < 0.45:
			_drag = Drag.WHEEL
			_angle = _object(selected[0]).rotation
			return null
		_wheel = false
	_grabbed = _point
	var id := objects.pick(floor_index, ray_origin, ray_direction)
	var shift := Input.is_action_pressed(&"multi_select") or Input.is_key_pressed(KEY_CTRL)
	if shift:
		# A drag draws a box, even when it starts on a rug or a table; a plain click adds the thing
		# or the room under the pointer (see release).
		_box_from = pointer
		_drag = Drag.BOX
		return null
	if id != 0:
		if not selected.has(id):
			selected.assign([id])
		_rooms.clear()
		_drag = Drag.OBJECTS
		_grab = _grab_of(_object(id))
		_selection_changed()
		return null
	selected.clear()
	_selection_changed()
	var tile: HouseTile = data.get_floor(floor_index).tiles.get(HouseSpace.cell_at(_point))
	_rooms.clear()
	if tile != null:
		_rooms.append(tile.room_id)
	_drag = Drag.NONE if tile == null else Drag.ROOM
	return null


func release() -> HouseEdit:
	var drag := _drag
	_drag = Drag.NONE
	match drag:
		Drag.OBJECTS:
			return _move_edit()
		Drag.ROOM:
			var offset := _offset()
			if offset != Vector2i.ZERO and _room_fits(offset):
				return RoomPlanner.move(data, floor_index, _rooms, RoomTransform.shift(offset), _keep_walls)
		Drag.BOX:
			var box := Rect2(_box_from, pointer - _box_from).abs()
			if box.size.length() <= BOX_PIXELS:
				_shift_click()
				return null
			_select_in(box)
		Drag.WHEEL:
			var object := _object(selected[0]).copy()
			object.rotation = _angle
			return _checked([object])
	return null


func delete() -> HouseEdit:
	if not selected.is_empty():
		var edit := HouseEdit.new(floor_index)
		for id in selected:
			edit.set_object(data, id, null)
		selected.clear()
		_selection_changed()
		return edit
	if _rooms.is_empty():
		return null
	var removal := RoomPlanner.remove(data, floor_index, _rooms)
	_rooms.clear()
	return removal


func turn(direction: int) -> HouseEdit:
	if selected.is_empty() and not _rooms.is_empty():
		return _turn_rooms(direction > 0)
	var turned: Array[PlacedObject] = []
	for id in selected:
		var object := _object(id)
		if object.side != 0:
			continue
		var other := object.copy()
		other.rotation = fposmod(other.rotation + direction * 90.0, 360.0)
		if placer.snapping and other.parent_id == 0:
			other.position = PlacementRules.snap(Catalog.get_item(other.item_id), other.position,
					other.rotation)
		turned.append(other)
	return _checked(turned)


## Alt+Q. Stairs are left alone, since the hole above them would not flip with them.
func mirror() -> HouseEdit:
	var edit := HouseEdit.new(floor_index)
	for id in selected:
		var other := _object(id).copy()
		if Catalog.get_item(other.item_id).stairs:
			continue
		other.mirrored = not other.mirrored
		edit.set_object(data, id, other)
	return edit


## ] and [: moves selected windows and hanging items up or down the wall.
func raise(meters: float) -> HouseEdit:
	var moved: Array[PlacedObject] = []
	for id in selected:
		var object := _object(id)
		var item := Catalog.get_item(object.item_id)
		if object.side == 0 or not Placer.slides(item):
			continue
		var other := object.copy()
		other.height = clampf(snappedf(other.height + meters, Placer.PROP_STEP), 0.1,
				maxf(0.1, placer.highest_bottom(item)))
		if not is_equal_approx(other.height, object.height):
			moved.append(other)
	if moved.is_empty():
		return null
	var edit := HouseEdit.new(floor_index)
	for object in moved:
		if not _wall_clear(object):
			return null
		edit.set_object(data, object.id, object)
	return edit


# A raised item must not run into another on the same wall.
func _wall_clear(object: PlacedObject) -> bool:
	var item := Catalog.get_item(object.item_id)
	return placer.candidate_fits(item, object, selected)


# Q and E on selected rooms turn them a quarter turn about their middle, with what is in them.
func _turn_rooms(clockwise: bool) -> HouseEdit:
	var cells := _room_cells()
	var change := RoomTransform.turn(RoomTransform.middle_of(cells), clockwise)
	var landed: Array[Vector2i] = []
	for cell in cells:
		landed.append(change.cell(cell))
	if RoomPlanner.covered(data, floor_index, cells) \
			or not RoomPlanner.fits(data, lot, floor_index, landed, _rooms):
		return null
	return RoomPlanner.move(data, floor_index, _rooms, change, _keep_walls)


## R: the ring for turning the first selected object to any angle.
func toggle_wheel() -> void:
	_wheel = not _wheel and not selected.is_empty() and _object(selected[0]).side == 0
	_drag = Drag.NONE


func cancel() -> bool:
	if _wheel:
		_wheel = false
		_drag = Drag.NONE
		return true
	if _drag != Drag.NONE:
		_drag = Drag.NONE
		return true
	var had := not _rooms.is_empty() or not selected.is_empty()
	_rooms.clear()
	selected.clear()
	_selection_changed()
	return had


## Puts the selection away when another tool is picked up.
func clear() -> void:
	_drag = Drag.NONE
	_wheel = false
	_rooms.clear()
	selected.clear()
	_selection_changed()


func preview() -> GhostShape:
	_forget_missing()
	var shape := GhostShape.new()
	if _wheel:
		var object := _object(selected[0])
		var angle := _angle if _drag == Drag.WHEEL else object.rotation
		shape.ring = [object.position, view.floor_top(floor_index), _wheel_radius(object), angle]
		if _drag == Drag.WHEEL:
			var other := object.copy()
			other.rotation = angle
			shape.models.append([other, _allowed(other)])
		return _cached(str("wheel", object.position, angle, _drag), func() -> GhostShape: return shape)
	if _drag == Drag.OBJECTS and (_point.distance_to(_grabbed) > MOVE_THRESHOLD or wants_wall_grid()):
		var key := "move"
		for moved in _moved():
			shape.models.append(moved)
			key += str(moved[0].position, moved[0].height, moved[0].rotation, moved[1])
		return _cached(key, func() -> GhostShape: return shape)
	if _rooms.is_empty() or _room_cells().is_empty():
		return null
	var offset := _offset() if _drag == Drag.ROOM else Vector2i.ZERO
	return _cached(str(_rooms, offset, _keep_walls), _room_preview.bind(offset))


func wants_wall_grid() -> bool:
	return _drag == Drag.OBJECTS and selected.size() == 1 and _object(selected[0]).side != 0


func wants_floor_grid() -> bool:
	return _drag == Drag.OBJECTS


func hint() -> String:
	if _wheel:
		return "Drag the ring to turn.  Snaps every 15°, Shift is free.  Square things turn by 90°.  R or Esc closes."
	if not selected.is_empty():
		return "Drag to move.  Q / E turn.  R wheel.  Ctrl+D copy.  Delete removes.  F focus."
	if not _rooms.is_empty():
		if RoomPlanner.covered(data, floor_index, _room_cells()):
			return "Take away the room upstairs before moving or deleting this one."
		return "Drag to move the room and what is in it.  Q / E turn it.  Shift+click adds another room.  Delete removes it."
	return "Click a thing or a room to select it.  Shift+click adds more.  Pick from the panel to build."


func _object(id: int) -> PlacedObject:
	return data.get_floor(floor_index).objects[id]


func _forget_missing() -> void:
	var present := data.get_floor(floor_index).objects
	var kept := selected.filter(func(id: int) -> bool: return present.has(id))
	if kept.size() != selected.size():
		selected = kept
		_wheel = false
		_drag = Drag.NONE
		_selection_changed()


func _selection_changed() -> void:
	objects.highlight(selected)
	focus_changed.emit(null if selected.is_empty() else objects.node_of(selected[0]))


## Things with a square footprint only turn in quarter turns, so they keep fitting the grid.
func _square(object: PlacedObject) -> bool:
	var footprint := Catalog.get_item(object.item_id).footprint
	return footprint.x == footprint.y


func _wheel_radius(object: PlacedObject) -> float:
	var size := Catalog.get_item(object.item_id).size
	return maxf(size.x, size.z) / 2.0 + 0.35


## Where the dragged objects would go: [object, allowed] for each.
func _moved() -> Array[Array]:
	var moved: Array[Array] = []
	var first := _object(selected[0])
	var item := Catalog.get_item(first.item_id)
	# A single wall item or prop follows walls and tables, the same as when it was placed.
	if selected.size() == 1 and (first.side != 0 or first.parent_id != 0):
		placer.grab = _grab
		var found := placer.candidate(item, ray_origin, ray_direction, first.rotation, {},
				[first.id])
		placer.grab = Vector2.ZERO
		if found.is_empty():
			return moved
		var object: PlacedObject = found.object
		object.id = first.id
		moved.append([object, found.valid])
		return moved
	var target := first.position + _point - _grabbed
	if placer.snapping:
		target = PlacementRules.snap(item, target, first.rotation)
	if item.placement_type == ItemDef.PlacementType.FLOOR and first.side == 0 and first.parent_id == 0 \
			and not on_roof:
		var anchor: Variant = placer.floor_point(ray_origin, ray_direction)
		if anchor != null and _point != _grabbed:
			var settled := first.copy()
			settled.position = target
			placer.settle(item, settled, Vector2(anchor.x, anchor.z))
			target = settled.position
	var delta := target - first.position
	for id in selected:
		var object := _object(id)
		# Wall items stay on their walls, and props ride along with their furniture.
		if object.side != 0 or selected.has(object.parent_id) or object.parent_id != 0:
			continue
		var other := object.copy()
		other.position += delta
		var piece := Catalog.get_item(other.item_id)
		if _point != _grabbed and piece.placement_type == ItemDef.PlacementType.FLOOR:
			other.on_roof = on_roof and not piece.stairs
		moved.append([other, _allowed(other)])
	return moved


func _allowed(object: PlacedObject) -> bool:
	var item := Catalog.get_item(object.item_id)
	if item.placement_type != ItemDef.PlacementType.FLOOR:
		return true
	return PlacementRules.floor_fits(data, floor_index, object, data.get_floor(floor_index).objects,
			selected)


func _move_edit() -> HouseEdit:
	var moved := _moved()
	# On a wall the ground barely moves when a window goes up or down, so compare the results.
	var on_wall := selected.size() == 1 and _object(selected[0]).side != 0
	if not on_wall and _point.distance_to(_grabbed) <= MOVE_THRESHOLD:
		return null
	if moved.is_empty() or moved.any(func(entry: Array) -> bool: return not entry[1]):
		return null
	if on_wall and not _changed(moved[0][0]):
		return null
	var edit := HouseEdit.new(floor_index)
	for entry in moved:
		edit.set_object(data, entry[0].id, entry[0])
	return edit


func _changed(object: PlacedObject) -> bool:
	var was := _object(object.id)
	return was.edge != object.edge or not is_equal_approx(was.height, object.height) \
			or was.side != object.side


## An edit that puts these changed objects in, unless one of them would not fit.
func _checked(changed: Array[PlacedObject]) -> HouseEdit:
	if changed.is_empty() or changed.any(func(o: PlacedObject) -> bool: return not _allowed(o)):
		return null
	var edit := HouseEdit.new(floor_index)
	for object in changed:
		edit.set_object(data, object.id, object)
	return edit


func _room_preview(offset: Vector2i) -> GhostShape:
	var shape := GhostShape.new()
	for cell in _room_cells():
		shape.cells.append(cell + offset)
	if offset == Vector2i.ZERO:
		shape.state = GhostShape.State.SELECTED
		return shape
	var edit: HouseEdit = null
	if _room_fits(offset):
		edit = RoomPlanner.move(data, floor_index, _rooms, RoomTransform.shift(offset), _keep_walls)
	else:
		shape.state = GhostShape.State.INVALID
	for edge in WallEdge.outline(shape.cells):
		if edit == null or edit.wall_after(data, edge) != null:
			shape.walls.append(edge)
	return shape


## How far the room drag has gone, in cells. A room that sits on the large squares moves by them.
func _offset() -> Vector2i:
	var per_tile := lot.cells_per_tile()
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for cell in _room_cells():
		low = low.min(cell)
		high = high.max(cell + Vector2i.ONE)
	var on_squares := low.x % per_tile == 0 and low.y % per_tile == 0 \
			and high.x % per_tile == 0 and high.y % per_tile == 0
	var step := per_tile if on_squares else 1
	var dragged := Vector2(HouseSpace.cell_at(_point) - HouseSpace.cell_at(_grabbed))
	return Vector2i((dragged / step).round()) * step


## Shift+click: adds the thing under the pointer to the selection or takes it out, and on bare
## floor does the same with the room.
func _shift_click() -> void:
	var id := objects.pick(floor_index, ray_origin, ray_direction)
	if id == 0:
		_toggle_room_at(_grabbed)
		return
	if selected.has(id):
		selected.erase(id)
	else:
		selected.append(id)
	_rooms.clear()
	_selection_changed()


## Adds everything whose middle is inside the box drawn on screen.
func _select_in(box: Rect2) -> void:
	var camera := objects.get_viewport().get_camera_3d()
	for object: PlacedObject in data.get_floor(floor_index).objects.values():
		var node := objects.node_of(object.id)
		if node == null or not node.visible or selected.has(object.id):
			continue
		var middle := node.global_position \
				+ Vector3.UP * Catalog.get_item(object.item_id).size.y / 2.0
		if not camera.is_position_behind(middle) and box.has_point(camera.unproject_position(middle)):
			selected.append(object.id)
	_rooms.clear()
	_selection_changed()


## Shift+click on a floor: adds that room to the selection, or takes it out again.
func _toggle_room_at(point: Vector2) -> void:
	var tile: HouseTile = data.get_floor(floor_index).tiles.get(HouseSpace.cell_at(point))
	if tile == null:
		return
	selected.clear()
	if _rooms.has(tile.room_id):
		_rooms.erase(tile.room_id)
	else:
		_rooms.append(tile.room_id)
	_selection_changed()


## Where the pointer holds a window or picture: along its wall and up from its middle.
func _grab_of(object: PlacedObject) -> Vector2:
	if object.side == 0:
		return Vector2.ZERO
	var at: Variant = placer.wall_hit(object.edge, ray_origin, ray_direction)
	if at == null:
		return Vector2.ZERO
	var along: float = at.x - object.position.x if object.edge.z == WallEdge.Axis.X \
			else at.z - object.position.y
	var item := Catalog.get_item(object.item_id)
	return Vector2(along, at.y - view.floor_top(floor_index) - object.height - item.size.y / 2.0)


func _room_cells() -> Array[Vector2i]:
	var key := str(_rooms, " ", data.revision)
	if key != _cells_key:
		_cells_key = key
		_cells = RoomPlanner.room_tiles(data, floor_index, _rooms)
	return _cells


func _room_fits(offset: Vector2i) -> bool:
	var moved: Array[Vector2i] = []
	for cell in _room_cells():
		moved.append(cell + offset)
	return not RoomPlanner.covered(data, floor_index, _room_cells()) \
			and RoomPlanner.fits(data, lot, floor_index, moved, _rooms)
