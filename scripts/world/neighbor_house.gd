# One house of the neighborhood, built from a saved house text and drawn from outside with its
# roof. It is turned to face the road and scaled down if it is bigger than a plot.
class_name NeighborHouse
extends Node3D

var _data := HouseData.new()
var _holder := Node3D.new()
var _footprint := Rect2()
var _view := HouseView.new()
var _things := ObjectView.new()
var _doors: WalkDoors


## Builds the house from its saved text. Returns false if there is nothing to show.
func build(text: String, lot: LotSettings, look: HouseLook) -> bool:
	var edit := HouseFile.to_edit(_data, text)
	if edit == null:
		return false
	edit.apply(_data)
	_footprint = _bounds()
	if _footprint.size == Vector2.ZERO:
		return false
	add_child(_holder)
	_view.data = _data
	_view.lot = lot
	_view.look = look
	_holder.add_child(_view)
	var roof := HouseRoof.new()
	roof.data = _data
	roof.house = _view
	roof.lot = lot
	roof.look = look
	_holder.add_child(roof)
	var chimneys := HouseChimneys.new()
	chimneys.data = _data
	chimneys.roof = roof
	_holder.add_child(chimneys)
	var things := _things
	things.data = _data
	things.house = _view
	# Lamps of a whole street would cost too much, and nobody sees inside from here.
	things.light_limit = 0
	things.shadow_limit = 0
	_holder.add_child(things)
	_view.set_exterior(true)
	# The house was filled before there was anything to show it, so what is in it is announced now.
	for floor_index in HouseData.MAX_FLOORS:
		var ids: Array[int] = []
		ids.assign(_data.get_floor(floor_index).objects.keys())
		_data.objects_changed.emit(floor_index, ids)
	var middle := _footprint.get_center()
	_holder.position = Vector3(-middle.x, 0.0, -middle.y)
	return true


## Stands the house on its plot: turned so its front door faces `towards`, shrunk to fit.
func place(centre: Vector3, towards: Vector2, largest: float) -> void:
	var front := _front()
	var turn := roundf((front.angle() - towards.angle()) / (PI / 2.0)) * (PI / 2.0)
	rotation.y = turn
	var shrink := minf(1.0, largest / maxf(_footprint.size.x, _footprint.size.y))
	scale = Vector3.ONE * shrink
	position = centre


## Stands your own house where it was built.
func stand_home() -> void:
	position = -_holder.position


## The way the front faces in the house's own ground plan.
func front() -> Vector2:
	return _front()


## Opens or shuts the front door for someone at it. from is where the caller stands.
func open_door(open: bool, from: Vector3) -> void:
	var id := _front_door()
	if id == 0:
		return
	if _doors == null:
		_doors = WalkDoors.new()
		_doors.data = _data
		_doors.things = _things
		add_child(_doors)
		_doors.build()
	if _doors.is_door(id) and _doors.open.get(id, false) != open:
		_doors.toggle(id, from)


# The ground floor door that leads outside, or 0.
func _front_door() -> int:
	for object: PlacedObject in _data.get_floor(0).objects.values():
		if WalkDoors.KINDS.has(object.item_id):
			var beside := WallEdge.tiles_beside(object.edge)
			if _data.indoor(0, beside[0]) != _data.indoor(0, beside[1]):
				return object.id
	return 0


## Where the front door is on the street, or the middle of the front wall without one.
func door() -> Vector3:
	for object: PlacedObject in _data.get_floor(0).objects.values():
		if WalkDoors.KINDS.has(object.item_id):
			var beside := WallEdge.tiles_beside(object.edge)
			if _data.indoor(0, beside[0]) != _data.indoor(0, beside[1]):
				return transform * (_holder.position + Vector3(object.position.x, 0.0, object.position.y))
	var front := _footprint.get_center() + _front() * _footprint.size / 2.0
	return transform * (_holder.position + Vector3(front.x, 0.0, front.y))


## How far the walls reach to each side of the plot's middle, along the street.
func half_width() -> float:
	var turned := roundi(rotation.y / (PI / 2.0)) % 2 != 0
	return (_footprint.size.y if turned else _footprint.size.x) * scale.x / 2.0


## True if something of this house or its garden is within this far of a spot on the street.
func covers(at: Vector3, radius: float) -> bool:
	var local := transform.affine_inverse() * at - _holder.position
	var spot := Vector2(local.x, local.z)
	var reach := radius / scale.x
	if _footprint.grow(reach).has_point(spot):
		return true
	for floor_index in HouseData.MAX_FLOORS:
		for object: PlacedObject in _data.get_floor(floor_index).objects.values():
			if object.position.distance_to(spot) < reach + 0.7:
				return true
	return false


## The height of the tallest part, for putting a name above the house.
func top() -> float:
	return (_view.floor_top(1) + _view.wall_height(1) + 5.0) * scale.y


# The ground the house covers, from its floor tiles.
func _bounds() -> Rect2:
	var low := Vector2i(100000, 100000)
	var high := Vector2i(-100000, -100000)
	var any := false
	for floor_index in HouseData.MAX_FLOORS:
		for cell: Vector2i in _data.get_floor(floor_index).tiles:
			any = true
			low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
			high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
	if not any:
		return Rect2()
	var start := HouseSpace.corner(low)
	return Rect2(start, HouseSpace.corner(high + Vector2i.ONE) - start)


# The way the front door looks out of the house, or south if there is no door to the outside.
func _front() -> Vector2:
	for object: PlacedObject in _data.get_floor(0).objects.values():
		if not WalkDoors.KINDS.has(object.item_id):
			continue
		var beside := WallEdge.tiles_beside(object.edge)
		var low_inside := _data.indoor(0, beside[0])
		if low_inside == _data.indoor(0, beside[1]):
			continue
		var across := Vector2(0, 1) if object.edge.z == WallEdge.Axis.X else Vector2(1, 0)
		return across if low_inside else -across
	return Vector2(0, 1)


## Puts the house's walls and garden things in the way of someone walking the street.
func add_solids(world: WalkWorld) -> void:
	var turn := -global_rotation.y
	var shrink := scale.x
	# One box along each row of floor, so an L-shaped house keeps its open corner.
	var cells: Dictionary[Vector2i, bool] = {}
	for floor_index in HouseData.MAX_FLOORS:
		for cell: Vector2i in _data.get_floor(floor_index).tiles:
			cells[cell] = true
	for first: Vector2i in cells:
		if cells.has(first + Vector2i.LEFT):
			continue
		var length := 1
		while cells.has(first + Vector2i(length, 0)):
			length += 1
		var low := HouseSpace.corner(first)
		var long := Vector2(length, 1) * HouseSpace.cell
		var box := WalkWorld.Box.new()
		box.centre = _on_street(low + long / 2.0)
		box.half = long / 2.0 * shrink
		box.turn = turn
		world.add_box(box)
	for object: PlacedObject in _data.get_floor(0).objects.values():
		var item := Catalog.get_item(object.item_id)
		if item == null or item.placement_type != ItemDef.PlacementType.FLOOR \
				or _data.indoor(0, HouseSpace.cell_at(object.position)):
			continue
		world.add_outdoor_prop(item, _on_street(object.position), turn - deg_to_rad(object.rotation),
				shrink)


# A spot of the house's own ground plan, on the street's.
func _on_street(spot: Vector2) -> Vector2:
	var at := global_transform * (_holder.position + Vector3(spot.x, 0.0, spot.y))
	return Vector2(at.x, at.z)
