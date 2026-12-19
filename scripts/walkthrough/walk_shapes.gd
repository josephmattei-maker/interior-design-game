# The true shape of each model: square by square, which heights are filled. So a walker can stand on
# a sofa seat, pass under a pergola and bump into its posts, and things can stand inside each other's
# gaps. Measured from the model's triangles once per item and kept.
class_name WalkShapes
extends RefCounted

## Width of one measured square, and height of one slice, in meters.
const CELL := 0.08
## Slices in a column; one bit each.
const SLICES := 63
## Surfaces are read at points this far apart.
const SAMPLE := 0.07
## What a big tall thing fills in these lowest slices is its floor: other things stand on it, as on
## the deck of a gazebo.
const DECK := 0b111


class Field extends RefCounted:
	## Model space position of the first square's corner.
	var origin := Vector2.ZERO
	var wide := 0
	var deep := 0
	## Highest point in each square above the model's floor; 0 where there is nothing.
	var heights := PackedFloat32Array()
	## The filled slices of each square, the lowest in the lowest bit.
	var slices := PackedInt64Array()

	## The filled slices at a spot on the model's floor plan, 0 outside it.
	func at(spot: Vector2) -> int:
		var square := Vector2i(((spot - origin) / CELL).floor())
		if square.x < 0 or square.y < 0 or square.x >= wide or square.y >= deep:
			return 0
		return slices[square.y * wide + square.x]


static var _fields: Dictionary[StringName, Field] = {}


static func of(item: ItemDef) -> Field:
	if not _fields.has(item.id):
		_fields[item.id] = _measure(item)
	return _fields[item.id]


static func _measure(item: ItemDef) -> Field:
	var model := item.scene.instantiate() as Node3D
	var triangles := PackedVector3Array()
	_collect(model, Transform3D.IDENTITY, triangles)
	model.free()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for point in triangles:
		low = low.min(Vector2(point.x, point.z))
		high = high.max(Vector2(point.x, point.z))
	var field := Field.new()
	if triangles.is_empty():
		return field
	field.origin = low
	field.wide = maxi(1, ceili((high.x - low.x) / CELL))
	field.deep = maxi(1, ceili((high.y - low.y) / CELL))
	field.heights.resize(field.wide * field.deep)
	field.slices.resize(field.wide * field.deep)
	# Where the undersides and the tops are in each square; what is between a pair is solid.
	var unders: Dictionary[int, PackedFloat32Array] = {}
	var tops: Dictionary[int, PackedFloat32Array] = {}
	for i in range(0, triangles.size(), 3):
		var a := triangles[i]
		var b := triangles[i + 1]
		var c := triangles[i + 2]
		_skin(field, a, b, c)
		var out := (c - a).cross(b - a)
		if absf(out.y) > 0.2 * out.length():
			_cover(field, a, b, c, tops if out.y > 0.0 else unders)
	for at in unders:
		var above: PackedFloat32Array = tops.get(at, PackedFloat32Array())
		above.sort()
		for low_point in unders[at]:
			for high_point in above:
				if high_point >= low_point:
					field.slices[at] |= span(slice(low_point), slice(high_point - 0.001))
					break
	return field


## The slice a height above the model's floor falls in.
static func slice(height: float) -> int:
	return clampi(floori(height / CELL), 0, SLICES - 1)


## The bits from one slice to another, both included.
static func span(from: int, to: int) -> int:
	if to < from:
		return 0
	return ((2 << to) - 1) & ~((1 << from) - 1)


## True for things big and tall enough to stand things inside, whose low parts are a floor.
static func decked(item: ItemDef) -> bool:
	return item.size.y > 1.0 and minf(item.size.x, item.size.z) >= 2.0


## How far a deck among these objects lifts one of them, such as the floor of a gazebo.
static func deck_under(objects: Dictionary[int, PlacedObject], object: PlacedObject) -> float:
	var lift := 0.0
	for other: PlacedObject in objects.values():
		if other.id != object.id and other.side == 0:
			lift = maxf(lift, _deck_height(Catalog.get_item(other.item_id), other, object.position))
	return lift


# The height of the deck under a spot on the ground, if this thing has one there, else 0.
static func _deck_height(item: ItemDef, object: PlacedObject, spot: Vector2) -> float:
	var away := spot - object.position
	if not decked(item) or away.length() > Vector2(item.size.x, item.size.z).length() / 2.0:
		return 0.0
	var field := of(item)
	var local := Basis(Vector3.UP, deg_to_rad(object.rotation)).inverse() * Vector3(away.x, 0.0, away.y)
	var square := Vector2i(((Vector2(-local.x if object.mirrored else local.x, local.z)
			- field.origin) / CELL).floor())
	if square.x < 0 or square.y < 0 or square.x >= field.wide or square.y >= field.deep:
		return 0.0
	var filled := field.slices[square.y * field.wide + square.x]
	# Filled just above the floor slices too means a post or a rail, not the floor.
	if filled & DECK == 0 or filled & (DECK + 1) != 0:
		return 0.0
	var top := 2
	while filled & (1 << top) == 0:
		top -= 1
	return (top + 1) * CELL


