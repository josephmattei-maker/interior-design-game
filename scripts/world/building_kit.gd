# Models the town's buildings in code, each once: shops, brick blocks, stone towers, the town hall
# and the filling station. Houses are StreetHome's. Every front faces +z.
class_name BuildingKit
extends RefCounted

const TRIM := Color(0.93, 0.9, 0.82)
const DARK := Color(0.2, 0.19, 0.2)
const STONE := Color(0.62, 0.58, 0.52)
const PAVING := Color(0.66, 0.6, 0.54)
const BRICK := Color(0.62, 0.31, 0.22)
const SHOP_WALLS: Array[Color] = [Color(0.9, 0.9, 0.86), Color(0.45, 0.66, 0.46),
		Color(0.86, 0.55, 0.3), Color(0.4, 0.55, 0.68), Color(0.85, 0.75, 0.5),
		Color(0.7, 0.36, 0.34)]
const AWNINGS: Array[Color] = [Color(0.75, 0.2, 0.18), Color(0.18, 0.42, 0.3),
		Color(0.2, 0.3, 0.55), Color(0.85, 0.55, 0.12), Color(0.45, 0.25, 0.42),
		Color(0.16, 0.45, 0.5)]
const NAMES: Array[String] = ["Crumb & Kettle", "Fern Books", "Copper Spoon", "Bluebird Cycles",
		"Marigold Market", "Pinewood Pharmacy"]

## One model: its walls, its windows, what stops a walker (in its own x and z), how tall it is,
## its main colour (for the far stand-in) and any lettering as [text, position, height].
class Model extends RefCounted:
	var body: ArrayMesh
	var panes: ArrayMesh
	var solids: Array[Rect2] = []
	var block := Vector3.ONE
	var block_at := Vector3.ZERO
	var color := Color.WHITE
	var signs: Array = []

var _tool: SurfaceTool
var _panes: SurfaceTool


## size is the ground the lot takes: across the front, and back from it.
func make(kind: TownPlan.Kind, number: int, size: Vector2) -> Model:
	if kind == TownPlan.Kind.HOUSE:
		return _house(number, size)
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_panes = SurfaceTool.new()
	_panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var model := Model.new()
	_box(Vector3(0.0, 0.03, 0.0), Vector3(size.x, 0.06, size.y), PAVING)
	match kind:
		TownPlan.Kind.SHOP:
			_shop(model, number, size)
		TownPlan.Kind.BRICK:
			_block(model, size, [BRICK, BRICK.darkened(0.2), BRICK.lightened(0.18)][number],
					3 + number % 2)
		TownPlan.Kind.TOWER:
			_block(model, size, [STONE.lightened(0.2), STONE][number], 6 + number * 2)
		TownPlan.Kind.HALL:
			_hall(model, size)
		TownPlan.Kind.GAS:
			_gas(model, size)
	model.body = _tool.commit()
	model.panes = _panes.commit()
	return model


func _house(number: int, size: Vector2) -> Model:
	var home := StreetHome.new()
	home.build(number + 20, size.y / 2.0)
	var model := Model.new()
	var meshes := home.find_children("*", "MeshInstance3D", false, false)
	model.body = (meshes[0] as MeshInstance3D).mesh
	model.panes = (meshes[1] as MeshInstance3D).mesh
	model.solids = home.footprints()
	var main: Rect2 = model.solids[0]
	# No taller than one storey's walls, so it never hides what shows over a low roof.
	model.block = Vector3(main.size.x, 3.4, main.size.y)
	model.block_at = Vector3(main.get_center().x, 1.7, main.get_center().y)
	model.color = StreetHome.WALLS[((number + 20) * 3 + 1) % StreetHome.WALLS.size()]
	home.free()
	return model


func _shell(model: Model, middle: Vector3, size: Vector3, color: Color) -> void:
	_box(middle, size, color)
	model.solids.append(Rect2(middle.x - size.x / 2.0, middle.z - size.z / 2.0, size.x, size.z))
	if size.x * size.y * size.z > model.block.x * model.block.y * model.block.z:
		model.block = size
		model.block_at = middle
		model.color = color


