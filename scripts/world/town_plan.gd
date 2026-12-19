# Where the town's streets and buildings go. Data only, worked out from a seed, so the same town
# comes out every time. Positions are x and z in meters.
class_name TownPlan
extends RefCounted

## What stands on a lot.
enum Kind { HOUSE, SHOP, BRICK, TOWER, HALL, GAS }

class Street extends RefCounted:
	var curve := Curve3D.new()
	var width := 7.0
	var pavement := 2.0
	## Points about a meter apart along the middle, with the way the street runs at each.
	var points := PackedVector2Array()
	var ways := PackedVector2Array()
	var downtown := false

class Lot extends RefCounted:
	var kind := Kind.HOUSE
	var centre := Vector2.ZERO
	## Turn round y, so that the front (+z) faces the street.
	var yaw := 0.0
	## Which of the models of its kind.
	var model := 0
	## Ground it takes, across the front and back from it.
	var size := Vector2.ZERO

## Downtown is within this box. Buildings there are shops and blocks, outside it houses.
const DOWNTOWN := Rect2(-112.0, 50.0, 224.0, 130.0)
## Flat ground for the two suburbs and the middle of town.
const FLATS: Array[Rect2] = [Rect2(-272.0, -112.0, 140.0, 306.0),
		Rect2(132.0, -112.0, 140.0, 306.0), Rect2(-145.0, 30.0, 290.0, 164.0)]
## How far a walker may go.
const BOUNDS := Rect2(-280.0, -115.0, 560.0, 310.0)
## Ground taken is remembered in squares this wide.
const CELL := 2.0
const SIZES: Dictionary[Kind, Vector2] = {Kind.HOUSE: Vector2(26.0, 22.0),
		Kind.SHOP: Vector2(14.0, 13.0), Kind.BRICK: Vector2(17.0, 15.0),
		Kind.TOWER: Vector2(19.0, 17.0), Kind.HALL: Vector2(30.0, 24.0),
		Kind.GAS: Vector2(24.0, 20.0)}
const MODELS: Dictionary[Kind, int] = {Kind.HOUSE: 8, Kind.SHOP: 6, Kind.BRICK: 3,
		Kind.TOWER: 2, Kind.HALL: 1, Kind.GAS: 1}

var streets: Array[Street] = []
var lots: Array[Lot] = []
## Your land, your street and the plots along it: nothing of the town goes there.
var keep: Array[Rect2] = []

var _random := RandomNumberGenerator.new()
# Squares under a street or its pavements, and squares under a lot.
var _paved: Dictionary[Vector2i, bool] = {}
var _built: Dictionary[Vector2i, bool] = {}
# Street points by square, as [street, point], to find what is near quickly.
var _along: Dictionary[Vector2i, Array] = {}


