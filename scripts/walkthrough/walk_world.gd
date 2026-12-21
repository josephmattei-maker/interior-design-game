# What the walker bumps into and where the floor is: the house seen from above as a list of boxes
# (walls, furniture, stairwell railings, closed doors), plus the stairs that carry you up and down.
# Built once when the walkthrough starts, because nothing changes while you walk.
class_name WalkWorld
extends RefCounted

## Where a wall piece is solid: a box on the ground plan, turned by `turn` radians.
class Box extends RefCounted:
	var centre := Vector2.ZERO
	var half := Vector2.ONE
	var turn := 0.0
	## The door that fills this box when closed, or 0 if it is always solid.
	var door := 0

## A staircase: the lower story, the ground area it covers and the way up.
class Ramp extends RefCounted:
	var low := 0
	var area := Rect2()
	## Unit direction on the ground that leads to the top.
	var up := Vector2.DOWN

## A model standing in the house, with its measured heights.
class Solid extends RefCounted:
	var field: WalkShapes.Field
	## Turns a ground offset from the middle into model space.
	var into := Basis.IDENTITY
	var mirrored := false
	var centre := Vector2.ZERO
	## Height of the model's feet, and a circle that holds all of it.
	var base := 0.0
	var reach := 0.0

## Things walked straight through: potted plants, bushes and flowers.
const SOFT: Array[StringName] = [&"shrub", &"rose_bush", &"hydrangea", &"lavender",
		&"sunflowers", &"grass_clump", &"vegetable_bed", &"topiary", &"flower_bed", &"planter", &"herb_planter"]
## Only the trunk of a tree is solid.
const TREE_TRUNK := 0.22
## Things in a neighbour's garden lower than this are stepped over.
const YARD_SOLID_HEIGHT := 0.6
## Walls of fences are thinner than house walls.
const FENCE_THICKNESS := 0.12
## Doors this high or higher off the floor are windows and never open.
const WINDOW_SILL := 0.5
## The railing round a stairwell upstairs.
const RAIL_THICKNESS := 0.1
## Outdoor boxes are looked up in squares of ground this wide.
const SQUARE := 8.0

var _data: HouseData
var _house: HouseView
var _look: HouseLook
var _boxes: Array[Array] = []
var _solids: Array[Array] = [[], []]
var _ramps: Array[Ramp] = []
# How far the walker may go out of doors, and what stands out there.
var _outside := Rect2()
var _yard: Array[Box] = []
## Where the town has been moved to, while a client's lot is under the build grid. Applied to
## outdoor boxes as they are added.
var shift := Transform2D.IDENTITY
## People about, who are bumped into where they stand now.
var people: Array[Townsperson] = []
## Parked cars, which are walked round where they stand now.
var cars: Array[Vehicle] = []
# The same outdoor boxes by square of ground, so a whole town costs no more than a garden.
var _near: Dictionary[Vector2i, Array] = {}


func _init(data: HouseData, house: HouseView, look: HouseLook) -> void:
	_data = data
	_house = house
	_look = look
	rebuild()


## Reads the whole house again.
func rebuild() -> void:
	_boxes.clear()
	_solids.clear()
	_ramps.clear()
	_outside = Rect2(-HouseSpace.half_lot, HouseSpace.half_lot * 2.0).grow(-0.3)
	for floor_index in HouseData.MAX_FLOORS:
		_boxes.append([])
		_solids.append([])
	for floor_index in HouseData.MAX_FLOORS - 1:
		_add_ramps(floor_index)
	for floor_index in HouseData.MAX_FLOORS:
		_add_walls(floor_index)
		_add_furniture(floor_index)
		_add_rails(floor_index)


## A post or tree trunk out of doors.
func add_post(at: Vector2, radius: float) -> void:
	var box := Box.new()
	box.centre = at
	box.half = Vector2.ONE * radius
	add_box(box)


