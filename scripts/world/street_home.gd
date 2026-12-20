# A neighbour's house for a plot you have not filled yet: clapboard walls, a gabled roof, a porch,
# a garage and drive, and a picket fence. Modelled in code, a different one for each plot. Its front
# faces +z.
class_name StreetHome
extends Node3D

const WALLS: Array[Color] = [Color(0.93, 0.88, 0.74), Color(0.45, 0.6, 0.66),
		Color(0.76, 0.33, 0.24), Color(0.86, 0.68, 0.3), Color(0.55, 0.64, 0.46),
		Color(0.9, 0.91, 0.88), Color(0.36, 0.46, 0.6), Color(0.82, 0.6, 0.55)]
const ROOFS: Array[Color] = [Color(0.3, 0.22, 0.2), Color(0.23, 0.29, 0.33),
		Color(0.5, 0.21, 0.15), Color(0.27, 0.33, 0.25)]
const TRIM := Color(0.96, 0.94, 0.86)
const WOOD := Color(0.48, 0.3, 0.18)
const STONE := Color(0.56, 0.52, 0.47)
const DRIVE := Color(0.62, 0.59, 0.54)
const PANE := Color(0.2, 0.3, 0.38)
const LIT := Color(1.0, 0.76, 0.4)

## Shared by every house, so night lights every window at once.
static var _glass: StandardMaterial3D

## The foot of the front door, in the house's own space.
var door_at := Vector3.ZERO

var _door := Node3D.new()
# What a walker bumps into: middle and half size, in the house's own x and z.
var _solids: Array[Rect2] = []
var _tool: SurfaceTool
var _panes: SurfaceTool


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = PANE
		_glass.roughness = 0.15
		_glass.metallic = 0.3
		_glass.emission_enabled = true
		_glass.emission = LIT
		_glass.emission_energy_multiplier = 0.0
	return _glass


static func set_window_light(amount: float) -> void:
	glass().emission_energy_multiplier = amount * 1.6


