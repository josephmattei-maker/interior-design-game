# Dresses one plot of the neighborhood: boundary hedge or fence, front path, drive with a car,
# planting and a few garden things. Seeded by the plot number, so a street always looks the same.
# Nothing is put where the house or the player's own garden pieces already stand.
class_name Yard
extends Node3D

## Set on every catalog model put into the street, to the id of its item.
const ITEM := &"street_item"
const FLOWERS: Array[StringName] = [&"rose_bush", &"hydrangea", &"lavender", &"sunflowers"]
const TREES: Array[StringName] = [&"tree", &"tree_large", &"blossom_tree", &"autumn_tree",
		&"birch_tree", &"pine_tree_large", &"blossom_tree_large", &"tree_small"]
const EXTRAS: Array[StringName] = [&"bench", &"bird_bath", &"bbq", &"patio_set", &"swing",
		&"gazebo", &"pond", &"dog_house", &"fountain", &"boulders"]

var _random := RandomNumberGenerator.new()
var _house: NeighborHouse
var _centre := Vector3.ZERO
# Which way is into the plot: -1 on the far side of the road, 1 on the near side.
var _away := -1.0
var _layout: StreetLayout
# The drive (middle and length) and what is planted already, as x, z and room, so nothing overlaps.
var _drive_at := Vector2.ZERO
var _taken: Array[Vector3] = []