## Something solid out of doors, on the ground.
func add_box(box: Box) -> void:
	box.centre = shift * box.centre
	box.turn += shift.get_rotation()
	_yard.append(box)
	_index(box)


func _index(box: Box) -> void:
	var reach := Vector2.ONE * (box.half.length() + 1.0)
	var low := Vector2i(((box.centre - reach) / SQUARE).floor())
	var high := Vector2i(((box.centre + reach) / SQUARE).floor())
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var square := Vector2i(x, y)
			if not _near.has(square):
				_near[square] = []
			_near[square].append(box)


# Everything solid that could touch a circle at this spot.
func _about(position: Vector2, floor_index: int) -> Array:
	if floor_index != 0:
		return _boxes[floor_index]
	return _boxes[0] + _near.get(Vector2i((position / SQUARE).floor()), [])


# Plants are walked through, planted boxes included.
func _soft(item: ItemDef) -> bool:
	return item.category == "Plants" or SOFT.has(item.id) or String(item.id).ends_with("_garden_box")


## A model in a neighbour's garden. turn is in radians on the ground plan.
func add_outdoor_prop(item: ItemDef, at: Vector2, turn: float, size: float) -> void:
	if item == null or item.flat or item.size.y * size < YARD_SOLID_HEIGHT \
			or _soft(item):
		return
	if String(item.id).contains("tree"):
		add_post(at, TREE_TRUNK * size)
		return
	var box := Box.new()
	box.centre = at
	box.turn = turn
	box.half = Vector2(item.size.x, item.size.z) * size / 2.0
	add_box(box)


## The story and feet height a walker at this spot stands on. Walking onto stairs from below
## starts the climb, walking into the stairwell from upstairs starts going down, and walking off
## either end lands on that end's story. `ramp` is the stairs the walker was on, or null.
func stand(position: Vector2, floor_index: int, ramp: Ramp) -> Dictionary:
	for candidate in _ramps:
		if (candidate.low == floor_index or candidate.low == floor_index - 1) \
				and candidate.area.has_point(position):
			return {"floor": candidate.low, "y": _climb_height(candidate, position), "ramp": candidate}
	if ramp != null:
		floor_index = ramp.low + (1 if _progress(ramp, position) > 0.5 else 0)
	var y := _house.floor_top(floor_index)
	# Off the floors the ground story follows the lie of the land.
	if floor_index == 0 and not _data.get_floor(0).tiles.has(HouseSpace.cell_at(position)):
		y = Terrain.height(position.x, position.y)
	return {"floor": floor_index, "y": y, "ramp": null}


## The story whose walls and things are at the walker's height at this spot: the one stood on,
## and on the upper half of a staircase the one above, so nothing under the landing is in the way.
func solid_story(position: Vector2, floor_index: int, ramp: Ramp) -> int:
	var spot := stand(position, floor_index, ramp)
	var on: Ramp = spot["ramp"]
	if on == null:
		return spot["floor"]
	return on.low + (1 if _progress(on, position) > 0.5 else 0)


## Lets the walker out as far as the road and its pavements.
func open_to(area: Rect2) -> void:
	_outside = _outside.merge(area)


## True if there is floor to stand on: ground on the ground story, a tile above it.
func has_floor(position: Vector2, floor_index: int) -> bool:
	if floor_index == 0:
		return _outside.has_point(position)
	return _data.get_floor(floor_index).tiles.has(HouseSpace.cell_at(position))


## Pushes a circle out of everything solid on a story. Doors in `open` count as air. People
## are only solid to bodies: a camera or a parked bicycle takes no notice of them.
func push_out(position: Vector2, radius: float, floor_index: int,
		open: Dictionary[int, bool], with_people := false) -> Vector2:
	# A few passes, because getting out of one box can push you into the next.
	var boxes := _about(position, floor_index)
	for _pass in 3:
		for box: Box in boxes:
			if box.door != 0 and open.get(box.door, false):
				continue
			position += _push(box, position, radius)
	if with_people and floor_index == 0:
		for car in cars:
			var box := Box.new()
			box.centre = car.at
			box.half = car.half_size
			box.turn = -car.yaw
			position += _push(box, position, radius)
		for person in people:
			var away := position - person.at()
			var room := radius + Townsperson.RADIUS
			if person.is_visible_in_tree() and away.length() < room:
				position = person.at() + away.normalized() * room
	return position


