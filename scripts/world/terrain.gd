# The lie of the land. Your plots, the road and the neighbours' plots are level; everywhere else
# rolls a little, and far out it rises into low hills. Anything that stands outdoors asks
# Terrain.height() where the ground is.
class_name Terrain
extends RefCounted

## Meters over which level ground turns into bumps.
const BLEND := 4.0
## Height of the small bumps near the house, and of the rolling ground far away.
const BUMP_HEIGHT := 0.55
const HILL_HEIGHT := 9.0
## The far ground starts to rise this many meters from the middle.
const HILL_FROM := 70.0
const HILL_TO := 240.0
## Spots measured by one thread at a time.
const BATCH := 2048

static var _lot: LotSettings
static var _owned: Dictionary[Vector2i, bool] = {}
static var _pads: Array[Rect2] = []
# Round all your tiles, so ground far from them does not look through them one by one.
static var _owned_bounds := Rect2()
static var _bumps := _noise(11, 0.085)
static var _lumps := _noise(29, 0.3)
static var _hills := _noise(47, 0.012)


## Levels the owned tiles, and these other rectangles of ground (x and z in meters).
static func level(lot: LotSettings, owned: Array[Vector2i], pads: Array[Rect2]) -> void:
	_lot = lot
	_owned.clear()
	for tile in owned:
		_owned[tile] = true
		var area := Rect2(Vector2(tile) * lot.tile_size, Vector2.ONE * lot.tile_size)
		_owned_bounds = area if _owned.size() == 1 else _owned_bounds.merge(area)
	_pads = pads


static func height(x: float, z: float) -> float:
	var flat := _flatness(x, z)
	if flat >= 1.0:
		return 0.0
	var ground := (_bumps.get_noise_2d(x, z) * 0.5 + 0.5) * BUMP_HEIGHT \
			+ _lumps.get_noise_2d(x, z) * 0.09
	var far := smoothstep(HILL_FROM, HILL_TO, Vector2(x, z).length())
	ground += far * (_hills.get_noise_2d(x, z) * 0.6 + 0.4) * HILL_HEIGHT
	return ground * (1.0 - flat)


## The height at many spots at once, worked out on every core unless `parallel` is off.
static func heights(spots: PackedVector2Array, parallel := true) -> PackedFloat32Array:
	if not parallel:
		var one_by_one := PackedFloat32Array()
		for spot in spots:
			one_by_one.append(height(spot.x, spot.y))
		return one_by_one
	var batches := []
	batches.resize(ceili(float(spots.size()) / BATCH))
	var task := WorkerThreadPool.add_group_task(func(batch: int) -> void:
			var found := PackedFloat32Array()
			for spot in spots.slice(batch * BATCH, (batch + 1) * BATCH):
				found.append(height(spot.x, spot.y))
			batches[batch] = found, batches.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var all := PackedFloat32Array()
	for found: PackedFloat32Array in batches:
		all.append_array(found)
	return all


## A point on the ground.
static func on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


# 1 on level ground, falling to 0 a BLEND away from it.
static func _flatness(x: float, z: float) -> float:
	var nearest := BLEND
	var point := Vector2(x, z)
	for pad in _pads:
		nearest = minf(nearest, _distance(pad, point))
	if _lot != null and nearest > 0.0 and not _owned.is_empty():
		var corner := point + _lot.size_m() / 2.0
		if _distance(_owned_bounds, corner) >= nearest:
			return 1.0 - smoothstep(0.0, BLEND, nearest)
		var tile := Vector2i((corner / _lot.tile_size).floor())
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var at := tile + Vector2i(dx, dy)
				if _owned.has(at):
					var area := Rect2(Vector2(at) * _lot.tile_size, Vector2.ONE * _lot.tile_size)
					nearest = minf(nearest, _distance(area, corner))
	return 1.0 - smoothstep(0.0, BLEND, nearest)


static func _distance(area: Rect2, point: Vector2) -> float:
	return point.distance_to(point.clamp(area.position, area.end))


static func _noise(seed_value: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = frequency
	return noise
