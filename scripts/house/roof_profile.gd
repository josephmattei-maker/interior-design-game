# The height of a roof at every grid corner of its footprint, for one shape. Slopes use the real
# pitches of each roof type (rise over run), so a wide house gets a tall roof, not a flat block.
class_name RoofProfile
extends RefCounted

## Rise over run of each shape's slopes. Dutch and gambrel roofs have two, lower then upper.
const PITCH: Dictionary[StringName, Array] = {
	&"gable": [0.5], &"hip": [0.333], &"pyramid": [0.667], &"shed": [0.14], &"flat": [0.0],
	&"dutch": [0.333, 0.5], &"saltbox": [0.833, 0.333], &"gambrel": [1.67, 0.43],
}
const SIDES: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]

var shape: StringName
var cell: float
var cells: Dictionary[Vector2i, bool]
## How many grid cells the roof sticks out past the walls.
var overhang := 1
## 1 for the usual slope, more for a steeper and taller roof.
var height_scale := 1.0

# Chebyshev steps from each corner to the edge of the footprint.
var _steps: Dictionary[Vector2i, int] = {}
var _low := Vector2i.ZERO
var _high := Vector2i.ZERO
var _wide := true
# The biggest distance from an edge to the middle of the roof, in meters.
var _reach := 0.0
# Corners of the flat top of a Dutch gable, where the small gable stands.
var _plateau: Dictionary[Vector2i, bool] = {}
var _limit := 1
var _cache: Dictionary[Vector2i, float] = {}


func _init(footprint: Dictionary[Vector2i, bool], cell_size: float, roof_shape: StringName,
		overhang_cells: int) -> void:
	cells = footprint
	cell = cell_size
	overhang = overhang_cells
	shape = roof_shape if PITCH.has(roof_shape) else &"hip"
	_low = Vector2i(1 << 20, 1 << 20)
	_high = Vector2i(-(1 << 20), -(1 << 20))
	for at in cells:
		_low = Vector2i(mini(_low.x, at.x), mini(_low.y, at.y))
		_high = Vector2i(maxi(_high.x, at.x + 1), maxi(_high.y, at.y + 1))
	_wide = _high.x - _low.x >= _high.y - _low.y
	_measure()


## How high the roof stands at a grid corner above the lowest edge of the eaves.
func rise(corner: Vector2i) -> float:
	if not _cache.has(corner):
		_cache[corner] = _compute(corner) * height_scale
	return _cache[corner]


## How far the roof edge hangs below the top of the walls, so that the slope meets the walls at
## the right height.
func drop() -> float:
	var out := overhang * cell
	match shape:
		&"gambrel":
			return _gambrel(out) * height_scale
		&"saltbox":
			return out * PITCH[shape][0] * height_scale
		&"flat":
			return 0.0
	return out * PITCH[shape][0] * height_scale


func _measure() -> void:
	_chebyshev()
	for corner in _steps:
		_reach = maxf(_reach, _span_distance(corner))
	if shape == &"dutch":
		# The small gable stands on the corners that are well in from every edge.
		_limit = maxi(overhang + 1, roundi(_reach / cell * 0.55))
		for corner in _steps:
			if _steps[corner] >= _limit:
				_plateau[corner] = true


func _compute(corner: Vector2i) -> float:
	var steps: int = _steps.get(corner, 0)
	var pitch: Array = PITCH[shape]
	match shape:
		&"flat":
			return 0.0
		&"hip", &"pyramid":
			return steps * cell * pitch[0]
		&"gable":
			return _across(corner) * cell * pitch[0]
		&"shed":
			var from_low := corner.y - _low.y if _wide else corner.x - _low.x
			return from_low * cell * pitch[0]
		&"saltbox":
			# Steep on one side and shallow on the other, both eaves at the same height.
			var runs := _across_runs(corner)
			var o := float(overhang)
			return maxf(0.0, o * pitch[0] + minf((runs.x - o) * pitch[0],
					(runs.y - o) * pitch[1])) * cell
		&"gambrel":
			return _gambrel(_across(corner) * cell)
		&"dutch":
			var base: float = minf(steps, _limit) * cell * pitch[0]
			if steps < _limit:
				return base
			var runs := _across_runs_in(_plateau, corner)
			return base + minf(runs.x, runs.y) * cell * pitch[1]
	return 0.0


# Two slopes: steep at the eaves, shallow at the top.
func _gambrel(meters: float) -> float:
	var knee := _reach * 0.3
	var lower: float = PITCH[&"gambrel"][0]
	var upper: float = PITCH[&"gambrel"][1]
	return minf(meters, knee) * lower + maxf(meters - knee, 0.0) * upper


# Gables, saltboxes and gambrels slope across the shorter side.
func _across_runs(corner: Vector2i) -> Vector2:
	var step := Vector2i(0, 1) if _wide else Vector2i(1, 0)
	return Vector2(_run(cells, corner, -step), _run(cells, corner, step))


func _across(corner: Vector2i) -> float:
	var runs := _across_runs(corner)
	return minf(runs.x, runs.y)


func _span_distance(corner: Vector2i) -> float:
	match shape:
		&"hip", &"pyramid", &"dutch":
			return _steps[corner] * cell
		_:
			return _across(corner) * cell


# Like _across_runs, but for a set of corners instead of cells.
func _across_runs_in(corners: Dictionary[Vector2i, bool], corner: Vector2i) -> Vector2:
	var step := Vector2i(0, 1) if _wide else Vector2i(1, 0)
	var back := 0
	var at := corner
	while corners.has(at):
		back += 1
		at -= step
	var forward := 0
	at = corner
	while corners.has(at):
		forward += 1
		at += step
	return Vector2(back, forward)


## True if a grid corner has roof on all four sides.
static func inside(on: Dictionary[Vector2i, bool], corner: Vector2i) -> bool:
	return on.has(corner) and on.has(corner - Vector2i(1, 0)) \
			and on.has(corner - Vector2i(0, 1)) and on.has(corner - Vector2i.ONE)


## How many corners in a row, from this one, have roof on every side.
static func _run(on: Dictionary[Vector2i, bool], corner: Vector2i, step: Vector2i) -> int:
	var count := 0
	var at := corner
	while inside(on, at):
		count += 1
		at += step
	return count


# Steps from every corner to the nearest edge, counting diagonals as one, in two sweeps.
func _chebyshev() -> void:
	var size := _high - _low + Vector2i(1, 1)
	var far := 1 << 20
	var grid: Array[int] = []
	grid.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			grid[y * size.x + x] = far if inside(cells, _low + Vector2i(x, y)) else 0
	for y in size.y:
		for x in size.x:
			var best: int = grid[y * size.x + x]
			for offset: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
				var at := Vector2i(x, y) + offset
				if at.x >= 0 and at.y >= 0 and at.x < size.x:
					best = mini(best, grid[at.y * size.x + at.x] + 1)
			grid[y * size.x + x] = best
	for y in range(size.y - 1, -1, -1):
		for x in range(size.x - 1, -1, -1):
			var best: int = grid[y * size.x + x]
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var at := Vector2i(x, y) + offset
				if at.x >= 0 and at.y < size.y and at.x < size.x:
					best = mini(best, grid[at.y * size.x + at.x] + 1)
			grid[y * size.x + x] = best
	for y in size.y:
		for x in size.x:
			var corner := _low + Vector2i(x, y)
			if inside(cells, corner):
				_steps[corner] = grid[y * size.x + x]
