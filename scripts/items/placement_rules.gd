# Where things may stand: snapping, footprints, overlaps and staying inside rooms.
class_name PlacementRules
extends RefCounted

## Footprints may touch; this much overlap is ignored.
const SLACK := 0.02


## The half size of an object's footprint on the ground.
static func half_size(item: ItemDef) -> Vector2:
	return Vector2(item.footprint) * HouseSpace.cell / 2.0


## Moves a position so the footprint's edges sit on the grid.
static func snap(item: ItemDef, position: Vector2, rotation: float) -> Vector2:
	var half := half_size(item)
	var quarter := roundi(rotation / 90.0)
	if absf(rotation - quarter * 90.0) < 0.5 and quarter % 2 != 0:
		half = Vector2(half.y, half.x)
	var step := Vector2.ONE * HouseSpace.cell
	return (position - half + HouseSpace.half_lot).snapped(step) - HouseSpace.half_lot + half


## The four corners of a footprint.
static func corners(position: Vector2, half: Vector2, rotation: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for sign_pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		# Turning around the up axis runs the other way in ground coordinates.
		points.append(position + (half * sign_pair).rotated(deg_to_rad(-rotation)))
	return points


## True if a floor object fits: indoors (or allowed outside), clear of walls and other things.
static func floor_fits(data: HouseData, floor_index: int, object: PlacedObject,
		others: Dictionary[int, PlacedObject], ignore: Array[int] = []) -> bool:
	var item := Catalog.get_item(object.item_id)
	# Up on the roof there are no rooms or walls, only the other things up there.
	if object.on_roof:
		return item.flat or _clear(object, others, ignore)
	var half := half_size(item) - Vector2.ONE * SLACK
	var shape := corners(object.position, half, object.rotation)
	var story := data.get_floor(floor_index)
	var low := shape[0]
	var high := shape[0]
	for point in shape:
		low = low.min(point)
		high = high.max(point)
	var holes := Stairs.holes(data, floor_index)
	var indoors := 0
	var outdoors := 0
	var first := HouseSpace.cell_at(low)
	var last := HouseSpace.cell_at(high)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			var cell := Vector2i(x, y)
			var at := HouseSpace.corner(cell)
			var square := PackedVector2Array([at, at + Vector2(HouseSpace.cell, 0.0),
					at + Vector2.ONE * HouseSpace.cell, at + Vector2(0.0, HouseSpace.cell)])
			if not overlap(shape, square):
				continue
			if holes.has(cell):
				return false
			if story.tiles.has(cell):
				indoors += 1
			else:
				outdoors += 1
			# No wall may run through the footprint.
			for edge: Vector3i in [Vector3i(x, y, WallEdge.Axis.X), Vector3i(x, y, WallEdge.Axis.Z)]:
				if story.walls.has(edge) and crosses(shape, edge):
					return false
	if outdoors > 0 and (indoors > 0 or not item.outdoor or floor_index > 0):
		return false
	if absf(low.x) > HouseSpace.half_lot.x or absf(high.x) > HouseSpace.half_lot.x \
			or absf(low.y) > HouseSpace.half_lot.y or absf(high.y) > HouseSpace.half_lot.y:
		return false
	return item.flat or _clear(object, others, ignore)


# True if no other floor thing on the same level, roof or ground, runs into it.
static func _clear(object: PlacedObject, others: Dictionary[int, PlacedObject],
		ignore: Array[int]) -> bool:
	var item := Catalog.get_item(object.item_id)
	var shape := corners(object.position, half_size(item) - Vector2.ONE * SLACK, object.rotation)
	for other: PlacedObject in others.values():
		if other.id == object.id or ignore.has(other.id) or other.parent_id != 0 \
				or other.on_roof != object.on_roof:
			continue
		var other_item := Catalog.get_item(other.item_id)
		if other_item.flat or other_item.placement_type != ItemDef.PlacementType.FLOOR:
			continue
		# Footprints may overlap where the shapes themselves leave room, as under a pergola.
		if overlap(shape, corners(other.position, half_size(other_item) - Vector2.ONE * SLACK,
				other.rotation)) and WalkShapes.clash(item, object, other_item, other):
			return false
	return true


## True if two convex shapes overlap (no line separates them).
static func overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for shape: PackedVector2Array in [a, b]:
		for i in shape.size():
			var axis := (shape[(i + 1) % shape.size()] - shape[i]).orthogonal()
			if _max(a, axis) <= _min(b, axis) or _max(b, axis) <= _min(a, axis):
				return false
	return true


## True if the wall on an edge runs through the shape.
static func crosses(shape: PackedVector2Array, edge: Vector3i) -> bool:
	var ends := WallEdge.corners(edge)
	var a := HouseSpace.corner(ends[0])
	var b := HouseSpace.corner(ends[1])
	var thin := (b - a).orthogonal().normalized() * 0.01
	return overlap(shape, PackedVector2Array([a - thin, b - thin, b + thin, a + thin]))


static func _min(shape: PackedVector2Array, axis: Vector2) -> float:
	var found := INF
	for point in shape:
		found = minf(found, point.dot(axis))
	return found


static func _max(shape: PackedVector2Array, axis: Vector2) -> float:
	var found := -INF
	for point in shape:
		found = maxf(found, point.dot(axis))
	return found
