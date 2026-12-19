# Works out where an item would go for the mouse ray, and whether it may go there.
class_name Placer
extends RefCounted

## Small props sit on a finer grid than furniture.
const PROP_STEP := 0.1

var data: HouseData
var view: HouseView
var roof: HouseRoof
var floor_index := 0
## The land that may be built on; null allows everywhere.
var plots: Plots
## Turned off by the snap switch, the N key or holding Alt.
var snapping := true
## While moving a window by a spot other than its middle: along the wall and up, in meters.
var grab := Vector2.ZERO


## The object as it would be placed, and whether that is allowed: {object, valid}. Empty if the
## ray points at nothing the item could go on. ignore lists objects that are being moved.
func candidate(item: ItemDef, origin: Vector3, direction: Vector3, rotation: float,
		extra: Dictionary[int, PlacedObject] = {}, ignore: Array[int] = []) -> Dictionary:
	var object := PlacedObject.new()
	object.item_id = item.id
	object.rotation = rotation
	var others := data.get_floor(floor_index).objects.duplicate()
	others.merge(extra, true)
	match item.placement_type:
		ItemDef.PlacementType.WALL_MOUNTED, ItemDef.PlacementType.IN_WALL:
			return _on_wall(item, object, origin, direction, others, ignore)
		ItemDef.PlacementType.SURFACE:
			return _on_surface(item, object, origin, direction, others, ignore)
	if item.placement_type == ItemDef.PlacementType.FLOOR and not item.stairs and roof != null \
			and roof.visible:
		var hit := roof.pick(origin, direction)
		if not hit.is_empty():
			return _on_roof(item, object, hit.point, others, ignore)
	var point: Variant = _ground_hit(origin, direction, view.floor_top(floor_index))
	if point == null:
		return {}
	object.position = Vector2(point.x, point.z)
	if snapping:
		object.position = PlacementRules.snap(item, object.position, rotation)
	if item.placement_type == ItemDef.PlacementType.FLOOR:
		var anchor: Variant = floor_point(origin, direction)
		settle(item, object, Vector2(anchor.x, anchor.z))
	_onto_your_land(item, object)
	if item.placement_type == ItemDef.PlacementType.CEILING:
		object.height = item.mount_height
		var indoors := data.get_floor(floor_index).tiles.has(HouseSpace.cell_at(object.position))
		return {"object": object, "valid": indoors}
	return {"object": object,
			"valid": PlacementRules.floor_fits(data, floor_index, object, others, ignore)}


func _on_roof(item: ItemDef, object: PlacedObject, point: Vector3,
		others: Dictionary[int, PlacedObject], ignore: Array[int]) -> Dictionary:
	object.on_roof = true
	object.position = Vector2(point.x, point.z)
	if snapping:
		object.position = PlacementRules.snap(item, object.position, object.rotation)
	_onto_your_land(item, object)
	return {"object": object, "valid": roof.height_under(object.position) > 0.0
			and PlacementRules.floor_fits(data, floor_index, object, others, ignore)}


## Where on the floor the pointer means. On the inner face of a wall that is the foot of the wall,
## not the hidden ground behind it. null if the ray meets neither.
func floor_point(origin: Vector3, direction: Vector3) -> Variant:
	var height := view.floor_top(floor_index)
	var ground: Variant = _ground_hit(origin, direction, height)
	var face := view.pick_face(floor_index, origin, direction)
	if face.is_empty() \
			or (ground != null and origin.distance_to(ground) <= origin.distance_to(face.point)):
		return ground
	var edge: Vector3i = face.edge
	var start := HouseSpace.corner(Vector2i(edge.x, edge.y))
	var point := Vector3(face.point.x, height, face.point.z)
	if edge.z == WallEdge.Axis.X:
		point.z = start.y + face.side * 0.05
	else:
		point.x = start.x + face.side * 0.05
	var indoors := data.get_floor(floor_index).tiles.has(HouseSpace.cell_at(Vector2(point.x, point.z)))
	return point if indoors or ground == null else ground