## True if two things on the same story would run into each other: some square of one has a slice
## filled that the other fills too. A single square is a graze and does not count.
static func clash(a: ItemDef, one: PlacedObject, b: ItemDef, two: PlacedObject) -> bool:
	var first := of(a)
	var second := of(b)
	var out_of_first := Basis(Vector3.UP, deg_to_rad(one.rotation))
	var into_second := Basis(Vector3.UP, deg_to_rad(two.rotation)).inverse()
	var lift := roundi((one.height - two.height) / CELL)
	var shared := 0
	var first_decked := decked(a)
	var second_decked := decked(b)
	for x in first.wide:
		for y in first.deep:
			var mine := first.slices[y * first.wide + x]
			if first_decked:
				mine &= ~DECK
			if mine == 0:
				continue
			var local := first.origin + Vector2(x + 0.5, y + 0.5) * CELL
			var world := out_of_first * Vector3(-local.x if one.mirrored else local.x, 0.0, local.y)
			var there := into_second * (world + Vector3(one.position.x - two.position.x, 0.0,
					one.position.y - two.position.y))
			var theirs := second.at(Vector2(-there.x if two.mirrored else there.x, there.z))
			if second_decked:
				theirs &= ~DECK
			var moved := mine << lift if lift >= 0 else mine >> -lift
			if moved & theirs != 0:
				shared += 1
				if shared > 1:
					return true
	return false


static func _collect(node: Node, to_model: Transform3D, into: PackedVector3Array) -> void:
	if node is Node3D and node.get_parent() != null:
		to_model = to_model * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		for point in (node as MeshInstance3D).mesh.get_faces():
			into.append(to_model * point)
	for child in node.get_children():
		_collect(child, to_model, into)


# Marks the points of a triangle's surface, which catches thin and upright parts. The points run
# along lines from one corner to the shortest side, so a long sliver does not cost more than it has.
static func _skin(field: Field, a: Vector3, b: Vector3, c: Vector3) -> void:
	var ab := a.distance_squared_to(b)
	var bc := b.distance_squared_to(c)
	var ca := c.distance_squared_to(a)
	var apex := a
	var from := b
	var to := c
	if ab <= bc and ab <= ca:
		apex = c
		from = a
		to = b
	elif ca <= bc:
		apex = b
		from = c
		to = a
	# A triangle smaller than the spacing is caught by its corners.
	if maxf(ab, maxf(bc, ca)) <= SAMPLE * SAMPLE:
		for point: Vector3 in [a, b, c]:
			_mark(field, floori((point.x - field.origin.x) / CELL),
					floori((point.z - field.origin.y) / CELL), point.y)
		return
	var lines := maxi(1, ceili(from.distance_to(to) / SAMPLE))
	for i in lines + 1:
		var end := from.lerp(to, float(i) / lines)
		var steps := maxi(1, ceili(apex.distance_to(end) / SAMPLE))
		for j in steps + 1:
			var point := apex.lerp(end, float(j) / steps)
			_mark(field, floori((point.x - field.origin.x) / CELL),
					floori((point.z - field.origin.y) / CELL), point.y)


# Notes the height of a flat enough triangle over every square whose middle it covers.
static func _cover(field: Field, a: Vector3, b: Vector3, c: Vector3,
		into: Dictionary[int, PackedFloat32Array]) -> void:
	var flat_a := (Vector2(a.x, a.z) - field.origin) / CELL
	var flat_b := (Vector2(b.x, b.z) - field.origin) / CELL
	var flat_c := (Vector2(c.x, c.z) - field.origin) / CELL
	var area := (flat_b - flat_a).cross(flat_c - flat_a)
	if absf(area) < 0.001:
		return
	var from := flat_a.min(flat_b).min(flat_c).floor()
	var to := flat_a.max(flat_b).max(flat_c).floor()
	for x in range(maxi(0, int(from.x)), mini(field.wide, int(to.x) + 1)):
		for y in range(maxi(0, int(from.y)), mini(field.deep, int(to.y) + 1)):
			var middle := Vector2(x + 0.5, y + 0.5)
			var u := (middle - flat_a).cross(flat_c - flat_a) / area
			var v := (flat_b - flat_a).cross(middle - flat_a) / area
			if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
				var at := y * field.wide + x
				var list: PackedFloat32Array = into.get(at, PackedFloat32Array())
				list.append(a.y + (b.y - a.y) * u + (c.y - a.y) * v)
				into[at] = list


static func _mark(field: Field, x: int, y: int, height: float) -> void:
	x = clampi(x, 0, field.wide - 1)
	y = clampi(y, 0, field.deep - 1)
	var at := y * field.wide + x
	field.heights[at] = maxf(field.heights[at], height)
	field.slices[at] |= 1 << slice(height)
