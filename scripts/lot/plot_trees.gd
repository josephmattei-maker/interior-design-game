# Plants trees on every plot that is not yours and not yet for sale, as sparsely as the trees
# round the lot, so the land looks wild until it is within reach. Buying a plot clears the trees
# from it and plants the ring beyond.
class_name PlotTrees
extends Node3D

@export var lot: LotSettings
@export var client: ClientMode
## The chance a plot holds a tree. The trees round the lot stand about one to every six plots.
@export var tree_chance: float = 0.18
@export var planting_seed: int = 11
## Trees are drawn in squares of ground this wide, in meters, so the unseen ones are skipped.
@export var chunk_size: float = 32.0

var _layout: WorldLayout
var _trunks: Array[Vector2] = []


## Plants the unsold plots again, clear of the road and neighbours.
func rebuild(layout: WorldLayout) -> void:
	_layout = layout
	_trunks.clear()
	for child in get_children():
		child.queue_free()
	var grove := Grove.new()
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
			var roll := random.randf()
			var kind := Grove.Kind.PINE if roll < 0.45 else (Grove.Kind.BIRCH if roll < 0.7 \
					else (Grove.Kind.OAK if roll < 0.9 else Grove.Kind.AUTUMN))
			# Trees near the middle of the lot stay low, so they never hide the house.
			var size := random.randf_range(0.8, 1.15) * clampf(Vector2(at.x, at.z).length() / 36.0, 0.45, 1.0)
			grove.plant(kind, random, Transform3D(
					Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size), at))
	grove.grow(self, chunk_size)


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

