# The four shops across the road from home and the garage post by your own front edge: built here
# from plain shapes, with something on show in each. You walk in and use the counter.
class_name Shops
extends Node3D

const FURNITURE := &"furniture"
const DEALER := &"dealer"
const PAINT := &"paint"
const TUNING := &"tuning"
const GARAGE := &"garage"
const NAMES: Dictionary[StringName, String] = {FURNITURE: "Furniture", DEALER: "Vehicles",
		PAINT: "Paint shop", TUNING: "Tuning", GARAGE: "Garage"}
## The order they stand in along the road, matching WorldLayout.shop_places.
const ORDER: Array[StringName] = [DEALER, FURNITURE, PAINT, TUNING]
const BICYCLE := preload("res://assets/models/vehicles/bicycle.glb")
const HATCHBACK := preload("res://assets/models/vehicles/hatchback.glb")
const DIRTBIKE := preload("res://assets/models/vehicles/dirtbike.glb")
const SPORTBIKE := preload("res://assets/models/vehicles/sportbike.glb")
## How near a counter or the garage post you must be.
const REACH := 1.9
const HEIGHT := 3.4
const WALL := 0.2
const TRIMS: Dictionary[StringName, Color] = {FURNITURE: Color(0.63, 0.32, 0.2),
		DEALER: Color(0.2, 0.4, 0.62), PAINT: Color(0.55, 0.25, 0.5), TUNING: Color(0.25, 0.45, 0.3),
		GARAGE: Color(0.3, 0.33, 0.38)}

# Where each can be used from, on this node's own axes.
var _counters: Dictionary[StringName, Vector2] = {}
# [centre, half] of everything solid.
var _solids: Array[Array] = []
var _materials: Dictionary[Color, StandardMaterial3D] = {}


func build(layout: WorldLayout, lot: LotSettings) -> void:
	for i in ORDER.size():
		_shop(ORDER[i], layout.shop_lot(lot, i))
	_garage_post(layout.garage_spot(lot))


## The shop whose counter someone at this spot of the world can use, or empty.
func near(spot: Vector2) -> StringName:
	var here := global_transform.affine_inverse() * Vector3(spot.x, 0.0, spot.y)
	for id: StringName in _counters:
		if _counters[id].distance_to(Vector2(here.x, here.z)) < REACH:
			return id
	return &""


func add_solids(world: WalkWorld) -> void:
	for solid in _solids:
		var box := WalkWorld.Box.new()
		box.centre = solid[0]
		box.half = solid[1]
		world.add_box(box)


# area is the ground it stands on; its open front is the edge nearest the road (low z).
func _shop(id: StringName, area: Rect2) -> void:
	var middle := area.get_center()
	var front := area.position.y
	var back := area.end.y
	var wall := Color(0.86, 0.83, 0.76)
	var trim := TRIMS[id]
	_box(Vector3(area.size.x, 0.04, area.size.y), Vector3(middle.x, 0.02, middle.y),
			Color(0.42, 0.33, 0.25))
	_wall(Vector2(middle.x, back - WALL / 2.0), Vector2(area.size.x, WALL), HEIGHT, wall)
	for side: float in [-1.0, 1.0]:
		var x := middle.x + side * (area.size.x - WALL) / 2.0
		_wall(Vector2(x, middle.y), Vector2(WALL, area.size.y - WALL * 2.0), HEIGHT, wall)
		# A short piece of front wall either side of the way in.
		_wall(Vector2(middle.x + side * (area.size.x - 1.2) / 2.0, front + WALL / 2.0),
				Vector2(1.2, WALL), HEIGHT, trim)
	_box(Vector3(area.size.x + 0.5, 0.25, area.size.y + 0.5),
			Vector3(middle.x, HEIGHT + 0.12, middle.y), trim)
	_box(Vector3(area.size.x, 0.7, WALL), Vector3(middle.x, HEIGHT - 0.35, front + WALL / 2.0), trim)
	var sign := _sign(NAMES[id], Vector3(middle.x, HEIGHT - 0.35, front - 0.02))
	sign.rotation.y = PI
	_sign(NAMES[id], Vector3(middle.x, 2.0, back - WALL - 0.02)).rotation.y = PI
	var counter := Vector2(middle.x, back - 1.8)
	_wall(counter, Vector2(2.2, 0.6), 1.0, trim)
	_counters[id] = counter + Vector2(0.0, -1.0)
	var light := OmniLight3D.new()
	light.position = Vector3(middle.x, HEIGHT - 0.5, middle.y)
	light.omni_range = 7.0
	light.light_energy = 0.7
	light.light_color = Color(1.0, 0.9, 0.75)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 40.0
	add_child(light)
	_stock(id, area)


