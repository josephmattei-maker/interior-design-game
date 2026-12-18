# The public land of the neighborhood: meadow, road with kerbs and crossings, verges with blossom
# trees, pavements, lamp posts, a park at the near end, woods and far hills. Rebuilt whenever the
# street grows. What stands on the plots is Yard's job.
class_name Street
extends Node3D

const LEAF_SHADER := preload("res://assets/shaders/leaves.gdshader")

@export var ground: Material = preload("res://data/lot_ground_material.tres")
@export var asphalt := Color(0.2, 0.21, 0.23)
@export var pavement := Color(0.76, 0.73, 0.67)
@export var joint := Color(0.6, 0.57, 0.52)
@export var kerb := Color(0.86, 0.84, 0.8)
@export var line := Color(0.95, 0.9, 0.68)
@export var paint := Color(0.93, 0.93, 0.9)
@export var hill := Color(0.3, 0.47, 0.22)
@export var leaf_colors: Array[Color] = [
	Color(0.24, 0.42, 0.14), Color(0.34, 0.49, 0.16), Color(0.17, 0.34, 0.17)]
@export var flower_colors: Array[Color] = [
	Color(0.95, 0.93, 0.85), Color(0.95, 0.75, 0.2), Color(0.62, 0.45, 0.82), Color(0.93, 0.5, 0.55)]
## Meters between lamp posts and between dashes.
@export var lamp_spacing: float = 17.0
@export var dash_spacing: float = 5.0
## Grass kept around the ends of the street.
@export var margin: float = 600.0
## How far out past the plots the near woods go.
@export var wood_depth: float = 130.0
@export var wood_trees: int = 2200
## Length of the park before the first plot.
@export var park_length: float = 34.0

var _random := RandomNumberGenerator.new()
var _materials: Dictionary[Color, StandardMaterial3D] = {}


## Draws the street from the first plot to this length along x.
func build(layout: StreetLayout, length: float) -> void:
	for child in get_children():
		child.queue_free()
	_random.seed = 31
	var start := -layout.plot_width / 2.0
	var end := start + length
	var middle := (start + end) / 2.0
	var side_width := layout.road_width / 2.0 + layout.verge_width + layout.pavement_width
	_meadow(Vector3(middle, 0.0, 0.0), Vector2(length + 2.0 * margin, 2.0 * margin))
	_road(layout, start - park_length, end + 4.0)
	_lamps(layout, start - park_length, end)
	_street_trees(layout, start, end)
	_park(layout, start)
	_tufts(start, end, side_width, side_width + layout.plot_depth)
	_woods(start - park_length - 8.0, end + 8.0, side_width + layout.plot_depth + 3.0)
	_hills(middle)


func _meadow(at: Vector3, size: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = ground
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = at
	add_child(node)


func _road(layout: StreetLayout, from: float, to: float) -> void:
	var long := to - from
	var middle := (from + to) / 2.0
	var half := layout.road_width / 2.0
	_box(Vector3(long, 0.05, layout.road_width), Vector3(middle, 0.02, 0.0), asphalt)
	# A round turning place finishes each end.
	for x: float in [from, to]:
		_disc(x, half + 2.6, 0.035, kerb)
		_disc(x, half + 2.3, 0.05, asphalt)
	var walk := half + layout.verge_width + layout.pavement_width / 2.0
	for side: float in [-1.0, 1.0]:
		_box(Vector3(long, 0.13, 0.25), Vector3(middle, 0.065, (half + 0.12) * side), kerb)
		_box(Vector3(long, 0.1, layout.pavement_width), Vector3(middle, 0.05, walk * side), pavement)
		var x := from
		while x < to:
			_box(Vector3(0.05, 0.012, layout.pavement_width), Vector3(x, 0.102, walk * side), joint)
			x += 1.6
	var dash := from + 4.0
	var index := 0
	while dash < to - 4.0:
		if index % 7 == 3:
			for stripe in 7:
				_box(Vector3(2.6, 0.012, 0.55),
						Vector3(dash, 0.052, -half + 0.85 + stripe * (layout.road_width - 1.7) / 6.0), paint)
		else:
			_box(Vector3(dash_spacing / 2.0, 0.012, 0.18), Vector3(dash, 0.052, 0.0), line)
		dash += dash_spacing
		index += 1


func _lamps(layout: StreetLayout, from: float, to: float) -> void:
	var out := layout.road_width / 2.0 + layout.verge_width - 0.4
	var x := from + lamp_spacing / 2.0
	var side := 1.0
	while x < to:
		var z := out * side
		var dark := Color(0.09, 0.11, 0.12)
		_cylinder(Vector3(x, 0.15, z), 0.2, 0.3, dark)
		_cylinder(Vector3(x, 2.3, z), 0.07, 4.6, dark)
		_box(Vector3(0.09, 0.09, 1.1), Vector3(x, 4.55, z - 0.5 * side), dark)
		_cylinder(Vector3(x, 4.45, z - 1.0 * side), 0.28, 0.14, dark)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.9, 0.65)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.82, 0.45)
		glow.emission_energy_multiplier = 2.2
		var globe := SphereMesh.new()
		globe.radius = 0.2
		globe.height = 0.3
		globe.material = glow
		_mesh(globe, Vector3(x, 4.32, z - 1.0 * side))
		side = -side
		x += lamp_spacing


