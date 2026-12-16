# Names tile edges. An edge is Vector3i(x, y, axis): it starts at grid corner (x, y)
# and runs one tile along x or along z. Two neighboring tiles share the same edge.
class_name WallEdge
extends RefCounted

enum Axis { X, Z }


## The edge on one side of a tile. SIDE_TOP is towards -z, SIDE_LEFT towards -x.
static func of_tile(tile: Vector2i, side: Side) -> Vector3i:
	match side:
		SIDE_TOP:
			return Vector3i(tile.x, tile.y, Axis.X)
		SIDE_BOTTOM:
			return Vector3i(tile.x, tile.y + 1, Axis.X)
		SIDE_LEFT:
			return Vector3i(tile.x, tile.y, Axis.Z)
		_:
			return Vector3i(tile.x + 1, tile.y, Axis.Z)


## The two grid corners an edge joins.
static func corners(edge: Vector3i) -> Array[Vector2i]:
	var start := Vector2i(edge.x, edge.y)
	var step := Vector2i.RIGHT if edge.z == Axis.X else Vector2i.DOWN
	return [start, start + step]


## The edges around the outside of a group of tiles.
static func outline(tiles: Array[Vector2i]) -> Array[Vector3i]:
	# An edge inside the group is met twice, once from each side.
	var times_met: Dictionary[Vector3i, int] = {}
	for tile in tiles:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var edge := of_tile(tile, side)
			times_met[edge] = times_met.get(edge, 0) + 1
	var edges: Array[Vector3i] = []
	for edge in times_met:
		if times_met[edge] == 1:
			edges.append(edge)
	return edges