## True if the circle touches the box of a door, so the door must not close on it.
func touches_door(door: int, position: Vector2, radius: float, floor_index: int) -> bool:
	for box: Box in _boxes[floor_index]:
		if door != 0 and box.door == door and _push(box, position, radius) != Vector2.ZERO:
			return true
	return false


## How far up a set of stairs a spot is, 0 at the bottom and 1 at the top.
func _progress(ramp: Ramp, position: Vector2) -> float:
	var length := absf(ramp.area.size.dot(ramp.up))
	var start := ramp.area.get_center() - ramp.up * length / 2.0
	return clampf((position - start).dot(ramp.up) / length, 0.0, 1.0)


func _climb_height(ramp: Ramp, position: Vector2) -> float:
	return lerpf(_house.floor_top(ramp.low), _house.floor_top(ramp.low + 1),
			_progress(ramp, position))


# How far a circle has to move to leave a box, or zero if it does not touch it.
func _push(box: Box, position: Vector2, radius: float) -> Vector2:
	var local := (position - box.centre).rotated(-box.turn)
	var nearest := local.clamp(-box.half, box.half)
	var away := local - nearest
	var distance := away.length()
	if distance >= radius:
		return Vector2.ZERO
	var out: Vector2
	if distance > 0.0001:
		out = away / distance * (radius - distance)
	else:
		# The middle is inside the box, so leave by the nearest side.
		var depth := box.half - local.abs()
		if depth.x < depth.y:
			out = Vector2((1.0 if local.x >= 0.0 else -1.0) * (depth.x + radius), 0.0)
		else:
			out = Vector2(0.0, (1.0 if local.y >= 0.0 else -1.0) * (depth.y + radius))
	return out.rotated(box.turn)


func _add_ramps(floor_index: int) -> void:
	for opening in Stairs.openings(_data, floor_index + 1):
		var cells: Array[Vector2i] = []
		cells.assign(opening.cells)
		var low := cells[0]
		var high := cells[0]
		for cell in cells:
			low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
			high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
		var ramp := Ramp.new()
		ramp.low = floor_index
		ramp.area = Rect2(HouseSpace.corner(low), Vector2(high - low + Vector2i.ONE) * HouseSpace.cell)
		ramp.up = Vector2(opening.exit).normalized()
		_ramps.append(ramp)


func _add_walls(floor_index: int) -> void:
	var story := _data.get_floor(floor_index)
	var doorways := _doorways(story)
	var arches := _arch_gaps(story)
	# Edges that are solid in the same way (same thickness, same door) join into one long box.
	# Separate boxes per edge would leave seams that push you sideways along a wall.
	var groups: Dictionary[Vector2, Array] = {}
	for edge: Vector3i in story.walls:
		var door: Array = doorways.get(edge, [])
		if (not door.is_empty() and door[1]) or arches.has(edge):
			continue
		var wall: HouseWall = story.walls[edge]
		var item := Catalog.get_item(wall.kind) as WallItemDef
		var thick := _look.wall_thickness
		if item != null and item.shape == WallItemDef.Shape.FENCE:
			thick = FENCE_THICKNESS
		elif item != null and item.shape == WallItemDef.Shape.STONE:
			thick = _look.stone_thickness
		var key := Vector2(thick, door[0] if not door.is_empty() else 0)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(edge)
	for key in groups:
		var edges: Array[Vector3i] = []
		edges.assign(groups[key])
		for run in WallEdge.runs(edges):
			_add_run_box(floor_index, run[0], run[1], key.x, int(key.y))