## front is how far ahead of the house's middle the pavement starts.
func build(seed_number: int, front: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 977 + seed_number * 131
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_panes = SurfaceTool.new()
	_panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solids.clear()
	var wall: Color = WALLS[(seed_number * 3 + 1) % WALLS.size()]
	var roof: Color = ROOFS[(seed_number * 5 + 2) % ROOFS.size()]
	var wide := random.randf_range(8.5, 11.0)
	var deep := random.randf_range(7.0, 8.5)
	var storeys := 2 if random.randf() < 0.45 else 1
	var high := 2.9 * storeys + 0.3
	var side := 1.0 if seed_number % 2 == 0 else -1.0
	var shift := -side * 1.8
	_house(random, Vector3(shift, 0.0, 0.0), wide, deep, high, storeys, wall, roof)
	_porch(random, shift, wide, deep, roof, side)
	_garage(shift + side * (wide / 2.0 + 2.1), deep, wall, roof, front)
	_fence(front, shift - side * 0.0, side)
	_path(Vector2(shift, deep / 2.0 + 2.0), front)
	_commit(_tool, Flora.material())
	_commit(_panes, glass())
	_bushes(random, shift, wide, deep)


func open_door(open: bool) -> void:
	create_tween().tween_property(_door, ^"rotation:y", 1.7 if open else 0.0, 0.5)


## The ground the walls take, in the house's own x and z.
func footprints() -> Array[Rect2]:
	return _solids.duplicate()


## Puts the walls and fence in the way of a walker.
func add_solids(world: WalkWorld) -> void:
	for solid in _solids:
		var middle := solid.get_center()
		var at := to_global(Vector3(middle.x, 0.0, middle.y))
		var box := WalkWorld.Box.new()
		box.centre = Vector2(at.x, at.z)
		box.half = solid.size / 2.0
		box.turn = -global_rotation.y
		world.add_box(box)


func _house(random: RandomNumberGenerator, at: Vector3, wide: float, deep: float, high: float,
		storeys: int, wall: Color, roof: Color) -> void:
	_box(at + Vector3(0.0, 0.2, 0.0), Vector3(wide + 0.1, 0.5, deep + 0.1), STONE)
	_box(at + Vector3(0.0, high / 2.0 + 0.3, 0.0), Vector3(wide, high, deep), wall)
	# Shadow lines of the clapboards.
	var y := 0.75
	while y < high:
		_box(at + Vector3(0.0, y, 0.0), Vector3(wide + 0.03, 0.03, deep + 0.03), wall.darkened(0.22))
		y += 0.36
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(at + Vector3(x * wide / 2.0, high / 2.0 + 0.3, z * deep / 2.0),
					Vector3(0.18, high, 0.18), TRIM)
	_gable(at + Vector3(0.0, high + 0.3, 0.0), wide, deep, deep * random.randf_range(0.26, 0.36),
			wall, roof)
	# The chimney.
	_box(at + Vector3(wide * 0.28, high + 1.7, -deep * 0.18), Vector3(0.65, 2.6, 0.65),
			Color(0.6, 0.27, 0.2))
	_box(at + Vector3(wide * 0.28, high + 3.05, -deep * 0.18), Vector3(0.8, 0.14, 0.8), STONE)
	for storey in storeys:
		var sill := 1.85 + storey * 2.9
		for x: float in [-0.32, 0.32]:
			_window(at + Vector3(x * wide, sill, deep / 2.0), 0.0, 1.35, 1.3)
			_window(at + Vector3(x * wide, sill, -deep / 2.0), PI, 1.2, 1.2)
		for x: float in [-1.0, 1.0]:
			_window(at + Vector3(x * wide / 2.0, sill, 0.0), x * PI / 2.0, 1.1, 1.2)
		if storey == 1:
			_window(at + Vector3(0.0, sill, deep / 2.0), 0.0, 0.9, 1.2)
	# The front door.
	_box(at + Vector3(0.0, 1.45, deep / 2.0 + 0.04), Vector3(1.25, 2.4, 0.08), TRIM)
	door_at = at + Vector3(0.0, 0.3, deep / 2.0 + 0.1)
	# The dark of the hall, and the door before it on a hinge, so it can open.
	_box(at + Vector3(0.0, 1.4, deep / 2.0 + 0.085), Vector3(0.98, 2.18, 0.02), Color(0.07, 0.06, 0.06))
	_door.position = at + Vector3(-0.5, 1.4, deep / 2.0 + 0.125)
	var leaf := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(1.0, 2.2, 0.05)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = roof.lightened(0.15)
	slab.material = paint
	leaf.mesh = slab
	leaf.position.x = 0.5
	_door.add_child(leaf)
	add_child(_door)
	_solids.append(Rect2(at.x - wide / 2.0, at.z - deep / 2.0, wide, deep))


func _porch(random: RandomNumberGenerator, x: float, wide: float, deep: float, roof: Color,
		side: float) -> void:
	var full := random.randf() < 0.55
	var long := wide if full else 3.2
	var front := deep / 2.0 + 1.8
	_box(Vector3(x, 0.18, deep / 2.0 + 0.9), Vector3(long, 0.36, 1.8), WOOD.lightened(0.12))
	_box(Vector3(x, 0.08, front + 0.25), Vector3(1.6, 0.16, 0.5), STONE)
	var posts: Array[float] = [-long / 2.0 + 0.1, -0.85, 0.85, long / 2.0 - 0.1]
	for post in posts:
		_box(Vector3(x + post, 1.6, front - 0.1), Vector3(0.14, 2.5, 0.14), TRIM)
	for half: float in [-1.0, 1.0]:
		if long > 4.0:
			_box(Vector3(x + half * (long / 4.0 + 0.4), 1.05, front - 0.1),
					Vector3(long / 2.0 - 1.0, 0.08, 0.08), TRIM)
	# The porch roof leans out from the wall.
	var tilt := Basis(Vector3.RIGHT, 0.2)
	_box(Vector3(x, 3.0, deep / 2.0 + 0.95), Vector3(long + 0.4, 0.14, 2.2), roof, tilt)


func _garage(x: float, deep: float, wall: Color, roof: Color, front: float) -> void:
	var z := -0.4
	_box(Vector3(x, 1.45, z), Vector3(4.0, 2.7, deep - 1.4), wall.darkened(0.06))
	_gable(Vector3(x, 2.8, z), 4.0, deep - 1.4, 1.0, wall, roof)
	var face := z + (deep - 1.4) / 2.0
	_box(Vector3(x, 1.2, face + 0.04), Vector3(3.2, 2.3, 0.08), TRIM)
	for i in 3:
		_box(Vector3(x, 0.6 + i * 0.55, face + 0.09), Vector3(3.0, 0.03, 0.03), STONE)
	_box(Vector3(x, 0.03, (face + front) / 2.0), Vector3(3.4, 0.06, front - face), DRIVE)
	_solids.append(Rect2(x - 2.0, z - (deep - 1.4) / 2.0, 4.0, deep - 1.4))


# Pickets along the pavement, with gaps for the path and the drive.
func _fence(front: float, door: float, side: float) -> void:
	var x := -13.0
	var z := front - 0.3
	var drive := door + side * 7.0
	while x <= 13.0:
		if absf(x - door) > 0.9 and absf(x - drive) > 2.4:
			_box(Vector3(x, 0.48, z), Vector3(0.09, 0.95, 0.05), TRIM)
			_box(Vector3(x + 0.12, 0.7, z), Vector3(0.24, 0.06, 0.03), TRIM)
			_box(Vector3(x + 0.12, 0.3, z), Vector3(0.24, 0.06, 0.03), TRIM)
		x += 0.24


func _path(from: Vector2, front: float) -> void:
	_box(Vector3(from.x, 0.025, (from.y + front) / 2.0), Vector3(1.2, 0.05, front - from.y), DRIVE)


func _bushes(random: RandomNumberGenerator, x: float, wide: float, deep: float) -> void:
	var grove := Grove.new()
	for i in 6:
		var off := (i - 2.5) * wide / 6.0
		if absf(off) > 1.2:
			grove.plant(Grove.Kind.BUSH, random, Transform3D(
					Basis.from_scale(Vector3.ONE * random.randf_range(0.5, 0.8)),
					Vector3(x + off, 0.0, deep / 2.0 + 2.4)))
	for half: float in [-1.0, 1.0]:
		var kind := Grove.Kind.BIRCH if random.randf() < 0.4 else (Grove.Kind.TALL_PINE \
				if random.randf() < 0.5 else Grove.Kind.OAK)
		grove.plant(kind, random, Transform3D(Basis.IDENTITY,
				Vector3(half * 12.5, 0.0, -random.randf_range(5.0, 9.0))))
	grove.grow(self, 64.0)


func _window(at: Vector3, yaw: float, wide: float, tall: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_box(at + turn * Vector3(0.0, 0.0, 0.04), Vector3(wide + 0.16, tall + 0.16, 0.08), TRIM, turn)
	_box(at + turn * Vector3(0.0, 0.0, 0.09), Vector3(wide, tall, 0.03), PANE, turn, _panes)
	_box(at + turn * Vector3(0.0, 0.0, 0.11), Vector3(0.05, tall, 0.02), TRIM, turn)
	_box(at + turn * Vector3(0.0, 0.0, 0.11), Vector3(wide, 0.05, 0.02), TRIM, turn)
	_box(at + turn * Vector3(0.0, -tall / 2.0 - 0.1, 0.1), Vector3(wide + 0.3, 0.09, 0.2), TRIM, turn)


# The roof: two slopes with the ridge running along x, and the triangles under its ends.
func _gable(at: Vector3, wide: float, deep: float, rise: float, wall: Color, roof: Color) -> void:
	var run := deep / 2.0 + 0.45
	var long := wide / 2.0 + 0.4
	var drop := rise * 0.45 / (deep / 2.0)
	var ridge_a := at + Vector3(-long, rise, 0.0)
	var ridge_b := at + Vector3(long, rise, 0.0)
	for z: float in [-1.0, 1.0]:
		var eave_a := at + Vector3(-long, -drop, z * run)
		var eave_b := at + Vector3(long, -drop, z * run)
		var normal := Vector3(0.0, run, z * (rise + drop)).normalized()
		_quad([eave_a, eave_b, ridge_b, ridge_a], normal, roof)
		# Rows of shingles, and a pale board along the eave.
		for row in range(1, 6):
			var up := row / 6.0
			var lift := normal * 0.025
			_quad([eave_a.lerp(ridge_a, up) + lift, eave_b.lerp(ridge_b, up) + lift,
					eave_b.lerp(ridge_b, up + 0.03) + lift, eave_a.lerp(ridge_a, up + 0.03) + lift],
					normal, roof.darkened(0.3))
		_box((eave_a + eave_b) / 2.0, Vector3(long * 2.0, 0.14, 0.1), TRIM)
	for x: float in [-1.0, 1.0]:
		var end := at + Vector3(x * wide / 2.0, 0.0, 0.0)
		_triangle(end + Vector3(0.0, 0.0, -deep / 2.0), end + Vector3(0.0, 0.0, deep / 2.0),
				end + Vector3(0.0, rise, 0.0), Vector3(x, 0.0, 0.0), wall)


func _quad(points: Array, normal: Vector3, color: Color) -> void:
	_triangle(points[0], points[1], points[2], normal, color)
	_triangle(points[0], points[2], points[3], normal, color)


# A triangle wound to face along its normal.
func _triangle(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	var away := (b - a).cross(c - a).dot(normal) > 0.0
	for point: Vector3 in ([a, c, b] if away else [a, b, c]):
		_corner(_tool, point, normal, color)


func _box(middle: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY,
		tool: SurfaceTool = null) -> void:
	var into := _tool if tool == null else tool
	var half := size / 2.0
	for axis in 3:
		for sign_of: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = sign_of
			var one := Vector3.ZERO
			one[(axis + 1) % 3] = half[(axis + 1) % 3]
			var two := Vector3.ZERO
			two[(axis + 2) % 3] = half[(axis + 2) % 3]
			var face := normal * half[axis]
			var points := [face - one - two, face + one - two, face + one + two, face - one + two]
			# Wound so both faces of each pair look outward, which the window glass needs.
			for i: int in ([0, 2, 1, 0, 3, 2] if sign_of > 0.0 else [0, 1, 2, 0, 2, 3]):
				_corner(into, middle + turn * (points[i] as Vector3), turn * normal, color)


func _corner(tool: SurfaceTool, at: Vector3, normal: Vector3, color: Color) -> void:
	var linear := color.srgb_to_linear()
	linear.a = 0.0
	tool.set_color(linear)
	tool.set_normal(normal)
	tool.add_vertex(at)


func _commit(tool: SurfaceTool, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	add_child(node)