## main_z is the middle of your street, which runs straight along x. Nothing is put on `keep`.
func _init(seed_value: int, main_z: float, main_reach: float, main_width: float,
		pavement: float, kept: Array[Rect2]) -> void:
	keep = kept
	_random.seed = seed_value
	_street([Vector2(-main_reach, main_z), Vector2(main_reach, main_z)], main_width, pavement,
			false, 0.0)
	# Downtown: a street straight ahead of your door, two avenues across it, and side streets.
	_street([Vector2(0, main_z), Vector2(0, 45), Vector2(0, 78), Vector2(0, 112),
			Vector2(0, 146)], 7.0, 2.5, true, 1.5)
	_street([Vector2(-150, 78), Vector2(-110, 81), Vector2(-70, 78), Vector2(0, 78),
			Vector2(70, 78), Vector2(110, 75), Vector2(150, 78)], 7.0, 2.5, true, 0.0)
	_street([Vector2(-150, 146), Vector2(-110, 142), Vector2(-70, 146), Vector2(0, 146),
			Vector2(70, 146), Vector2(110, 150), Vector2(150, 146)], 7.0, 2.5, true, 0.0)
	for side: float in [-1.0, 1.0]:
		_street([Vector2(side * 150, main_z), Vector2(side * 150, 45), Vector2(side * 150, 78),
				Vector2(side * 150, 112), Vector2(side * 150, 146)], 7.0, 2.0, false, 2.0)
		_street([Vector2(side * 70, 78), Vector2(side * 70, 112), Vector2(side * 70, 146)], 6.0,
				2.0, true, 2.0)
		# Suburbs: a loop behind your street and a longer one in front of it.
		_street([Vector2(side * 150, main_z), Vector2(side * 156, -36), Vector2(side * 184, -72),
				Vector2(side * 224, -76), Vector2(side * 246, -44), Vector2(side * 244, main_z)],
				6.0, 1.8, false, 6.0)
		_street([Vector2(side * 150, 112), Vector2(side * 188, 106), Vector2(side * 222, 78),
				Vector2(side * 244, 44), Vector2(side * 244, main_z)], 6.0, 1.8, false, 7.0)
		_street([Vector2(side * 150, 146), Vector2(side * 192, 160), Vector2(side * 232, 140),
				Vector2(side * 244, 108), Vector2(side * 222, 78)], 6.0, 1.8, false, 6.0)
	for street in streets:
		_pave(street)
	var blocked: Array[Rect2] = keep.duplicate()
	_special(blocked, Kind.HALL, Vector2(-34, 96), 0.0 + PI)
	_special(blocked, Kind.GAS, Vector2(30, 61), 0.0)
	for street in streets.slice(1):
		_line(street, blocked)


## True on a street, its pavements, a paved lot, or within margin of them.
func paved(x: float, z: float, margin := 0.0) -> bool:
	return _near(_paved, x, z, margin)


## True on a street or where a building lot is.
func taken(x: float, z: float, margin := 0.0) -> bool:
	return _near(_paved, x, z, margin) or _near(_built, x, z, margin)


## True on the carriageway of any street but `skip`, widened by margin.
func on_road(point: Vector2, skip: Street, margin := 0.0) -> bool:
	var square := Vector2i((point / 8.0).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for entry: Array in _along.get(square + Vector2i(x, y), []):
				var street: Street = entry[0]
				if street != skip and point.distance_to(entry[1]) < street.width / 2.0 + margin:
					return true
	return false


func _near(grid: Dictionary[Vector2i, bool], x: float, z: float, margin: float) -> bool:
	if margin <= 0.0:
		return grid.has(Vector2i((Vector2(x, z) / CELL).floor()))
	var low := Vector2i((Vector2(x - margin, z - margin) / CELL).floor())
	var high := Vector2i((Vector2(x + margin, z + margin) / CELL).floor())
	for cx in range(low.x, high.x + 1):
		for cz in range(low.y, high.y + 1):
			if grid.has(Vector2i(cx, cz)):
				return true
	return false


# A smooth curve through the points, each inner one nudged by up to `wander` meters.
func _street(through: Array, width: float, pavement: float, downtown: bool,
		wander: float) -> void:
	var at: Array[Vector2] = []
	for i in through.size():
		var point: Vector2 = through[i]
		# Ends stay put, so streets still meet. So does anything on a junction line.
		if i > 0 and i < through.size() - 1 and point.x != 0.0 and absf(point.x) != 150.0 \
				and absf(point.x) != 70.0 \
				and absf(point.x) != 222.0:
			point += Vector2(_random.randf_range(-wander, wander),
					_random.randf_range(-wander, wander))
		at.append(point)
	var street := Street.new()
	street.width = width
	street.pavement = pavement
	street.downtown = downtown
	for i in at.size():
		var pull := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]) / 6.0
		street.curve.add_point(Vector3(at[i].x, 0.0, at[i].y), Vector3(-pull.x, 0.0, -pull.y),
				Vector3(pull.x, 0.0, pull.y))
	var length := street.curve.get_baked_length()
	var steps := ceili(length)
	for i in steps + 1:
		var along := length * i / steps
		var here := street.curve.sample_baked(along)
		var ahead := street.curve.sample_baked(minf(along + 0.5, length))
		var back := street.curve.sample_baked(maxf(along - 0.5, 0.0))
		street.points.append(Vector2(here.x, here.z))
		street.ways.append(Vector2(ahead.x - back.x, ahead.z - back.z).normalized())
	streets.append(street)


