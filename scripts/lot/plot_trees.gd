# Plants trees on every plot that is not yours and not yet for sale, as sparsely as the trees
# round the lot, so the land looks wild until it is within reach. Buying a plot clears the trees
# from it and plants the ring beyond.
class_name PlotTrees
extends Node3D

const LEAF_SHADER := preload("res://assets/shaders/leaves.gdshader")

@export var lot: LotSettings
@export var client: ClientMode
## The chance a plot holds a tree. The trees round the lot stand about one to every six plots.
@export var tree_chance: float = 0.18
@export var trunk_color := Color(0.3, 0.22, 0.16)
@export var leaf_colors: Array[Color] = [
	Color(0.24, 0.42, 0.14), Color(0.34, 0.49, 0.16), Color(0.17, 0.34, 0.17)]
@export var crown_leaves: int = 900
@export var planting_seed: int = 11
## Trees are drawn in squares of ground this wide, in meters, so the unseen ones are skipped.
@export var chunk_size: float = 32.0

var _crown: ArrayMesh
var _trunk := CylinderMesh.new()
var _layout: WorldLayout
var _trunks: Array[Vector2] = []


func _ready() -> void:
	_trunk.top_radius = 0.14
	_trunk.bottom_radius = 0.3
	_trunk.height = 2.6
	_crown = Foliage.ball(_seeded(1), 1.7, crown_leaves, 0.13)


## Plants the unsold plots again, clear of the road and neighbours.
func rebuild(layout: WorldLayout) -> void:
	_layout = layout
	_trunks.clear()
	for child in get_children():
		child.queue_free()
	var trunks: Array = []
	var crowns: Array[Array] = []
	for color in leaf_colors:
		crowns.append([])
	for x in lot.lot_tiles.x:
		for y in lot.lot_tiles.y:
			var tile := Vector2i(x, y)
			if client.plots.has_tile(tile) or client.plots.can_buy(tile):
				continue
			var random := _seeded(x * 1000 + y)
			if random.randf() > tree_chance:
				continue
			var at := _tile_corner(tile) + Vector3(random.randf_range(0.5, lot.tile_size - 0.5), 0.0,
					random.randf_range(0.5, lot.tile_size - 0.5))
			if _layout.taken(lot, at.x, at.z, 2.0):
				continue
			at.y = Terrain.height(at.x, at.z)
			_trunks.append(Vector2(at.x, at.z))
			# The same tree as the ones round the lot: a trunk and three crowns.
			var scale := random.randf_range(0.7, 1.4)
			var turn := Basis(Vector3.UP, random.randf_range(0.0, TAU))
			var basis := turn.scaled(Vector3.ONE * scale)
			var crown := crowns[random.randi() % crowns.size()]
			trunks.append(Transform3D(basis, at + Vector3(0.0, 1.3 * scale, 0.0)))
			crown.append(Transform3D(basis, at + Vector3(0.0, 3.4 * scale, 0.0)))
			crown.append(Transform3D(basis.scaled(Vector3.ONE * 0.65),
					at + turn * Vector3(0.9, 4.3, 0.2) * scale))
			crown.append(Transform3D(basis.scaled(Vector3.ONE * 0.6),
					at + turn * Vector3(-0.9, 3.9, -0.4) * scale))
	Foliage.plant(self, _trunk, _plain(trunk_color), trunks, chunk_size)
	for i in leaf_colors.size():
		Foliage.plant(self, _crown, _leafy(leaf_colors[i]), crowns[i], chunk_size)


func add_solids(world: WalkWorld) -> void:
	for at in _trunks:
		world.add_post(at, 0.28)


func _tile_corner(tile: Vector2i) -> Vector3:
	var corner := Vector2(tile) * lot.tile_size - lot.size_m() / 2.0
	return Vector3(corner.x, 0.0, corner.y)


func _seeded(value: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = planting_seed * 100003 + value
	return random


func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material


func _leafy(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAF_SHADER
	material.set_shader_parameter(&"leaf_color", color)
	material.set_shader_parameter(&"sway", 0.05)
	return material