## Slides a floor object out of any wall, onto the side the pointer is on, so it sits flush in
## corners instead of being refused or landing outside.
func settle(item: ItemDef, object: PlacedObject, anchor: Vector2) -> void:
	var walls := data.get_floor(floor_index).walls
	var half := PlacementRules.half_size(item) - Vector2.ONE * PlacementRules.SLACK
	var reach := Vector2.ZERO
	for point in PlacementRules.corners(Vector2.ZERO, half, object.rotation):
		reach = reach.max(point)
	reach += Vector2.ONE * PlacementRules.SLACK
	# The nearest wall in the way first, so the end of a side wall never throws it far.
	for attempt in 6:
		var shape := PlacementRules.corners(object.position, half, object.rotation)
		var low := HouseSpace.cell_at(anchor.min(object.position - reach))
		var high := HouseSpace.cell_at(anchor.max(object.position + reach))
		var best := Vector2.ZERO
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for edge: Vector3i in [Vector3i(x, y, WallEdge.Axis.X), Vector3i(x, y, WallEdge.Axis.Z)]:
					if not walls.has(edge):
						continue
					var ends := WallEdge.corners(edge)
					var a := HouseSpace.corner(ends[0])
					var b := HouseSpace.corner(ends[1])
					if not PlacementRules.crosses(shape, edge) and Geometry2D.segment_intersects_segment(
							anchor, object.position, a, b) == null:
						continue
					var push := Vector2.ZERO
					if edge.z == WallEdge.Axis.X:
						push.y = maxf(0.0, a.y + reach.y - object.position.y) if anchor.y > a.y \
								else minf(0.0, a.y - reach.y - object.position.y)
					else:
						push.x = maxf(0.0, a.x + reach.x - object.position.x) if anchor.x > a.x \
								else minf(0.0, a.x - reach.x - object.position.x)
					if not push.is_zero_approx() and (best.is_zero_approx() or push.length() < best.length()):
						best = push
		if best.is_zero_approx():
			return
		object.position += best


# Slides a thing that hangs over the edge of your land back onto it, so the last strip of a plot
# can be built on.
func _onto_your_land(item: ItemDef, object: PlacedObject) -> void:
	if plots == null or not plots.has_point(object.position - _pull(item, object)):
		return
	object.position -= _pull(item, object)


# How far the footprint sticks out past your land, along each ground axis.
func _pull(item: ItemDef, object: PlacedObject) -> Vector2:
	var half := PlacementRules.half_size(item) - Vector2.ONE * PlacementRules.SLACK
	var reach := Vector2.ZERO
	for point in PlacementRules.corners(Vector2.ZERO, half, object.rotation):
		reach = reach.max(point)
	var pull := Vector2.ZERO
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var tip := object.position + way * reach
		if plots.has_point(tip):
			continue
		var along := (tip + plots.lot.size_m() / 2.0).dot(way.abs()) / plots.lot.tile_size
		var over := along - floorf(along) if way.x + way.y > 0.0 else ceilf(along) - along
		pull += way * (over * plots.lot.tile_size + PlacementRules.SLACK)
	return pull


func _ground_hit(origin: Vector3, direction: Vector3, height: float) -> Variant:
	return Plane(Vector3.UP, height).intersects_ray(origin, direction)