# Blossom trees down both verges, with a clump of flowers between them.
func _street_trees(layout: StreetLayout, from: float, to: float) -> void:
	var out := layout.road_width / 2.0 + layout.verge_width / 2.0
	for side: float in [-1.0, 1.0]:
		var x := from + 4.0
		var index := 0
		while x < to:
			Yard.prop(self, &"blossom_tree_small" if index % 4 < 2 else &"tree_small",
					Vector3(x, 0.0, out * side), 0.0, 1.15)
			Yard.prop(self, [&"lavender", &"hydrangea"][index % 2], Vector3(x + 4.25, 0.0, out * side), 0.0, 0.7)
			x += 8.5
			index += 1


# A small park where the street begins: a fountain ringed by paths, benches, flowers and a gazebo.
func _park(layout: StreetLayout, start: float) -> void:
	var deep := layout.road_width / 2.0 + layout.verge_width + layout.pavement_width
	for side: float in [-1.0, 1.0]:
		var centre := Vector3(start - park_length / 2.0, 0.0, side * (deep + 14.0))
		_disc(centre.x, 6.5, 0.03, pavement, centre.z)
		_disc(centre.x, 4.6, 0.045, Color(0.33, 0.5, 0.22), centre.z)
		_box(Vector3(2.2, 0.04, 14.0 - 6.0), Vector3(centre.x, 0.02, side * (deep + 4.0)), pavement)
		var middle: StringName = &"fountain" if side < 0.0 else &"gazebo"
		Yard.prop(self, middle, centre, 0.0 if side < 0.0 else PI, 1.6)
		for i in 4:
			var a := TAU * i / 4.0 + PI / 4.0
			var round := Vector3(cos(a), 0.0, sin(a))
			Yard.prop(self, &"bench", centre + round * 5.7, atan2(-round.x, -round.z), 1.2)
		for i in 26:
			var a := TAU * i / 26.0
			Yard.prop(self, Yard.FLOWERS[i % 3], centre + Vector3(cos(a), 0.0, sin(a)) * 3.9, a, 0.75)
		for i in 9:
			var a := TAU * i / 9.0 + 0.3
			var at := centre + Vector3(cos(a), 0.0, sin(a)) * _random.randf_range(10.0, 13.0)
			if absf(at.z) > deep + 2.0 and at.x < start - 2.0:
				Yard.prop(self, Yard.TREES[_random.randi() % Yard.TREES.size()], at, 0.0, 1.1)


func _tufts(from: float, to: float, near: float, far: float) -> void:
	var blade := Foliage.tuft(_random, 0.12, 7)
	var places: Array = []
	for i in 26000:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(_random.randf_range(from, to), 0.0, side * _random.randf_range(near + 0.2, far + 6.0))
		places.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU), at))
	_many(blade, _leafy(Color(0.36, 0.53, 0.18), 0.0), places, false)
	for color in flower_colors:
		var spots: Array = []
		for i in 260:
			var side := -1.0 if i % 2 == 0 else 1.0
			var at := Vector3(_random.randf_range(from, to), 0.14, side * _random.randf_range(near + 1.0, far + 8.0))
			spots.append(Transform3D(Basis.from_scale(Vector3.ONE * _random.randf_range(0.6, 1.2)), at))
		var petals := StandardMaterial3D.new()
		petals.albedo_color = color
		petals.cull_mode = BaseMaterial3D.CULL_DISABLED
		_many(Foliage.ball(_random, 0.09, 10, 0.035), petals, spots, false)


# Thick woods behind both rows and past both ends.
func _woods(from: float, to: float, behind: float) -> void:
	var crowns: Array[Array] = [[], [], []]
	var trunks: Array = []
	for i in wood_trees:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := _random.randf_range(from - wood_depth, to + wood_depth)
		var out := _random.randf_range(0.0, wood_depth)
		var z := side * (behind + out)
		if x < from or x > to:
			# Past the ends the woods close across the street too.
			z = side * _random.randf_range(8.0 if x < from - 14.0 or x > to + 8.0 else behind, behind + wood_depth)
		var size := _random.randf_range(0.8, 1.7)
		var basis := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		trunks.append(Transform3D(basis, Vector3(x, 1.3 * size, z)))
		crowns[_random.randi() % 3].append(Transform3D(basis, Vector3(x, 3.5 * size, z)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.3
	trunk.height = 2.6
	_many(trunk, _flat(Color(0.3, 0.22, 0.16)), trunks, true)
	var leaves := Foliage.ball(_random, 1.9, 420, 0.22)
	for i in 3:
		_many(leaves, _leafy(leaf_colors[i], 0.06), crowns[i], true)


func _hills(middle: float) -> void:
	for i in 22:
		var side := -1.0 if i % 2 == 0 else 1.0
		var dome := SphereMesh.new()
		dome.radius = 1.0
		dome.height = 2.0
		dome.material = _flat(hill.darkened(_random.randf_range(0.0, 0.2)))
		var node := _mesh(dome, Vector3(middle + _random.randf_range(-420.0, 420.0), -4.0,
				side * _random.randf_range(230.0, 360.0)))
		node.scale = Vector3(_random.randf_range(60.0, 130.0), _random.randf_range(16.0, 40.0),
				_random.randf_range(40.0, 70.0))


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _flat(color)
	_mesh(mesh, at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _disc(x: float, radius: float, height: float, color: Color, z := 0.0) -> void:
	_cylinder(Vector3(x, height / 2.0, z), radius, height, color)


func _cylinder(at: Vector3, radius: float, height: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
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
		material.roughness = 0.95
		_materials[color] = material
	return _materials[color]


func _leafy(color: Color, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAF_SHADER
	material.set_shader_parameter(&"leaf_color", color)
	material.set_shader_parameter(&"sway", sway)
	return material


func _many(mesh: Mesh, material: Material, places: Array, shadows: bool) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
