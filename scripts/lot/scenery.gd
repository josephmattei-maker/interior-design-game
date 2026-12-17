# The land around the lot: more grass, grass tufts, flowers, bushes and trees.
extends Node3D

const LEAF_SHADER := preload("res://assets/shaders/leaves.gdshader")

@export var lot: LotSettings
@export var grass: Material
## How far the grass carries on past the lot, in meters.
@export var reach: float = 120.0
@export var tree_count: int = 130
## Plainer trees past the near ones, out to where the grass ends, so the woods never stop.
@export var far_tree_count: int = 650
@export var bush_count: int = 160
@export var tuft_count: int = 26000
@export var flower_count: int = 900
## The same seed always plants the same garden.
@export var planting_seed: int = 7
@export var trunk_color := Color(0.3, 0.22, 0.16)
@export var leaf_colors: Array[Color] = [
	Color(0.24, 0.42, 0.14), Color(0.34, 0.49, 0.16), Color(0.17, 0.34, 0.17)]
@export var tuft_color := Color(0.34, 0.5, 0.17)
@export var flower_colors: Array[Color] = [
	Color(0.95, 0.93, 0.85), Color(0.95, 0.75, 0.2), Color(0.62, 0.45, 0.82)]

var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = planting_seed
	_add_grass()
	_add_tufts()
	_add_flowers()
	_add_trees()
	_add_bushes()


func _add_grass() -> void:
	var plane := PlaneMesh.new()
	plane.size = lot.size_m() + Vector2.ONE * reach * 2.0
	plane.material = grass
	var node := MeshInstance3D.new()
	node.mesh = plane
	# Just under the lot, so the two never flicker.
	node.position.y = -0.03
	add_child(node)


## Short grass all over. It stays below the top of a house floor.
func _add_tufts() -> void:
	var half := lot.size_m() / 2.0 + Vector2.ONE * 12.0
	var places: Array = []
	for i in tuft_count:
		var at := Vector3(_random.randf_range(-half.x, half.x), 0.0,
				_random.randf_range(-half.y, half.y))
		var basis := Basis(Vector3.UP, _random.randf_range(0.0, TAU))
		places.append(Transform3D(basis, at))
	_add_many(Foliage.tuft(_random, 0.085, 7), _leafy(tuft_color, 0.0), places, false)


func _add_flowers() -> void:
	for color in flower_colors:
		var places: Array = []
		for i in floori(float(flower_count) / flower_colors.size()):
			var scale := _random.randf_range(0.6, 1.2)
			places.append(Transform3D(Basis.from_scale(Vector3.ONE * scale),
					_spot(0.8, 10.0) + Vector3(0.0, 0.12, 0.0)))
		_add_many(Foliage.ball(_random, 0.09, 10, 0.035), _plain(color, true), places, false)


func _add_trees() -> void:
	var trunks: Array = []
	var crowns: Array[Array] = []
	for color in leaf_colors:
		crowns.append([])
	for i in tree_count:
		var at := _spot(3.0, 28.0)
		var scale := _random.randf_range(0.7, 1.4)
		var turn := Basis(Vector3.UP, _random.randf_range(0.0, TAU))
		var basis := turn.scaled(Vector3.ONE * scale)
		var crown := crowns[_random.randi() % crowns.size()]
		trunks.append(Transform3D(basis, at + Vector3(0.0, 1.3 * scale, 0.0)))
		crown.append(Transform3D(basis, at + Vector3(0.0, 3.4 * scale, 0.0)))
		crown.append(Transform3D(basis.scaled(Vector3.ONE * 0.65),
				at + turn * Vector3(0.9, 4.3, 0.2) * scale))
		crown.append(Transform3D(basis.scaled(Vector3.ONE * 0.6),
				at + turn * Vector3(-0.9, 3.9, -0.4) * scale))
	var far_crowns: Array[Array] = []
	for color in leaf_colors:
		far_crowns.append([])
	for i in far_tree_count:
		# Out to the edge of the grass and a little past, so no bare horizon shows.
		var at := _spot(26.0, reach + 6.0)
		var scale := _random.randf_range(0.8, 1.7)
		var basis := Basis(Vector3.UP, _random.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale)
		trunks.append(Transform3D(basis, at + Vector3(0.0, 1.3 * scale, 0.0)))
		far_crowns[_random.randi() % far_crowns.size()].append(
				Transform3D(basis.scaled(Vector3(1.15, 1.0, 1.15)), at + Vector3(0.0, 3.6 * scale, 0.0)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.3
	trunk.height = 2.6
	_add_many(trunk, _plain(trunk_color), trunks)
	var leaves := Foliage.ball(_random, 1.7, 900, 0.13)
	for i in leaf_colors.size():
		_add_many(leaves, _leafy(leaf_colors[i], 0.07), crowns[i])
	var far_leaves := Foliage.ball(_random, 2.0, 160, 0.4)
	for i in leaf_colors.size():
		_add_many(far_leaves, _leafy(leaf_colors[i], 0.05), far_crowns[i], false)


func _add_bushes() -> void:
	var places: Array = []
	for i in bush_count:
		var scale := _random.randf_range(0.5, 1.1)
		var basis := Basis.from_scale(Vector3(scale, scale * 0.75, scale))
		places.append(Transform3D(basis, _spot(1.2, 14.0) + Vector3(0.0, 0.45 * scale, 0.0)))
	_add_many(Foliage.ball(_random, 0.75, 320, 0.08), _leafy(leaf_colors[1], 0.02), places)


## A random point between near and far meters outside the lot.
func _spot(near: float, far: float) -> Vector3:
	var half := lot.size_m() / 2.0
	var out := _random.randf_range(near, far)
	var along := _random.randf_range(-1.0, 1.0)
	var side := -1.0 if _random.randi() % 2 == 0 else 1.0
	if _random.randi() % 2 == 0:
		return Vector3(along * (half.x + out), 0.0, side * (half.y + out))
	return Vector3(side * (half.x + out), 0.0, along * (half.y + out))


func _plain(color: Color, two_sided := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	if two_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _leafy(color: Color, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAF_SHADER
	material.set_shader_parameter(&"leaf_color", color)
	material.set_shader_parameter(&"sway", sway)
	return material


func _add_many(mesh: Mesh, material: Material, places: Array, shadows := true) -> void:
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