# Two floors: a shopfront with an awning and a sign, and rooms over it.
func _shop(model: Model, number: int, size: Vector2) -> void:
	var wide := size.x - 0.8
	var deep := size.y - 2.0
	var high := 7.2 if number % 2 == 0 else 6.2
	var z := -0.8
	var front := z + deep / 2.0
	var wall := SHOP_WALLS[number]
	_shell(model, Vector3(0.0, high / 2.0, z), Vector3(wide, high, deep), wall)
	_box(Vector3(0.0, high + 0.2, z), Vector3(wide + 0.4, 0.4, deep + 0.4), wall.darkened(0.35))
	_box(Vector3(0.0, 3.5, front + 0.06), Vector3(wide + 0.1, 0.25, 0.12), TRIM)
	_window(Vector3(-wide * 0.24, 1.55, front), 0.0, wide * 0.42, 2.3)
	_window(Vector3(wide * 0.3, 1.55, front), 0.0, wide * 0.28, 2.3)
	_box(Vector3(wide * 0.04, 1.2, front + 0.06), Vector3(1.2, 2.4, 0.08), DARK)
	# The striped awning.
	var tilt := Basis(Vector3.RIGHT, 0.35)
	var stripes := int(wide / 0.7)
	for i in stripes:
		_box(Vector3((i + 0.5 - stripes / 2.0) * 0.7, 3.0, front + 0.7), Vector3(0.7, 0.08, 1.5),
				AWNINGS[number] if i % 2 == 0 else TRIM, tilt)
	_box(Vector3(0.0, 3.95, front + 0.1), Vector3(wide * 0.7, 0.75, 0.14), AWNINGS[number])
	model.signs.append([NAMES[number], Vector3(0.0, 3.95, front + 0.2), 0.45])
	for x: float in [-0.3, 0.0, 0.3]:
		_window(Vector3(x * wide, 5.3, front), 0.0, 1.3, 1.5)
		_window(Vector3(x * wide, 5.3, z - deep / 2.0), PI, 1.3, 1.5)
	for x: float in [-1.0, 1.0]:
		_window(Vector3(x * wide / 2.0, 5.3, z), x * PI / 2.0, 1.3, 1.5)


# A block of floors with rows of windows and a flat roof.
func _block(model: Model, size: Vector2, wall: Color, floors: int) -> void:
	var wide := size.x - 1.6
	var deep := size.y - 2.0
	var high := floors * 3.2 + 0.6
	_shell(model, Vector3(0.0, high / 2.0, 0.0), Vector3(wide, high, deep), wall)
	_box(Vector3(0.0, high + 0.25, 0.0), Vector3(wide + 0.6, 0.5, deep + 0.6), TRIM.darkened(0.12))
	_box(Vector3(wide * 0.2, high + 1.0, -deep * 0.2), Vector3(2.4, 1.1, 2.0), STONE.darkened(0.2))
	_box(Vector3(0.0, 3.4, 0.0), Vector3(wide + 0.25, 0.3, deep + 0.25), TRIM)
	var across := int(wide / 2.6)
	var along := int(deep / 3.0)
	for storey in floors:
		var y := 1.9 + storey * 3.2
		for i in across:
			var x := (i + 0.5) * wide / across - wide / 2.0
			# The door takes the place of the middle window.
			if storey > 0 or absf(x) > 1.6:
				_window(Vector3(x, y, deep / 2.0), 0.0, 1.35, 1.7)
			_window(Vector3(x, y, -deep / 2.0), PI, 1.35, 1.7)
		for i in along:
			var z := (i + 0.5) * deep / along - deep / 2.0
			for side: float in [-1.0, 1.0]:
				_window(Vector3(side * wide / 2.0, y, z), side * PI / 2.0, 1.35, 1.7)
	_box(Vector3(0.0, 1.4, deep / 2.0 + 0.08), Vector3(2.2, 2.7, 0.12), DARK)
	_box(Vector3(0.0, 2.95, deep / 2.0 + 0.4), Vector3(3.2, 0.18, 0.9), TRIM)


# The town hall: brick with a stone portico, and a fountain in front.
func _hall(model: Model, size: Vector2) -> void:
	var z := -4.0
	_shell(model, Vector3(0.0, 4.4, z), Vector3(22.0, 8.8, 11.0), BRICK.lightened(0.1))
	_box(Vector3(0.0, 9.0, z), Vector3(23.0, 0.5, 12.0), TRIM)
	_gable(Vector3(0.0, 9.2, z), 22.6, 11.6, 2.8, DARK.lightened(0.08))
	var front := z + 5.5
	for step in 3:
		_box(Vector3(0.0, 0.1 + step * 0.2, front + 2.6 - step * 0.45),
				Vector3(9.0, 0.2, 1.6), STONE.lightened(0.2))
	for i in 4:
		_box(Vector3(-3.6 + i * 2.4, 3.8, front + 1.2), Vector3(0.55, 6.4, 0.55), TRIM)
	model.solids.append(Rect2(-4.0, front, 8.0, 1.6))
	_box(Vector3(0.0, 7.4, front + 0.9), Vector3(9.2, 0.8, 2.0), TRIM)
	_gable(Vector3(0.0, 7.8, front + 0.9), 9.0, 2.2, 1.4, TRIM.darkened(0.08))
	_box(Vector3(0.0, 2.0, front + 0.08), Vector3(2.0, 2.9, 0.1), DARK)
	for x: float in [-9.0, -6.6, -2.4, 2.4, 6.6, 9.0]:
		for y: float in [2.4, 6.2]:
			_window(Vector3(x, y, front), 0.0, 1.3, 2.0)
	model.signs.append(["TOWN HALL", Vector3(0.0, 7.4, front + 1.95), 0.55])
	# The fountain.
	var at := Vector3(0.0, 0.0, size.y / 2.0 - 4.0)
	for turn in 4:
		_box(at + Vector3(0.0, 0.3, 0.0), Vector3(3.6, 0.6, 1.5), STONE,
				Basis(Vector3.UP, turn * PI / 4.0))
	_box(at + Vector3(0.0, 0.62, 0.0), Vector3(2.4, 0.06, 2.4), Color(0.35, 0.62, 0.72))
	_box(at + Vector3(0.0, 1.2, 0.0), Vector3(0.45, 1.3, 0.45), STONE.lightened(0.2))
	_box(at + Vector3(0.0, 1.9, 0.0), Vector3(1.3, 0.22, 1.3), STONE.lightened(0.2))
	model.solids.append(Rect2(at.x - 1.8, at.z - 1.8, 3.6, 3.6))