## Puts a catalog model into the street.
static func prop(parent: Node3D, id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var item := Catalog.get_item(id)
	if item == null:
		return null
	var node := item.instance(Vector2(at.x, at.z))
	Surfaces.dress(node)
	node.position = at
	node.rotation.y += yaw
	node.scale *= size
	node.set_meta(ITEM, id)
	parent.add_child(node)
	return node


## house is null on an empty plot.
func build(layout: StreetLayout, slot: int, house: NeighborHouse) -> void:
	_layout = layout
	_house = house
	_random.seed = 4211 + slot * 97
	_centre = layout.plot_centre(slot)
	_away = -1.0 if slot % 2 == 0 else 1.0
	if house == null:
		_empty_plot()
		return
	var door := house.door()
	var door_u := clampf(door.x - _centre.x, -12.0, 12.0)
	var door_v := clampf(_into(door.z), 4.0, _layout.plot_depth - 4.0)
	var beside := minf(house.half_width() + 2.2, _layout.plot_width / 2.0 - 2.4)
	var drive_u := beside if slot % 4 < 2 else -beside
	_drive(drive_u)
	_boundary(door_u, drive_u, slot)
	_path(door_u, door_v)
	_planting(door_u, door_v, drive_u)


# Plot coordinates: u along the road from the middle, v back from the pavement.
func _at(u: float, v: float, y := 0.0) -> Vector3:
	var front := _centre.z - _away * _layout.plot_depth / 2.0
	return Vector3(_centre.x + u, y, front + _away * v)


func _into(z: float) -> float:
	return (z - _centre.z) * _away + _layout.plot_depth / 2.0


func _free(at: Vector3, radius: float) -> bool:
	return _house == null or not _house.covers(at, radius)


func _place(id: StringName, u: float, v: float, yaw := 0.0, size := 1.0, room := 0.8) -> void:
	var at := _at(u, v)
	if not _free(at, room) or (absf(u - _drive_at.x) < 1.6 + room and v < _drive_at.y + room):
		return
	# Only the bigger things keep their distance; small flowers may crowd together.
	if room >= 0.7:
		for other in _taken:
			if Vector2(at.x, at.z).distance_to(Vector2(other.x, other.y)) < room + other.z:
				return
		_taken.append(Vector3(at.x, at.z, room))
	prop(self, id, at, yaw, size)


# Turned so a model's front looks at the road.
func _to_road() -> float:
	return 0.0 if _away < 0.0 else PI


func _boundary(door_u: float, drive_u: float, slot: int) -> void:
	var half := _layout.plot_width / 2.0
	var hedged := slot % 3 != 1
	var piece: StringName = &"hedge" if hedged else &"fence"
	var u := -half + 1.1
	while u < half - 0.9:
		if absf(u - door_u) > 2.0 and absf(u - drive_u) > 2.8:
			_place(piece, u, 0.5, 0.0, 1.0, 0.4)
		u += 2.05
	var v := 2.0
	while v < _layout.plot_depth - 0.5:
		_place(&"hedge", -half + 0.45, v, PI / 2.0, 1.0, 0.4)
		v += 2.05


func _path(door_u: float, door_v: float) -> void:
	var v := 0.3
	var index := 0
	while v < door_v - 0.3:
		_slab(_at(door_u, v, 0.03), Vector3(1.5, 0.05, 0.72), Color(0.74, 0.71, 0.65))
		if index % 2 == 1:
			for side: float in [-1.35, 1.35]:
				_place(FLOWERS[_random.randi() % 3], door_u + side, v, _random.randf() * TAU,
						_random.randf_range(0.7, 0.95), 0.3)
		v += 0.85
		index += 1
	_place(&"mailbox", door_u + 2.3, 0.1, _to_road(), 1.0, 0.2)
	for side: float in [-1.3, 1.3]:
		_place(&"lantern_post", door_u + side, 0.6, 0.0, 1.3, 0.2)


func _drive(drive_u: float) -> void:
	var reach := 0.0
	while reach < 11.0 and _free(_at(drive_u, reach + 1.0), 1.4):
		reach += 1.0
	if reach < 4.0:
		return
	_drive_at = Vector2(drive_u, reach)
	_slab(_at(drive_u, reach / 2.0, 0.02), Vector3(3.2, 0.04, reach), Color(0.5, 0.49, 0.48))
	if reach >= 5.0 and _random.randf() < 0.85:
		var car: StringName = &"car" if _random.randf() < 0.5 else &"blue_car"
		prop(self, car, _at(drive_u, reach - 2.6, 0.04), _to_road() if _random.randf() < 0.6 else _to_road() + PI)


func _planting(door_u: float, door_v: float, drive_u: float) -> void:
	var half := _layout.plot_width / 2.0
	var back := _layout.plot_depth
	# Big trees in the back corners and behind the house.
	for u: float in [-half + 3.5, -5.0, 6.0, half - 3.5]:
		var id := TREES[_random.randi() % TREES.size()]
		_place(id, u + _random.randf_range(-1.5, 1.5), back - _random.randf_range(1.5, 4.0), 0.0,
				_random.randf_range(0.9, 1.25), 1.4)
	for u: float in [-half + 3.0, half - 2.5]:
		_place(TREES[_random.randi() % TREES.size()], u, _random.randf_range(4.0, 8.0), 0.0, 0.95, 1.6)
	# Flower beds under the front windows and along the front boundary.
	for u: float in [-6.5, -3.6, 3.6, 6.5]:
		_place(&"flower_bed", door_u + u, door_v - 1.6, 0.0, 1.0, 0.7)
	for i in 14:
		var u := -half + 2.0 + i * (_layout.plot_width - 4.0) / 13.0
		if absf(u - door_u) > 2.6 and absf(u - drive_u) > 2.6:
			_place(FLOWERS[(i + _random.randi() % 2) % 3], u, 1.5, _random.randf() * TAU,
					_random.randf_range(0.6, 0.9), 0.4)
	# Shrubs hugging the front of the house.
	for i in 9:
		var u := -10.0 + i * 2.5
		if absf(u - door_u) > 2.2:
			var shrub: StringName = [&"shrub", &"hydrangea", &"topiary", &"rose_bush"][_random.randi() % 4]
			_place(shrub, u, door_v - 1.1, _random.randf() * TAU, _random.randf_range(0.75, 1.0), 0.45)
	# A few things the neighbors keep out.
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var id := EXTRAS[_random.randi() % EXTRAS.size()]
		_place(id, side * _random.randf_range(9.0, half - 3.0), _random.randf_range(6.0, back - 5.0),
				_random.randf() * TAU, 1.25, 1.8)


func _empty_plot() -> void:
	_box(_at(0.0, 3.0, 0.6), Vector3(0.12, 1.2, 0.12), Color(0.35, 0.24, 0.15))
	_box(_at(0.0, 3.0, 1.5), Vector3(1.7, 0.9, 0.08), Color(0.93, 0.9, 0.82))
	for i in 5:
		_place(TREES[_random.randi() % TREES.size()], _random.randf_range(-14.0, 14.0),
				_random.randf_range(14.0, _layout.plot_depth - 2.0), 0.0, _random.randf_range(0.7, 1.1))
	for i in 14:
		_place(FLOWERS[_random.randi() % 3], _random.randf_range(-15.0, 15.0),
				_random.randf_range(2.0, 14.0), _random.randf() * TAU, _random.randf_range(0.5, 0.8))


func _slab(at: Vector3, size: Vector3, color: Color) -> void:
	_box(at, size, color)


func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	mesh.material = material
	part.mesh = mesh
	part.position = at
	add_child(part)