func _on_surface(item: ItemDef, object: PlacedObject, origin: Vector3, direction: Vector3,
		others: Dictionary[int, PlacedObject], ignore: Array[int]) -> Dictionary:
	var best_distance := INF
	for parent: PlacedObject in others.values():
		var parent_item := Catalog.get_item(parent.item_id)
		if ignore.has(parent.id) or parent_item.surfaces.is_empty():
			continue
		var base := view.floor_top(floor_index)
		if parent.on_roof and roof != null:
			base = roof.height_under(parent.position)
		for surface in parent_item.surfaces:
			var height := parent.height + surface.position.y
			var point: Variant = _ground_hit(origin, direction, base + height)
			if point == null or origin.distance_to(point) >= best_distance:
				continue
			var local := (Vector2(point.x, point.z) - parent.position) \
					.rotated(deg_to_rad(parent.rotation))
			var area := Rect2(surface.position.x, surface.position.z, surface.size.x, surface.size.z)
			if not area.has_point(local):
				continue
			if snapping:
				local = local.snappedf(PROP_STEP).clamp(area.position, area.end)
			best_distance = origin.distance_to(point)
			object.parent_id = parent.id
			object.on_roof = parent.on_roof
			object.height = height
			object.position = parent.position + local.rotated(-deg_to_rad(parent.rotation))
	if best_distance == INF:
		return {}
	var mine := minf(item.size.x, item.size.z) / 2.0
	for other: PlacedObject in others.values():
		if other.parent_id != object.parent_id or ignore.has(other.id):
			continue
		var theirs := Catalog.get_item(other.item_id)
		if absf(other.height - object.height) < 0.05 and other.position.distance_to(object.position) \
				< mine + minf(theirs.size.x, theirs.size.z) / 2.0 - 0.02:
			return {"object": object, "valid": false}
	return {"object": object, "valid": true}


func _on_wall(item: ItemDef, object: PlacedObject, origin: Vector3, direction: Vector3,
		others: Dictionary[int, PlacedObject], ignore: Array[int]) -> Dictionary:
	var face := view.pick_face(floor_index, origin, direction)
	if face.is_empty():
		return {}
	var edge: Vector3i = face.edge
	var along_x := edge.z == WallEdge.Axis.X
	var point: Vector3 = face.point
	var start := HouseSpace.corner(Vector2i(edge.x, edge.y))
	var from := ((point.x - start.x if along_x else point.z - start.y) - grab.x) / HouseSpace.cell
	# The first edge the item covers, with the item centered on the mouse.
	var wanted := roundi(from - item.footprint.x / 2.0)
	object.side = face.side
	object.height = _wall_height_for(item, edge, point, origin, direction)
	var normal := Vector2(0.0, face.side) if along_x else Vector2(face.side, 0.0)
	object.rotation = fposmod(rad_to_deg(atan2(normal.x, normal.y)), 360.0)
	# Near a corner or the end of a wall, slide along it until it fits, still under the pointer.
	var shifts := range(1 - item.footprint.x, 1)
	shifts.sort_custom(func(a: int, b: int) -> bool: return absi(a - wanted) < absi(b - wanted))
	for shift: int in [wanted] + shifts:
		_put_on_wall(item, object, edge + WallEdge.step(edge) * shift, normal)
		if _wall_fits(item, object, others, ignore):
			return {"object": object, "valid": true}
	_put_on_wall(item, object, edge + WallEdge.step(edge) * wanted, normal)
	return {"object": object, "valid": false}


func _put_on_wall(item: ItemDef, object: PlacedObject, first: Vector3i, normal: Vector2) -> void:
	object.edge = first
	object.position = HouseSpace.corner(Vector2i(first.x, first.y)) \
			+ Vector2(WallEdge.step(first).x, WallEdge.step(first).y) \
			* item.footprint.x * HouseSpace.cell / 2.0
	if item.placement_type == ItemDef.PlacementType.WALL_MOUNTED:
		object.position += normal * (view.look.wall_thickness + item.size.z) / 2.0


## True if an object already on a wall, as changed, would still fit there.
func candidate_fits(item: ItemDef, object: PlacedObject, ignore: Array[int]) -> bool:
	return _wall_fits(item, object, data.get_floor(floor_index).objects, ignore)


## How high up the wall a window or hanging item goes: its middle follows the mouse, in steps
## of 10 cm. Doors and arches stay on the floor.
func _wall_height_for(item: ItemDef, edge: Vector3i, hit: Vector3, origin: Vector3,
		direction: Vector3) -> float:
	if not slides(item):
		return item.mount_height
	var at: Variant = wall_hit(edge, origin, direction)
	var wanted: float = (at.y if at != null else hit.y) - view.floor_top(floor_index) \
			- item.size.y / 2.0 - grab.y
	if snapping:
		wanted = snappedf(wanted, PROP_STEP)
	return clampf(wanted, 0.1, maxf(0.1, highest_bottom(item)))