func _gas(model: Model, size: Vector2) -> void:
	_box(Vector3(0.0, 0.08, 0.0), Vector3(size.x - 0.5, 0.05, size.y - 0.5), DARK.lightened(0.25))
	_shell(model, Vector3(0.0, 1.9, -6.0), Vector3(13.0, 3.8, 6.0), TRIM)
	_box(Vector3(0.0, 3.95, -6.0), Vector3(13.4, 0.5, 6.4), AWNINGS[0])
	_window(Vector3(-3.0, 1.6, -3.0), 0.0, 4.5, 2.2)
	_window(Vector3(3.6, 1.6, -3.0), 0.0, 3.0, 2.2)
	_box(Vector3(0.6, 1.25, -2.94), Vector3(1.2, 2.4, 0.08), DARK)
	# The canopy over the pumps.
	_box(Vector3(0.0, 4.3, 3.0), Vector3(14.0, 0.45, 7.0), TRIM)
	_box(Vector3(0.0, 4.3, 3.0), Vector3(14.2, 0.22, 7.2), AWNINGS[3])
	for x: float in [-4.0, 4.0]:
		_box(Vector3(x, 2.1, 3.0), Vector3(0.35, 4.2, 0.35), STONE)
		_box(Vector3(x, 0.2, 3.0), Vector3(1.0, 0.3, 2.8), STONE)
		for z: float in [2.1, 3.9]:
			_box(Vector3(x, 1.0, z), Vector3(0.6, 1.4, 0.45), AWNINGS[0])
		model.solids.append(Rect2(x - 0.5, 1.6, 1.0, 2.8))
	_box(Vector3(size.x / 2.0 - 1.2, 2.8, size.y / 2.0 - 1.2), Vector3(0.3, 5.6, 0.3), STONE)
	_box(Vector3(size.x / 2.0 - 1.2, 5.6, size.y / 2.0 - 1.2), Vector3(2.4, 1.4, 0.35), AWNINGS[2])
	model.signs.append(["FUEL", Vector3(size.x / 2.0 - 1.2, 5.6, size.y / 2.0 - 1.0), 0.8])
	model.signs.append(["Sunrise Stop", Vector3(0.0, 3.95, -2.75), 0.45])


func _window(at: Vector3, yaw: float, wide: float, tall: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_box(at + turn * Vector3(0.0, 0.0, 0.03), Vector3(wide + 0.18, tall + 0.18, 0.06), TRIM, turn)
	_box(at + turn * Vector3(0.0, 0.0, 0.07), Vector3(wide, tall, 0.03), StreetHome.PANE, turn,
			_panes)
	_box(at + turn * Vector3(0.0, 0.0, 0.09), Vector3(0.06, tall, 0.02), TRIM, turn)


# A pitched roof with the ridge along x, its gable ends filled.
func _gable(at: Vector3, wide: float, deep: float, rise: float, color: Color) -> void:
	var half := Vector2(wide, deep) / 2.0
	var ridge_a := at + Vector3(-half.x, rise, 0.0)
	var ridge_b := at + Vector3(half.x, rise, 0.0)
	for z: float in [-1.0, 1.0]:
		var eave_a := at + Vector3(-half.x, 0.0, z * half.y)
		var eave_b := at + Vector3(half.x, 0.0, z * half.y)
		var normal := Vector3(0.0, half.y, z * rise).normalized()
		_triangle(eave_a, eave_b, ridge_b, normal, color)
		_triangle(eave_a, ridge_b, ridge_a, normal, color)
	for x: float in [-1.0, 1.0]:
		var end := at + Vector3(x * half.x, 0.0, 0.0)
		_triangle(end + Vector3(0.0, 0.0, -half.y), end + Vector3(0.0, 0.0, half.y),
				end + Vector3(0.0, rise, 0.0), Vector3(x, 0.0, 0.0), color.lightened(0.15))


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