# One box along a straight run of edges, long enough to close the corners.
func _add_run_box(floor_index: int, first: Vector3i, length: int, thick: float, door: int) -> void:
	var box := Box.new()
	var along := Vector2(1, 0) if first.z == WallEdge.Axis.X else Vector2(0, 1)
	box.centre = HouseSpace.corner(Vector2i(first.x, first.y)) + along * length * HouseSpace.cell / 2.0
	var long := length * HouseSpace.cell / 2.0 + thick / 2.0
	box.half = Vector2(long, thick / 2.0) if first.z == WallEdge.Axis.X else Vector2(thick / 2.0, long)
	box.door = door
	_boxes[floor_index].append(box)


## For every wall edge that has a door, window or archway in it: [object id, never solid].
## Windows stay solid; doors are solid until they open, and the box keeps the door's id so the
## walker can tell.
func _doorways(story: FloorData) -> Dictionary[Vector3i, Array]:
	var found: Dictionary[Vector3i, Array] = {}
	for object: PlacedObject in story.objects.values():
		var item := Catalog.get_item(object.item_id)
		if item == null or item.placement_type != ItemDef.PlacementType.IN_WALL:
			continue
		var is_door := item.arched or (WalkDoors.KINDS.has(item.id) and object.height < WINDOW_SILL)
		for i in item.footprint.x:
			var edge := object.edge + WallEdge.step(object.edge) * i
			# An archway never closes, a window never opens, and a door closes until it is opened.
			found[edge] = [0 if item.arched else (object.id if is_door else 0), item.arched]
	return found


## Edges an arch wall opens in the middle of its run.
func _arch_gaps(story: FloorData) -> Dictionary[Vector3i, bool]:
	var gaps: Dictionary[Vector3i, bool] = {}
	var arch_edges: Array[Vector3i] = []
	for edge: Vector3i in story.walls:
		var item := Catalog.get_item(story.walls[edge].kind) as WallItemDef
		if item != null and item.shape == WallItemDef.Shape.ARCH:
			arch_edges.append(edge)
	for run in WallEdge.runs(arch_edges):
		var first: Vector3i = run[0]
		var length: int = run[1]
		var span := length * HouseSpace.cell
		if span - _look.wall_thickness < _look.arch_min_span:
			continue
		var gap := minf(_look.arch_width, span - 2.0 * _look.arch_side_width)
		for i in length:
			var middle := (i + 0.5) * HouseSpace.cell
			if absf(middle - span / 2.0) < gap / 2.0:
				gaps[first + WallEdge.step(first) * i] = true
	return gaps


func _add_furniture(floor_index: int) -> void:
	for object: PlacedObject in _data.get_floor(floor_index).objects.values():
		var item := Catalog.get_item(object.item_id)
		if item == null or item.placement_type != ItemDef.PlacementType.FLOOR \
				or object.parent_id != 0 or object.on_roof or item.flat or item.stairs \
				or _soft(item):
			continue
		if String(item.id).contains("tree"):
			var trunk := Box.new()
			trunk.centre = object.position
			trunk.half = Vector2.ONE * TREE_TRUNK
			_boxes[floor_index].append(trunk)
			continue
		var solid := Solid.new()
		solid.field = WalkShapes.of(item)
		solid.centre = object.position
		solid.mirrored = object.mirrored
		solid.into = Basis(Vector3.UP, deg_to_rad(object.rotation)).inverse()
		var feet := _house.floor_top(floor_index)
		if floor_index == 0 and not _data.get_floor(0).tiles.has(HouseSpace.cell_at(object.position)):
			feet = 0.0
		solid.base = feet + object.height \
				+ WalkShapes.deck_under(_data.get_floor(floor_index).objects, object)
		solid.reach = Vector2(item.size.x, item.size.z).length() / 2.0 + 0.2
		_solids[floor_index].append(solid)


