# Where a picked-up room lands: moved by a number of cells, or turned a quarter turn about a
# corner of the grid. Works out the new place of cells, wall edges and points in the world.
class_name RoomTransform
extends RefCounted

## Cells moved along x and y.
var offset := Vector2i.ZERO
## The grid corner a turn is about.
var pivot := Vector2i.ZERO
## Clockwise quarter turns seen from above: 0 none, 1 clockwise, 3 anticlockwise.
var quarters := 0


static func shift(by: Vector2i) -> RoomTransform:
	var made := RoomTransform.new()
	made.offset = by
	return made


static func turn(about: Vector2i, clockwise: bool) -> RoomTransform:
	var made := RoomTransform.new()
	made.pivot = about
	made.quarters = 1 if clockwise else 3
	return made


## The corner at the middle of these cells, which a room turns about.
static func middle_of(cells: Array[Vector2i]) -> Vector2i:
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for cell in cells:
		low = low.min(cell)
		high = high.max(cell + Vector2i.ONE)
	return (low + high) / 2


func cell(from: Vector2i) -> Vector2i:
	var at := from
	for i in quarters:
		at = Vector2i(pivot.x + pivot.y - at.y - 1, pivot.y - pivot.x + at.x)
	return at + offset


## The edge a wall edge lands on.
func edge(from: Vector3i) -> Vector3i:
	var at := from
	for i in quarters:
		if at.z == WallEdge.Axis.X:
			at = Vector3i(pivot.x + pivot.y - at.y, pivot.y - pivot.x + at.x, WallEdge.Axis.Z)
		else:
			at = Vector3i(pivot.x + pivot.y - at.y - 1, pivot.y - pivot.x + at.x, WallEdge.Axis.X)
	return at + Vector3i(offset.x, offset.y, 0)


## The first of the edges an item along a wall covers, after the turn.
func first_edge(from: Vector3i, length: int) -> Vector3i:
	var first := Vector3i(1 << 20, 1 << 20, 0)
	for i in length:
		var landed := edge(from + WallEdge.step(from) * i)
		if landed.x < first.x or (landed.x == first.x and landed.y < first.y):
			first = landed
	return first


## True if a wall's two sides swap places, so its low and high styles trade.
func swaps_sides(from: Vector3i) -> bool:
	var swapped := false
	var axis := from.z
	for i in quarters:
		swapped = swapped != (axis == WallEdge.Axis.X)
		axis = WallEdge.Axis.Z if axis == WallEdge.Axis.X else WallEdge.Axis.X
	return swapped


## A point on the ground, in meters.
func point(from: Vector2) -> Vector2:
	var around := HouseSpace.corner(pivot)
	var at := from
	for i in quarters:
		var away := at - around
		at = around + Vector2(-away.y, away.x)
	return at + Vector2(offset) * HouseSpace.cell


## Degrees added to the way things face.
func degrees() -> float:
	return -90.0 * quarters