func _pave(street: Street) -> void:
	var half := street.width / 2.0 + street.pavement + 0.3
	for i in street.points.size():
		var square := Vector2i((street.points[i] / 8.0).floor())
		if not _along.has(square):
			_along[square] = []
		_along[square].append([street, street.points[i]])
		var side := street.ways[i].orthogonal()
		var out := -half
		while out <= half:
			_paved[Vector2i(((street.points[i] + side * out) / CELL).floor())] = true
			out += CELL / 2.0


# Lots down both sides of a street, side by side, where there is room.
func _line(street: Street, blocked: Array[Rect2]) -> void:
	for side: float in [-1.0, 1.0]:
		var i := 6
		while i < street.points.size() - 6:
			var point := street.points[i]
			var out := street.ways[i].orthogonal() * side
			var downtown := DOWNTOWN.has_point(point + out * 14.0)
			var kind := Kind.HOUSE
			if downtown:
				# Taller toward the middle.
				var middle := point.distance_to(Vector2(0, 112))
				var roll := _random.randf()
				if middle < 55.0 and roll < 0.25:
					kind = Kind.TOWER
				elif roll < 0.45:
					kind = Kind.BRICK
				else:
					kind = Kind.SHOP
			var size: Vector2 = SIZES[kind]
			var front := street.width / 2.0 + street.pavement + (0.4 if downtown else 0.0)
			var lot := Lot.new()
			lot.kind = kind
			lot.size = size
			lot.centre = point + out * (front + size.y / 2.0)
			lot.yaw = atan2(-out.x, -out.y)
			lot.model = _random.randi() % MODELS[kind]
			if _fits(lot, blocked):
				_take(lot)
				i += int(size.x) + (1 if downtown else 3)
			else:
				i += 3


func _special(blocked: Array[Rect2], kind: Kind, centre: Vector2, yaw: float) -> void:
	var lot := Lot.new()
	lot.kind = kind
	lot.size = SIZES[kind]
	lot.centre = centre
	lot.yaw = yaw
	if _fits(lot, blocked):
		_take(lot)


func _fits(lot: Lot, blocked: Array[Rect2]) -> bool:
	var across := Vector2(cos(lot.yaw), -sin(lot.yaw))
	var back := Vector2(sin(lot.yaw), cos(lot.yaw))
	for spot in _spots(lot, across, back, 0.6):
		var cell := Vector2i((spot / CELL).floor())
		if _built.has(cell) or on_road(spot, null, 2.2 if lot.kind == Kind.HOUSE else 2.8):
			return false
		for rect in blocked:
			if rect.has_point(spot):
				return false
	return true


func _take(lot: Lot) -> void:
	lots.append(lot)
	var across := Vector2(cos(lot.yaw), -sin(lot.yaw))
	var back := Vector2(sin(lot.yaw), cos(lot.yaw))
	for spot in _spots(lot, across, back, 0.0):
		var cell := Vector2i((spot / CELL).floor())
		_built[cell] = true
		# Everything but a house has its whole lot paved, so nothing grows there.
		if lot.kind != Kind.HOUSE:
			_paved[cell] = true


func _spots(lot: Lot, across: Vector2, back: Vector2, inset: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	var half := lot.size / 2.0 - Vector2(inset, inset)
	var columns := ceili(half.x * 2.0 / 1.5)
	var rows := ceili(half.y * 2.0 / 1.5)
	for x in columns + 1:
		for z in rows + 1:
			found.append(lot.centre + across * (half.x * (2.0 * x / columns - 1.0))
					+ back * (half.y * (2.0 * z / rows - 1.0)))
	return found
