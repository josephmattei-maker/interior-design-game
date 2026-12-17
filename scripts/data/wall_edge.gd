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


## Every edge of a group of tiles, inside ones included, each once.
static func all(tiles: Array[Vector2i]) -> Array[Vector3i]:
	var edges: Dictionary[Vector3i, bool] = {}
	for tile in tiles:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			edges[of_tile(tile, side)] = true
	return edges.keys() as Array[Vector3i]


## The two tiles an edge separates: the one with the lower x or z first.
static func tiles_beside(edge: Vector3i) -> Array[Vector2i]:
	var high := Vector2i(edge.x, edge.y)
	var back := Vector2i.UP if edge.z == Axis.X else Vector2i.LEFT
	return [high + back, high]


## The edge closest to a position given in tiles (1.5 is the middle of the second tile).
static func nearest(position: Vector2) -> Vector3i:
	var tile := Vector2i(position.floor())
	var inside := position - Vector2(tile)
	var distances := {
		SIDE_LEFT: inside.x, SIDE_TOP: inside.y,
		SIDE_RIGHT: 1.0 - inside.x, SIDE_BOTTOM: 1.0 - inside.y,
	}
	var best: Side = SIDE_LEFT
	for side: Side in distances:
		if distances[side] < distances[best]:
			best = side
	return of_tile(tile, best)


## Joins edges that continue each other into straight runs: [first edge, length] pairs.
static func runs(edges: Array[Vector3i]) -> Array[Array]:
	var present: Dictionary[Vector3i, bool] = {}
	for edge in edges:
		present[edge] = true
	var found: Array[Array] = []
	for edge in edges:
		if present.has(edge - step(edge)):
			continue
		var length := 1
		while present.has(edge + step(edge) * length):
			length += 1
		found.append([edge, length])
	return found


## Add this to an edge to get the next one along the same line.
static func step(edge: Vector3i) -> Vector3i:
	return Vector3i(1, 0, 0) if edge.z == Axis.X else Vector3i(0, 1, 0)


## The whole straight wall an edge belongs to: it ends where the wall stops, turns or is crossed.
static func straight_run(walls: Dictionary, edge: Vector3i) -> Array[Vector3i]:
	var along := step(edge)
	var first := edge
	var last := edge
	while walls.has(first - along) and not _crossed(walls, first):
		first -= along
	while walls.has(last + along) and not _crossed(walls, last + along):
		last += along
	var run: Array[Vector3i] = []
	for i in (last.x - first.x) + (last.y - first.y) + 1:
		run.append(first + along * i)
	return run


## True if another wall meets the corner where this edge starts.
static func _crossed(walls: Dictionary, edge: Vector3i) -> bool:
	if edge.z == Axis.X:
		return walls.has(Vector3i(edge.x, edge.y, Axis.Z)) or walls.has(Vector3i(edge.x, edge.y - 1, Axis.Z))
	return walls.has(Vector3i(edge.x, edge.y, Axis.X)) or walls.has(Vector3i(edge.x - 1, edge.y, Axis.X))
