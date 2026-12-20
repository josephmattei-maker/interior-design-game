# Where people can walk: a navigation mesh of one-meter squares along the streets. The pavements
# are one region and the carriageway another that costs far more, so paths cross a road only to
# get to the other side.
class_name WalkMap
extends Node3D

const CELL := 1.0
const ROAD_COST := 12.0

var _plan: TownPlan


func build(plan: TownPlan) -> void:
	_plan = plan
	var cells: Dictionary[Vector2i, bool] = {}
	# True for the squares of the carriageway.
	for street in plan.streets:
		var half := street.width / 2.0 + street.pavement
		var last := street.points.size() - 1
		# Twice between points: at about a meter apart they can step over a row of squares.
		for i in last * 2 + 1:
			var at := street.points[i / 2].lerp(street.points[mini(i / 2 + 1, last)], 0.5 * (i % 2))
			var side := street.ways[i / 2].orthogonal()
			var out := -half + 0.25
			while out <= half - 0.25:
				var cell := Vector2i(((at + side * out) / CELL).floor())
				cells[cell] = cells.get(cell, false) \
						or plan.on_road((Vector2(cell) + Vector2(0.5, 0.5)) * CELL, null)
				out += CELL / 2.0
	_region(cells, false, 1.0)
	_region(cells, true, ROAD_COST)


## The way from one spot to another, as points on the ground. Empty until the map is ready.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var query := NavigationPathQueryParameters3D.new()
	query.map = get_world_3d().navigation_map
	query.start_position = _point(from)
	query.target_position = _point(to)
	# Across town is far more squares than the search looks through unless told to.
	query.path_search_max_polygons = 0
	var result := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(query, result)
	var flat := PackedVector2Array()
	for point in result.path:
		flat.append(Vector2(point.x, point.z))
	return flat


func ready_to_use() -> bool:
	var map := get_world_3d().navigation_map
	return NavigationServer3D.map_get_iteration_id(map) > 0 \
			and NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO).is_valid()


func _point(at: Vector2) -> Vector3:
	return Vector3(at.x, Terrain.height(at.x, at.y), at.y)


func _region(cells: Dictionary[Vector2i, bool], road: bool, cost: float) -> void:
	var mesh := NavigationMesh.new()
	var corners: Dictionary[Vector2i, int] = {}
	var vertices := PackedVector3Array()
	var polygons: Array[PackedInt32Array] = []
	for cell: Vector2i in cells:
		if cells[cell] != road:
			continue
		var polygon := PackedInt32Array()
		for corner: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i.ONE, Vector2i(0, 1)]:
			var at := cell + corner
			if not corners.has(at):
				corners[at] = vertices.size()
				vertices.append(_point(Vector2(at) * CELL))
			polygon.append(corners[at])
		polygons.append(polygon)
	mesh.vertices = vertices
	for polygon in polygons:
		mesh.add_polygon(polygon)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	region.travel_cost = cost
	add_child(region)