func _stock(id: StringName, area: Rect2) -> void:
	var left := area.position.x + 1.4
	var right := area.end.x - 1.4
	var near := area.position.y + 2.0
	var far := area.position.y + 4.6
	match id:
		FURNITURE:
			for entry: Array in [[&"armchair", left, near], [&"floor_lamp", right, near],
					[&"bookshelf", left, far], [&"bed_single", right, far]]:
				_item(entry[0], Vector2(entry[1], entry[2]))
		DEALER:
			_bicycle(Vector2(right, near + 0.6))
			var dirt := DIRTBIKE.instantiate() as Node3D
			dirt.position = Vector3(right, 0.04, far + 0.6)
			dirt.rotation.y = PI / 2.0
			add_child(dirt)
			_solid(Vector2(right, far + 0.6), Vector2(2.1, 0.7))
			var sport := SPORTBIKE.instantiate() as Node3D
			sport.position = Vector3(left, 0.04, far + 2.0)
			sport.rotation.y = PI / 2.0
			add_child(sport)
			_solid(Vector2(left, far + 2.0), Vector2(2.1, 0.7))
			var car := HATCHBACK.instantiate() as Node3D
			car.position = Vector3(left + 0.1, 0.04, near + 1.3)
			car.rotation.y = PI
			add_child(car)
			_solid(Vector2(left + 0.1, near + 1.3), Vector2(1.7, 3.9))
		PAINT:
			var colours: Array[Color] = [Color(0.8, 0.1, 0.1), Color(0.95, 0.7, 0.1),
					Color(0.1, 0.55, 0.3), Color(0.1, 0.35, 0.8), Color(0.5, 0.2, 0.6)]
			for i in colours.size():
				for x: float in [left - 0.6, right + 0.6]:
					_box(Vector3(0.36, 0.4, 0.36), Vector3(x, 0.24, near + i * 0.55), colours[i])
			_solid(Vector2(left - 0.6, near + 1.1), Vector2(0.4, 2.6))
			_solid(Vector2(right + 0.6, near + 1.1), Vector2(0.4, 2.6))
		TUNING:
			_wall(Vector2(left - 0.4, far), Vector2(0.8, 2.4), 0.9, Color(0.35, 0.37, 0.4))
			for i in 4:
				_box(Vector3(0.7, 0.22, 0.7), Vector3(right + 0.3, 0.15 + i * 0.24, near),
						Color(0.07, 0.07, 0.08))
			_solid(Vector2(right + 0.3, near), Vector2(0.75, 0.75))
			_bicycle(Vector2(right - 0.2, far))


func _item(id: StringName, at: Vector2) -> void:
	var item := Catalog.get_item(id)
	if item == null:
		return
	var model := item.instance(at)
	model.position = Vector3(at.x, 0.04, at.y)
	model.rotation.y = PI
	add_child(model)
	_solid(at, Vector2(item.size.x, item.size.z))


func _bicycle(at: Vector2) -> void:
	var model := BICYCLE.instantiate() as Node3D
	model.position = Vector3(at.x, 0.04, at.y)
	model.rotation.y = PI / 2.0
	add_child(model)
	_solid(at, Vector2(1.8, 0.6))


func _garage_post(at: Vector2) -> void:
	_wall(at, Vector2(0.18, 0.18), 1.5, TRIMS[GARAGE])
	_box(Vector3(1.0, 0.36, 0.08), Vector3(at.x, 1.68, at.y), TRIMS[GARAGE])
	var sign := _sign(NAMES[GARAGE], Vector3(at.x, 1.68, at.y + 0.06))
	sign.pixel_size = 0.0018
	var other := _sign(NAMES[GARAGE], Vector3(at.x, 1.68, at.y - 0.06))
	other.pixel_size = 0.0018
	other.rotation.y = PI
	_counters[GARAGE] = at


func _sign(text: String, at: Vector3) -> Label3D:
	var sign := Label3D.new()
	sign.text = text
	sign.position = at
	sign.font_size = 96
	sign.outline_size = 16
	sign.pixel_size = 0.005
	sign.double_sided = false
	add_child(sign)
	return sign


# A box that is also in the way.
func _wall(at: Vector2, size: Vector2, height: float, colour: Color) -> void:
	_box(Vector3(size.x, height, size.y), Vector3(at.x, height / 2.0, at.y), colour)
	_solid(at, size)


func _solid(at: Vector2, size: Vector2) -> void:
	_solids.append([at, size / 2.0])


func _box(size: Vector3, at: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	if not _materials.has(colour):
		var material := StandardMaterial3D.new()
		material.albedo_color = colour
		material.roughness = 0.9
		_materials[colour] = material
	mesh.material = _materials[colour]
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
