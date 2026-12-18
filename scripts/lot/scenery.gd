# The woods round the lot: pines, birches and broadleaf trees with bushes and rocks between them,
# and the forest carrying on into the distance.
class_name Scenery
extends Node3D

@export var lot: LotSettings
## How far past the lot the forest carries on, in meters.
@export var reach: float = 270.0
@export var tree_count: int = 150
## Plainer trees past the near ones, standing in stands of a few dozen.
@export var far_tree_count: int = 2200
@export var bush_count: int = 220
@export var rock_count: int = 90
## The same seed always plants the same garden.
@export var planting_seed: int = 7
## Plants are drawn in squares of ground this wide, in meters, so the unseen ones are skipped.
@export var chunk_size: float = 32.0

var _random := RandomNumberGenerator.new()
var _layout: WorldLayout
# The near trunks and rocks, for a walker to bump into: x, z and how wide.
var _solids: Array[Vector3] = []


## Plants the woods again on the ground as it now lies, clear of the road and neighbours.
func rebuild(layout: WorldLayout) -> void:
	for child in get_children():
		child.queue_free()
	_layout = layout
	_solids.clear()
	_random.seed = planting_seed
	var grove := Grove.new()
	_add_trees(grove)
	_add_forest(grove)
	_add_undergrowth(grove)
	grove.grow(self, chunk_size)


func add_solids(world: WalkWorld) -> void:
	for solid in _solids:
		world.add_post(Vector2(solid.x, solid.y), solid.z)


func _add_trees(grove: Grove) -> void:
	for i in tree_count:
		var at := _spot(3.0, 30.0)
		if at == Vector3.INF:
			continue
		var roll := _random.randf()
		var kind := Grove.Kind.PINE if roll < 0.34 else (Grove.Kind.TALL_PINE if roll < 0.56 \
				else (Grove.Kind.BIRCH if roll < 0.78 else (Grove.Kind.OAK if roll < 0.92 \
				else Grove.Kind.AUTUMN)))
		_solids.append(Vector3(at.x, at.z, 0.3))
		grove.plant(kind, _random, _stood(at, _random.randf_range(0.8, 1.25)))


# Stands of the same sort of tree, which reads better than an even sprinkle.
func _add_forest(grove: Grove) -> void:
	var placed := 0
	while placed < far_tree_count:
		var middle := _spot(30.0, reach)
		if middle == Vector3.INF:
			placed += 1
			continue
		var kind := Grove.Kind.FAR_PINE if _random.randf() < 0.82 else Grove.Kind.FAR_OAK
		for i in _random.randi_range(12, 45):
			var off := Vector2.from_angle(_random.randf() * TAU) * sqrt(_random.randf()) * 19.0
			var at := Vector2(middle.x, middle.z) + off
			placed += 1
			if _layout.taken(lot, at.x, at.y, 3.0) or maxf(absf(at.x), absf(at.y)) < 66.0:
				continue
			grove.plant(kind, _random, _stood(Terrain.on_ground(at.x, at.y),
					_random.randf_range(0.75, 1.35)))


func _add_undergrowth(grove: Grove) -> void:
	for i in bush_count:
		var at := _spot(1.5, 24.0)
		if at != Vector3.INF:
			var kind := Grove.Kind.BUSH if _random.randf() < 0.82 else Grove.Kind.AUTUMN_BUSH
			grove.plant(kind, _random, _stood(at, _random.randf_range(0.5, 1.1)))
	for i in rock_count:
		var at := _spot(2.0, 45.0)
		if at == Vector3.INF:
			continue
		# A big rock now and then, with small ones about it.
		var size := _random.randf_range(0.9, 1.9) if _random.randf() < 0.18 \
				else _random.randf_range(0.2, 0.6)
		if size > 0.5:
			_solids.append(Vector3(at.x, at.z, size * 0.85))
		grove.plant(Grove.Kind.ROCK, _random, _stood(at + Vector3(0.0, size * 0.15, 0.0), size))


func _stood(at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size), at)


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