## The highest thing under a circle that can be stood on and is no higher than `limit`, or `ground`
## if there is none.
func support(position: Vector2, radius: float, floor_index: int, limit: float,
		ground: float) -> float:
	var best := ground
	for solid: Solid in _solids[floor_index]:
		for square in _squares(solid, position, radius):
			var filled := solid.field.slices[square]
			# Only where something ends is there a top to stand on.
			var ends := filled & ~(filled >> 1)
			var reach := floori((limit - solid.base) / WalkShapes.CELL)
			if reach < 0:
				continue
			ends &= WalkShapes.span(0, mini(reach, WalkShapes.SLICES - 1))
			if ends == 0:
				continue
			var highest := WalkShapes.SLICES - 1
			while ends & (1 << highest) == 0:
				highest -= 1
			var top := solid.field.heights[square]
			if highest != WalkShapes.slice(top):
				top = (highest + 1) * WalkShapes.CELL
			if solid.base + top <= limit and solid.base + top > best:
				best = solid.base + top
	return best


## How many squares under a circle are filled somewhere between `limit` and `head`. A walker may not
## move to where there are more than where they stand, so they can always get out of one.
func in_the_way(position: Vector2, radius: float, floor_index: int, limit: float,
		head: float) -> int:
	var count := 0
	for solid: Solid in _solids[floor_index]:
		var from := maxi(0, ceili((limit - solid.base) / WalkShapes.CELL))
		var to := mini(WalkShapes.SLICES - 1, floori((head - solid.base) / WalkShapes.CELL))
		var body := WalkShapes.span(from, to)
		for square in _squares(solid, position, radius):
			if solid.field.slices[square] & body != 0:
				count += 1
	return count


# The model's squares that a circle on the ground covers.
func _squares(solid: Solid, position: Vector2, radius: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var away := position - solid.centre
	if away.length() > solid.reach + radius:
		return found
	var turned := solid.into * Vector3(away.x, 0.0, away.y)
	if solid.mirrored:
		turned.x = -turned.x
	var field := solid.field
	var middle := (Vector2(turned.x, turned.z) - field.origin) / WalkShapes.CELL
	var cells := radius / WalkShapes.CELL
	for x in range(maxi(0, floori(middle.x - cells)), mini(field.wide, ceili(middle.x + cells))):
		for y in range(maxi(0, floori(middle.y - cells)), mini(field.deep, ceili(middle.y + cells))):
			var square := y * field.wide + x
			if field.slices[square] != 0 and Vector2(x + 0.5, y + 0.5).distance_to(middle) <= cells:
				found.append(square)
	return found


# Upstairs a stairwell has a railing on every side but the one you step off on. Downstairs the
# climb has a rail on each long side, so nobody steps off the middle of the stairs.
func _add_rails(floor_index: int) -> void:
	for ramp in _ramps:
		if ramp.low == floor_index:
			_add_rail_sides(floor_index, ramp, false)
		elif ramp.low == floor_index - 1:
			_add_rail_sides(floor_index, ramp, true)


func _add_rail_sides(floor_index: int, ramp: Ramp, with_far_end: bool) -> void:
	var area := ramp.area
	var half := RAIL_THICKNESS / 2.0
	var centre := area.get_center()
	# The long sides run along the climb, the ends across it.
	var along := ramp.up
	var across := Vector2(-along.y, along.x)
	var length := absf(area.size.dot(along))
	var width := absf(area.size.dot(across))
	var sides: Array[Array] = []
	for side in [-1.0, 1.0]:
		sides.append([centre + across * (width / 2.0 + half) * side, length / 2.0, true])
	if with_far_end:
		sides.append([centre - along * (length / 2.0 + half), width / 2.0 + RAIL_THICKNESS, false])
	for entry in sides:
		var box := Box.new()
		box.centre = entry[0]
		var long_half: float = entry[1]
		var runs_along: bool = entry[2]
		var local := Vector2(half, long_half) if runs_along else Vector2(long_half, half)
		# Boxes turn with the climb direction: the local y axis points along `up`.
		box.half = local
		box.turn = along.angle() - PI / 2.0
		_boxes[floor_index].append(box)