## Where a ray meets the plane of a wall. It does so even above a wall that the view has cut
## down, which is how a window can be dragged up.
func wall_hit(edge: Vector3i, origin: Vector3, direction: Vector3) -> Variant:
	var corner := HouseSpace.corner(Vector2i(edge.x, edge.y))
	var plane := Plane(Vector3.BACK, corner.y) if edge.z == WallEdge.Axis.X \
			else Plane(Vector3.RIGHT, corner.x)
	return plane.intersects_ray(origin, direction)


## True for windows and hanging items, which can be put at any height. Doors and arches reach
## the floor, so they cannot.
static func slides(item: ItemDef) -> bool:
	return item.mount_height > 0.0 and not item.arched


## The highest the bottom of an item can go with its top still under the cap of the wall.
func highest_bottom(item: ItemDef) -> float:
	return view.wall_height(floor_index) - view.look.cap_height - item.size.y


func _wall_fits(item: ItemDef, object: PlacedObject, others: Dictionary[int, PlacedObject],
		ignore: Array[int]) -> bool:
	var story := data.get_floor(floor_index)
	var step := WallEdge.step(object.edge)
	var inside := item.placement_type == ItemDef.PlacementType.IN_WALL
	var top := object.height + item.size.y
	if inside and top > view.wall_height(floor_index) - view.look.cap_height + 0.001:
		return false
	for i in item.footprint.x:
		var edge := object.edge + step * i
		# A wall cut low by the view, or a half wall, still takes a door; a wall item needs the room.
		if not story.walls.has(edge) or (not inside and view.height_of(floor_index, edge) < top - 0.01):
			return false
		# No wall may join from the side in the middle of the item.
		if i > 0:
			var x := edge.x
			var y := edge.y
			var joins := [Vector3i(x, y, WallEdge.Axis.Z), Vector3i(x, y - 1, WallEdge.Axis.Z)] \
					if edge.z == WallEdge.Axis.X \
					else [Vector3i(x, y, WallEdge.Axis.X), Vector3i(x - 1, y, WallEdge.Axis.X)]
			if joins.any(func(join: Vector3i) -> bool: return story.walls.has(join)):
				return false
	for other: PlacedObject in others.values():
		if other.side == 0 or ignore.has(other.id) or other.edge.z != object.edge.z:
			continue
		var theirs := Catalog.get_item(other.item_id)
		var cuts := theirs.placement_type == ItemDef.PlacementType.IN_WALL
		# Mounted things on opposite faces never meet; holes go right through.
		if not inside and not cuts and other.side != object.side:
			continue
		var offset := Vector2i(other.edge.x - object.edge.x, other.edge.y - object.edge.y)
		var across := offset.y if object.edge.z == WallEdge.Axis.X else offset.x
		var along := offset.x if object.edge.z == WallEdge.Axis.X else offset.y
		if across == 0 and along < item.footprint.x and along + theirs.footprint.x > 0 \
				and object.height < other.height + theirs.size.y \
				and other.height < top:
			return false
	return not inside or item.mount_height > 0.0 or _doorway_clear(item, object, others, ignore)


## A door needs free floor on both sides.
func _doorway_clear(item: ItemDef, object: PlacedObject, others: Dictionary[int, PlacedObject],
		ignore: Array[int]) -> bool:
	var half := Vector2(item.footprint.x * HouseSpace.cell / 2.0 - 0.05, 0.45)
	var turn := 0.0 if object.edge.z == WallEdge.Axis.X else 90.0
	var clear := PlacementRules.corners(object.position, half, turn)
	for other: PlacedObject in others.values():
		var theirs := Catalog.get_item(other.item_id)
		if ignore.has(other.id) or theirs.flat or other.parent_id != 0 or other.on_roof \
				or theirs.placement_type != ItemDef.PlacementType.FLOOR:
			continue
		if PlacementRules.overlap(clear, PlacementRules.corners(other.position,
				PlacementRules.half_size(theirs), other.rotation)):
			return false
	return true
