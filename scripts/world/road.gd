# The road past your front garden: asphalt with its painted lines, kerbs and pavements, street
# lamps on the near verge, wooden poles strung with wires on the far one, and a rail fence.
class_name Road
extends Node3D

@export var asphalt := Color(0.23, 0.23, 0.26)
@export var pavement := Color(0.74, 0.7, 0.63)
@export var joint := Color(0.58, 0.54, 0.48)
@export var kerb := Color(0.85, 0.82, 0.75)
@export var centre_line := Color(0.96, 0.72, 0.18)
@export var edge_line := Color(0.92, 0.9, 0.84)
@export var wood := Color(0.34, 0.23, 0.15)
@export var iron := Color(0.11, 0.13, 0.14)
@export var lamp_glow := Color(1.0, 0.76, 0.42)
@export var lamp_spacing: float = 22.0
@export var pole_spacing: float = 19.0
## How far along the road the lamps also throw real light at night, and how strongly.
@export var lit_reach: float = 48.0
@export var lamp_energy: float = 3.0

## Where posts and poles stand, for a walker to bump into.
var posts: Array[Vector2] = []

var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _lights: Array[OmniLight3D] = []


func build(lot: LotSettings, layout: WorldLayout) -> void:
	for child in get_children():
		child.queue_free()
	posts.clear()
	_lights.clear()
	var middle := layout.road_middle(lot)
	var half := layout.road_width / 2.0
	var long := layout.road_reach * 2.0
	_box(Vector3(long, 0.1, layout.road_width), Vector3(0.0, -0.02, middle), asphalt)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(long, 0.012, 0.12), Vector3(0.0, 0.034, middle + side * 0.13), centre_line)
		_box(Vector3(long, 0.012, 0.11), Vector3(0.0, 0.034, middle + side * (half - 0.3)), edge_line)
		_box(Vector3(long, 0.14, 0.2), Vector3(0.0, 0.02, middle + side * (half + 0.1)), kerb)
		var walk := middle + side * (half + 0.2 + layout.pavement_width / 2.0)
		_box(Vector3(long, 0.1, layout.pavement_width), Vector3(0.0, 0.0, walk), pavement)
		var x := -90.0
		while x < 90.0:
			_box(Vector3(0.04, 0.012, layout.pavement_width), Vector3(x, 0.052, walk), joint)
			x += 1.8
	var out := half + layout.pavement_width + 0.7
	_lamps(layout, middle - out)
	_poles(layout, middle + out)


## Lamps burn at night and at sunset.
func _on_time_changed(_index: int, time: TimeOfDay) -> void:
	var lit := clampf(time.lamp_strength - 1.0, 0.0, 1.0)
	for light in _lights:
		light.light_energy = lamp_energy * lit
		light.visible = lit > 0.0
	if _materials.has(lamp_glow):
		_materials[lamp_glow].emission_energy_multiplier = 0.25 + 3.0 * lit


func _lamps(layout: WorldLayout, z: float) -> void:
	var x := -layout.road_reach / 2.0 + 7.0
	while x < layout.road_reach / 2.0:
		posts.append(Vector2(x, z))
		_cylinder(Vector3(x, 0.2, z), 0.17, 0.4, iron)
		_cylinder(Vector3(x, 2.2, z), 0.065, 4.4, iron)
		_box(Vector3(0.08, 0.08, 1.0), Vector3(x, 4.4, z + 0.45), iron)
		_cylinder(Vector3(x, 4.34, z + 0.9), 0.27, 0.12, iron)
		_box(Vector3(0.26, 0.2, 0.26), Vector3(x, 4.18, z + 0.9), lamp_glow)
		if absf(x) < lit_reach:
			var light := OmniLight3D.new()
			light.position = Vector3(x, 3.95, z + 0.9)
			light.omni_range = 11.0
			# A house can stand in reach of a lamp, and its walls have to stop the light.
			light.shadow_enabled = true
			light.light_color = lamp_glow
			light.light_energy = 0.0
			light.visible = false
			add_child(light)
			_lights.append(light)
		x += lamp_spacing
	var glow := _flat(lamp_glow)
	glow.emission_enabled = true
	glow.emission = lamp_glow
	glow.emission_energy_multiplier = 0.25


# Poles with two cross arms, and wires that sag from each to the next.
func _poles(layout: WorldLayout, z: float) -> void:
	var x := -layout.road_reach / 2.0
	var arms: Array[float] = [7.4, 6.8]
	var wires: Array = []
	var previous := INF
	while x < layout.road_reach / 2.0:
		posts.append(Vector2(x, z))
		_cylinder(Vector3(x, 3.9, z), 0.13, 7.8, wood, 0.09)
		for height in arms:
			_box(Vector3(0.1, 0.1, 1.5), Vector3(x, height, z), wood)
			for offset: float in [-0.62, -0.3, 0.3, 0.62]:
				_cylinder(Vector3(x, height + 0.1, z + offset), 0.035, 0.11, iron)
		if previous != INF:
			for height in arms:
				for offset: float in [-0.62, 0.62]:
					_sag(wires, Vector3(previous, height + 0.14, z + offset),
							Vector3(x, height + 0.14, z + offset))
		previous = x
		x += pole_spacing
	var wire := BoxMesh.new()
	wire.size = Vector3(1.0, 0.018, 0.018)
	wire.material = _flat(iron)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = wire
	many.instance_count = wires.size()
	for i in wires.size():
		many.set_instance_transform(i, wires[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


# Adds the short straight pieces of one hanging wire.
func _sag(into: Array, from: Vector3, to: Vector3) -> void:
	var last := from
	for i in range(1, 9):
		var share := i / 8.0
		var point := from.lerp(to, share)
		point.y -= 4.0 * share * (1.0 - share) * 0.45
		var span := point - last
		var basis := Basis(Vector3.BACK, atan2(span.y, span.x)) * Basis.from_scale(
				Vector3(span.length(), 1.0, 1.0))
		into.append(Transform3D(basis, (last + point) / 2.0))
		last = point


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _flat(color)
	var node := _mesh(mesh, at)
	if size.y < 0.2:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cylinder(at: Vector3, radius: float, height: float, color: Color, top := -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	mesh.material = _flat(color)
	_mesh(mesh, at)


func _mesh(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	return node


func _flat(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.92
		_materials[color] = material
	return _materials[color]
