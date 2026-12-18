# The woods round the lot: trees and bushes, near ones full and far ones plain.
class_name Scenery
extends Node3D

const LEAF_SHADER := preload("res://assets/shaders/leaves.gdshader")

@export var lot: LotSettings
## How far past the lot the woods carry on, in meters.
@export var reach: float = 120.0
@export var tree_count: int = 130
## Plainer trees past the near ones, out to where the grass ends, so the woods never stop.
@export var far_tree_count: int = 650
@export var bush_count: int = 160
## The same seed always plants the same garden.
@export var planting_seed: int = 7
## Plants are drawn in squares of ground this wide, in meters, so the unseen ones are skipped.
@export var chunk_size: float = 32.0
@export var trunk_color := Color(0.3, 0.22, 0.16)
@export var leaf_colors: Array[Color] = [
	Color(0.24, 0.42, 0.14), Color(0.34, 0.49, 0.16), Color(0.17, 0.34, 0.17)]

var _random := RandomNumberGenerator.new()


var _layout: WorldLayout
# The near trunks and bushes, for a walker to bump into.
var _trunks: Array[Vector2] = []


## Plants the woods again on the ground as it now lies, clear of the road and neighbours.
func rebuild(layout: WorldLayout) -> void:
	for child in get_children():
		child.queue_free()
	_layout = layout
	_trunks.clear()
	_random.seed = planting_seed
	_add_trees()
	_add_bushes()


func add_solids(world: WalkWorld) -> void:
	for at in _trunks:
		world.add_post(at, 0.28)


func _add_trees() -> void:
	var trunks: Array = []
	var crowns: Array[Array] = []
	for color in leaf_colors:
		crowns.append([])
	for i in tree_count:
		var at := _spot(3.0, 28.0)
		if at == Vector3.INF:
			continue
		_trunks.append(Vector2(at.x, at.z))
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
		if at == Vector3.INF:
			continue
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
		var at := _spot(1.2, 14.0)
		if at != Vector3.INF:
			places.append(Transform3D(basis, at + Vector3(0.0, 0.45 * scale, 0.0)))
	_add_many(Foliage.ball(_random, 0.75, 320, 0.08), _leafy(leaf_colors[1], 0.02), places)


## A random spot between near and far meters outside the lot, or INF where the road or a
## neighbour is.
func _spot(near: float, far: float) -> Vector3:
	var half := lot.size_m() / 2.0
	var out := _random.randf_range(near, far)
	var along := _random.randf_range(-1.0, 1.0)
	var side := -1.0 if _random.randi() % 2 == 0 else 1.0
	var at := Vector2(along * (half.x + out), side * (half.y + out)) if _random.randi() % 2 == 0 \
			else Vector2(side * (half.x + out), along * (half.y + out))
	if _layout.taken(lot, at.x, at.y, 2.0):
		return Vector3.INF
	return Terrain.on_ground(at.x, at.y)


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
	Foliage.plant(self, mesh, material, places, chunk_size, shadows)
