# Draws the floors and walls of a HouseData. Floors are one object per room and covering. Walls are
# joined into straight runs, with a square post where they end or meet, and only the runs that
# changed are built again. Doors and windows leave holes.
class_name HouseView
extends Node3D

## The walls have been redrawn, so their heights may be different.
signal walls_rebuilt
## The view switched between seeing in and seeing the outside.
signal exterior_changed(on: bool)
## Which stories can be seen has changed.
signal floors_shown
## A story's walls got taller or shorter, so what stands on them must move.
signal heights_changed

## How far wall beside a narrow window reaches in behind its frame.
const FRAME_TUCK := 0.04
const NO_EDGE := Vector3i(-9999, -9999, 0)
const FLOOR_SHADER := preload("res://assets/shaders/wood_floor.gdshader")
const WALL_SHADER := preload("res://assets/shaders/wall.gdshader")

@export var data: HouseData
@export var lot: LotSettings
@export var look: HouseLook

## The story being worked on. Stories above it are only seen from outside.
var shown_floor := 0

var _rules := WallViewRules.new()
# One parent per story, so a whole story can be hidden.
var _layers: Array[Node3D] = []
# The railing round the stairwell of each story above the first, and what it was built from.
var _rails: Dictionary[int, Node3D] = {}
var _rails_key: Dictionary[int, String] = {}
var _rail_material := StandardMaterial3D.new()
var _update_queued := false
# Floors are keyed by (room id, floor), runs and posts by a description of what they look like.
var _floors: Dictionary[Vector2i, Node3D] = {}
var _dirty_rooms: Dictionary[Vector2i, bool] = {}
var _runs: Dictionary[String, Node3D] = {}
var _posts: Dictionary[String, Node3D] = {}
var _heights: Dictionary[Vector4i, float] = {}
# [AABB, floor, first edge, length] of every run, for pointing at walls.
var _run_boxes: Array[Array] = []
var _meshes: Dictionary[String, BoxMesh] = {}
var _materials: Dictionary[String, Material] = {}


func _ready() -> void:
	for floor_index in HouseData.MAX_FLOORS:
		var layer := Node3D.new()
		add_child(layer)
		_layers.append(layer)
	data.room_added.connect(_on_room_changed)
	data.room_removed.connect(_on_room_changed)
	data.heights_changed.connect(_on_heights_changed)
	data.walls_changed.connect(func(_floor: int, _edges: Array) -> void: _queue_update())
	# Doors and windows cut holes.
	data.objects_changed.connect(_on_objects_changed)
	set_building(false)
	set_wall_grid(false)
	# Shows whatever was already in the data.
	for floor_index in HouseData.MAX_FLOORS:
		for tile: HouseTile in data.get_floor(floor_index).tiles.values():
			_dirty_rooms[Vector2i(tile.room_id, floor_index)] = true
	_queue_update()


## Full walls (exterior) or walls cut so you can see in (interior).
func set_exterior(on: bool) -> void:
	_rules.exterior = on
	_show_layers()
	_queue_update()
	exterior_changed.emit(on)


## True while the outside view (full walls, every story, the roof) is on.
func is_exterior() -> bool:
	return _rules.exterior


## The colour of the strip on top of walls.
func _cap_color() -> Color:
	return look.cap_color


# Taller or shorter walls move everything above them, so floors are laid again.
func _on_heights_changed() -> void:
	for floor_index in HouseData.MAX_FLOORS:
		for tile: HouseTile in data.get_floor(floor_index).tiles.values():
			_dirty_rooms[Vector2i(tile.room_id, floor_index)] = true
	_queue_update()
	heights_changed.emit()


func show_floor(floor_index: int) -> void:
	shown_floor = floor_index
	_show_layers()
	_queue_update()


## True if a story can be seen at the moment.
func is_floor_shown(floor_index: int) -> bool:
	return _rules.exterior or floor_index <= shown_floor


## How tall the walls of a story are.
func wall_height(floor_index: int) -> float:
	var own := data.wall_heights[floor_index]
	return own if own > 0.0 else look.wall_height


## The height of the underside of a story's floor.
func floor_base(floor_index: int) -> float:
	var height := 0.0
	for below in floor_index:
		height += wall_height(below) + look.floor_thickness
	return height


func _show_layers() -> void:
	for floor_index in _layers.size():
		_layers[floor_index].visible = is_floor_shown(floor_index)
	floors_shown.emit()


# Stairs open holes upstairs, and doors and windows cut walls.
func _on_objects_changed(floor_index: int, _ids: Array) -> void:
	if floor_index + 1 < HouseData.MAX_FLOORS:
		for tile: HouseTile in data.get_floor(floor_index + 1).tiles.values():
			_dirty_rooms[Vector2i(tile.room_id, floor_index + 1)] = true
	_queue_update()


## Walls inside the house cut low (on) or kept full height (off) in interior view.
func set_inner_half_walls(on: bool) -> void:
	_rules.inner_half_walls = on
	_queue_update()


func set_camera_yaw(yaw: float) -> void:
	var before := _rules.facing()
	_rules.camera_yaw = yaw
	# This is called on every frame of a turn, so the walls are left alone until one must change.
	if _rules.facing() != before and not _rules.exterior:
		_queue_update()


## Shows the snapping grid on room floors.
func set_building(on: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"floor_grid", on)


## Shows the same grid on wall faces.
func set_wall_grid(on: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"wall_grid", on)


## The height a wall is drawn at, or 0 if there is none.
func height_of(floor_index: int, edge: Vector3i) -> float:
	return _heights.get(Vector4i(edge.x, edge.y, edge.z, floor_index), 0.0)


## The height of the top of a story's floor.
func floor_top(floor_index: int) -> float:
	return floor_base(floor_index) + look.floor_thickness


## The wall edge a ray hits first, or NO_EDGE.
func pick_wall(floor_index: int, origin: Vector3, direction: Vector3) -> Vector3i:
	return pick_face(floor_index, origin, direction).get("edge", NO_EDGE)


## The wall face a ray hits first: {edge, side, point}, or nothing. side is -1 for the face
## towards lower x or z and 1 for the other.
func pick_face(floor_index: int, origin: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var best_distance := INF
	for run in _run_boxes:
		if run[1] != floor_index:
			continue
		var box: AABB = run[0]
		var hit: Variant = box.intersects_ray(origin, direction)
		if hit == null:
			continue
		var point: Vector3 = hit
		if origin.distance_to(point) >= best_distance:
			continue
		var first: Vector3i = run[2]
		var along_x := first.z == WallEdge.Axis.X
		var from_start := point.x - box.position.x if along_x else point.z - box.position.z
		var length: int = run[3]
		var index := clampi(floori(from_start / lot.cell_size), 0, length - 1)
		var middle := box.get_center()
		var across := point.z - middle.z if along_x else point.x - middle.x
		# A hit on the top or an end counts for the face turned towards the eye.
		if absf(across) < look.wall_thickness / 2.0 - 0.01:
			across = origin.z - middle.z if along_x else origin.x - middle.x
		best = {"edge": first + WallEdge.step(first) * index, "side": 1 if across > 0.0 else -1,
				"point": point}
		best_distance = origin.distance_to(point)
	return best


func _on_room_changed(floor_index: int, room_id: int, _tiles: Array[Vector2i]) -> void:
	_dirty_rooms[Vector2i(room_id, floor_index)] = true
	_queue_update()


## Everything is redrawn once per frame at most, after all the changes are in.
func _queue_update() -> void:
	if not _update_queued:
		_update_queued = true
		_update.call_deferred()


func _update() -> void:
	_update_queued = false
	for key in _dirty_rooms:
		_rebuild_floor(key.x, key.y)
	_dirty_rooms.clear()
	_update_walls()
	_update_rails()
	walls_rebuilt.emit()


## Keeps a railing round every stairwell, built again only when the hole or the story height changes.
func _update_rails() -> void:
	_rail_material.albedo_color = Color(0.94, 0.93, 0.9)
	_rail_material.roughness = 0.45
	for floor_index in range(1, HouseData.MAX_FLOORS):
		var openings := Stairs.openings(data, floor_index)
		var key := "%s|%.2f" % [openings.map(func(o: Dictionary) -> Array: return [o.cells.size(), o.cells[0], o.exit]), floor_top(floor_index)]
		if _rails_key.get(floor_index, "") == key:
			continue
		_rails_key[floor_index] = key
		if _rails.has(floor_index):
			_rails[floor_index].queue_free()
			_rails.erase(floor_index)
		var built := StairRails.build(data, lot, floor_index, floor_top(floor_index), _rail_material)
		if built != null:
			_layers[floor_index].add_child(built)
			_rails[floor_index] = built


func _rebuild_floor(room_id: int, floor_index: int) -> void:
	var key := Vector2i(room_id, floor_index)
	var by_style: Dictionary[StringName, Array] = {}
	var tiles := data.get_floor(floor_index).tiles
	var holes := Stairs.holes(data, floor_index)
	for cell in tiles:
		if tiles[cell].room_id == room_id and not holes.has(cell):
			if not by_style.has(tiles[cell].floor_style):
				by_style[tiles[cell].floor_style] = []
			by_style[tiles[cell].floor_style].append(cell)
	var node: Node3D = _floors.get(key)
	if by_style.is_empty():
		if node != null:
			node.queue_free()
			_floors.erase(key)
		return
	var is_new := node == null
	if is_new:
		node = Node3D.new()
		_layers[floor_index].add_child(node)
		_floors[key] = node
	for child in node.get_children():
		child.queue_free()
	for style in by_style:
		var cells := by_style[style]
		var mesh := BoxMesh.new()
		mesh.size = Vector3(lot.cell_size, look.floor_thickness, lot.cell_size)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = cells.size()
		for i in cells.size():
			many.set_instance_transform(i, Transform3D(Basis(),
					_corner_position(cells[i], floor_index) + mesh.size / 2.0))
		var part := MultiMeshInstance3D.new()
		part.multimesh = many
		part.material_override = _floor_material(style)
		node.add_child(part)
	# A new room settles into place.
	if is_new:
		node.position.y = look.drop_height
		create_tween().tween_property(node, ^"position:y", 0.0, look.drop_seconds) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Cells of one story's edges that a door or window takes out: [bottom, top, arched, object id, model width, cells, first
## edge].
func _holes(floor_index: int) -> Dictionary[Vector3i, Array]:
	var holes: Dictionary[Vector3i, Array] = {}
	for object: PlacedObject in data.get_floor(floor_index).objects.values():
		var item := Catalog.get_item(object.item_id)
		if item.placement_type != ItemDef.PlacementType.IN_WALL:
			continue
		# Models stand on the floor slab, so the hole is measured from its top. A door's goes to the
		# bottom of the story, and a window's starts right under its sill.
		var bottom := look.floor_thickness + object.height if object.height > 0.0 else 0.0
		for i in item.footprint.x:
			holes[object.edge + WallEdge.step(object.edge) * i] = [bottom,
					look.floor_thickness + object.height + item.size.y, item.arched, object.id,
					item.size.x, item.footprint.x,
					object.edge]
	return holes


func _update_walls() -> void:
	var runs: Dictionary[String, Node3D] = {}
	var posts: Dictionary[String, Node3D] = {}
	_heights.clear()
	_run_boxes.clear()
	for floor_index in HouseData.MAX_FLOORS:
		var walls := data.get_floor(floor_index).walls
		var holes := _holes(floor_index)
		var styles: Dictionary[Vector3i, Array] = {}
		for edge in walls:
			var wall: HouseWall = walls[edge]
			var height := _full_height(wall.kind, floor_index) if _boundary(wall.kind) \
					else _rules.height_for(data, floor_index, edge, _full_height(wall.kind, floor_index),
					look.low_wall_height)
			# The story underfoot is cut down so it does not get in the way.
			if floor_index < shown_floor and not _rules.exterior:
				height = minf(height, look.low_wall_height)
			# A wall carried on by one upstairs has no cap, so the two faces run into each other.
			var stacked := floor_index + 1 < HouseData.MAX_FLOORS and is_floor_shown(floor_index + 1) \
					and data.get_floor(floor_index + 1).walls.has(edge) \
					and height >= _full_height(wall.kind, floor_index)
			styles[edge] = [wall.kind, height, _floor_sides(floor_index, edge), wall.style_low,
					wall.style_high, holes.get(edge, []), stacked]
			_heights[Vector4i(edge.x, edge.y, edge.z, floor_index)] = height
		var post_heights: Dictionary[Vector2i, float] = {}
		var boundary_posts: Dictionary[Vector2i, StringName] = {}
		# Corners that an outside wall reaches.
		var outside_corners: Dictionary[Vector2i, bool] = {}
		for edge in styles:
			var step := WallEdge.step(edge)
			if _continues(styles, edge - step, edge):
				continue
			var length := 1
			while _continues(styles, edge + step * (length - 1), edge + step * length):
				length += 1
			var start := Vector2i(edge.x, edge.y)
			var end := start + Vector2i(step.x, step.y) * length
			var joints: Array[bool] = [_is_joint(walls, start, edge.z), _is_joint(walls, end, edge.z)]
			var style: Array = styles[edge]
			var height: float = style[1]
			var key := str(floor_index, edge, length, style, joints)
			runs[key] = _runs[key] if _runs.has(key) \
					else _build_run(floor_index, edge, length, style, joints)
			_run_boxes.append([_run_box(floor_index, edge, length, height), floor_index, edge, length])
			for i in 2:
				if not joints[i]:
					continue
				var corner := start if i == 0 else end
				post_heights[corner] = maxf(post_heights.get(corner, 0.0), height)
				if style[2] == 1 or style[2] == 2:
					outside_corners[corner] = true
				# A house wall at the same corner keeps its own post.
				if not _boundary(style[0]):
					boundary_posts[corner] = &""
				elif not boundary_posts.has(corner):
					boundary_posts[corner] = style[0]
		for corner in post_heights:
			var kind: StringName = boundary_posts[corner]
			var faces := {} if not kind.is_empty() \
					else _post_faces(floor_index, corner, outside_corners.has(corner))
			var cap: float = 0.0 if _carried_on(floor_index, corner) else look.cap_height
			var key := str(floor_index, corner, post_heights[corner], faces, kind, cap)
			if _posts.has(key):
				posts[key] = _posts[key]
			elif kind.is_empty():
				posts[key] = _build_post(floor_index, corner, post_heights[corner], faces, cap)
			else:
				posts[key] = _build_boundary_post(floor_index, corner, kind)
	for key in _runs:
		if not runs.has(key):
			_runs[key].queue_free()
	for key in _posts:
		if not posts.has(key):
			_posts[key].queue_free()
	_runs = runs
	_posts = posts


## True if two neighboring edges on a line belong to the same run: same look, and no other wall
## meets them where they join.
func _continues(styles: Dictionary[Vector3i, Array], before: Vector3i, after: Vector3i) -> bool:
	if not (styles.has(before) and styles.has(after)) or styles[before] != styles[after]:
		return false
	return not _is_joint(styles, Vector2i(after.x, after.y), after.z)



## True where a wall ends, turns or meets another, which is where a post goes.
func _is_joint(walls: Dictionary, corner: Vector2i, axis: int) -> bool:
	var x := corner.x
	var y := corner.y
	if axis == WallEdge.Axis.X:
		return walls.has(Vector3i(x, y, WallEdge.Axis.Z)) \
				or walls.has(Vector3i(x, y - 1, WallEdge.Axis.Z)) \
				or not (walls.has(Vector3i(x - 1, y, axis)) and walls.has(Vector3i(x, y, axis)))
	return walls.has(Vector3i(x, y, WallEdge.Axis.X)) \
			or walls.has(Vector3i(x - 1, y, WallEdge.Axis.X)) \
			or not (walls.has(Vector3i(x, y - 1, axis)) and walls.has(Vector3i(x, y, axis)))


func _full_height(kind: StringName, floor_index: int) -> float:
	var item := Catalog.get_item(kind) as WallItemDef
	# A full wall runs from under its own floor to under the floor above, so stories meet.
	return wall_height(floor_index) + look.floor_thickness if item == null or item.height <= 0.0 \
			else item.height


func _run_box(floor_index: int, edge: Vector3i, length: int, height: float) -> AABB:
	var half := look.wall_thickness / 2.0
	var long := length * lot.cell_size
	var along_x := edge.z == WallEdge.Axis.X
	var size := Vector3(long, height, half * 2.0) if along_x else Vector3(half * 2.0, height, long)
	var offset := Vector3(0.0, 0.0, -half) if along_x else Vector3(-half, 0.0, 0.0)
	return AABB(_corner_position(Vector2i(edge.x, edge.y), floor_index) + offset, size)


## A wall cut off at the shown height. Whatever is above the cut is simply not built.
## style is [kind, height, floor sides, style low, style high, hole, stacked].
func _build_run(floor_index: int, edge: Vector3i, length: int, style: Array,
		joints: Array[bool]) -> Node3D:
	var item := Catalog.get_item(style[0]) as WallItemDef
	var color := look.wall_color if item == null else item.color
	var long := length * lot.cell_size
	# A run stops short of a post, and runs straight on where the wall just changes its look.
	var from := look.wall_thickness / 2.0 if joints[0] else 0.0
	var to := long - (look.wall_thickness / 2.0 if joints[1] else 0.0)
	var cap: float = 0.0 if style[6] else look.cap_height
	var full := _full_height(style[0], floor_index) - cap
	var top: float = style[1] - cap
	# Each part is [left, right, bottom, top] along the wall.
	var parts: Array[Array] = [[from, to, 0.0, full]]
	var hole: Array = style[5]
	if not hole.is_empty():
		# How far along its door or window this run starts; other walls can split one in two.
		var first: Vector3i = hole[6]
		var skipped := edge.x - first.x if edge.z == WallEdge.Axis.X else edge.y - first.y
		parts = _hole_parts(from, to, full, hole, skipped * lot.cell_size)
	elif item != null and item.shape == WallItemDef.Shape.ARCH and to - from >= look.arch_min_span:
		parts = _arch_parts(from, to, full)
	var along_x := edge.z == WallEdge.Axis.X
	var middle := Vector3(1.0, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, 1.0)
	var node := Node3D.new()
	node.position = _corner_position(Vector2i(edge.x, edge.y), floor_index) + middle * long / 2.0
	node.rotation.y = 0.0 if along_x else -PI / 2.0
	_layers[floor_index].add_child(node)
	if item != null and item.is_boundary():
		_fill_boundary(node, item, long, hole)
		return node
	for part: Array in parts:
		if part[2] >= top:
			continue
		var left: float = part[0] - long / 2.0
		var right: float = part[1] - long / 2.0
		var part_top := minf(part[3], top)
		_add_box(node, left, right, part[2], part_top, _plain_material(color))
		if part[3] >= top and cap > 0.0:
			_add_box(node, left, right, part_top, part_top + cap,
					_plain_material(_cap_color()))
		if color.a >= 1.0:
			_add_faces(node, [left, right, part[2], part_top], edge.z, style)
	return node


func _boundary(kind: StringName) -> bool:
	var item := Catalog.get_item(kind) as WallItemDef
	return item != null and item.is_boundary()


## Pickets and rails for a fence, or a dry-stone wall, leaving a gap for a gate.
func _fill_boundary(node: Node3D, item: WallItemDef, long: float, hole: Array) -> void:
	if not hole.is_empty():
		return
	var half := long / 2.0
	var material := _plain_material(item.color)
	if item.shape == WallItemDef.Shape.STONE:
		_fill_stone(node, item, long)
		return
	for height: float in [item.height * 0.3, item.height * 0.75]:
		var rail := MeshInstance3D.new()
		rail.mesh = _box(Vector3(long, 0.07, 0.035), material)
		rail.position.y = height
		node.add_child(rail)
	var count := maxi(1, roundi(long / look.picket_spacing))
	for i in count:
		var picket := MeshInstance3D.new()
		picket.mesh = _box(Vector3(0.075, item.height - 0.12, 0.03), material)
		picket.position = Vector3((i + 0.5) * long / count - half, item.height / 2.0, 0.03)
		node.add_child(picket)


## A dry-stone wall: a course of rough stones with a capping slab along the top.
func _fill_stone(node: Node3D, item: WallItemDef, long: float) -> void:
	var stones := _surface(WALL_SHADER, "stone_wall", item.color, StyleItemDef.Pattern.FLAGSTONE,
			Vector2(0.45, 0.3), 0.95)
	var thick := look.stone_thickness
	var body := MeshInstance3D.new()
	body.mesh = _box(Vector3(long, item.height - look.stone_cap_height, thick), stones)
	body.position.y = (item.height - look.stone_cap_height) / 2.0
	node.add_child(body)
	var cap := MeshInstance3D.new()
	cap.mesh = _box(Vector3(long, look.stone_cap_height, thick + 0.06),
			_plain_material(item.color.lightened(0.18)))
	cap.position.y = item.height - look.stone_cap_height / 2.0
	node.add_child(cap)


func _build_boundary_post(floor_index: int, corner: Vector2i, kind: StringName) -> Node3D:
	var item := Catalog.get_item(kind) as WallItemDef
	var node := Node3D.new()
	node.position = _corner_position(corner, floor_index)
	_layers[floor_index].add_child(node)
	if item.shape == WallItemDef.Shape.STONE:
		# A thicker pillar than the wall, with a cap and a base course.
		var width := look.stone_thickness + look.stone_post_extra
		var tall := item.height + look.stone_post_rise
		var pillar := MeshInstance3D.new()
		pillar.mesh = _box(Vector3(width, tall, width), _surface(WALL_SHADER, "stone_wall",
				item.color, StyleItemDef.Pattern.FLAGSTONE, Vector2(0.45, 0.3), 0.95))
		pillar.position.y = tall / 2.0
		node.add_child(pillar)
		var cap := MeshInstance3D.new()
		cap.mesh = _box(Vector3(width + 0.1, 0.08, width + 0.1),
				_plain_material(item.color.lightened(0.18)))
		cap.position.y = tall + 0.04
		node.add_child(cap)
		return node
	var post := MeshInstance3D.new()
	post.mesh = _box(Vector3(0.12, item.height + 0.08, 0.12), _plain_material(item.color))
	post.position.y = (item.height + 0.08) / 2.0
	node.add_child(post)
	return node


## The wall around a door or window: under the sill, and over the top (curved for an arch).
func _hole_parts(from: float, to: float, full: float, hole: Array,
		offset: float) -> Array[Array]:
	var parts: Array[Array] = []
	if hole[0] > 0.0:
		parts.append([from, to, 0.0, hole[0]])
	var head: float = hole[1]
	if not hole[2]:
		if head < full:
			parts.append([from, to, head, full])
		# A model narrower than the cells it takes has wall beside it, not a slot to the outside.
		var width: float = hole[4]
		var long: float = hole[5] * lot.cell_size
		if long - width > 0.04:
			# The model is centred on its cells, and the fill tucks a little under its trim.
			var left := (long - width) / 2.0 + FRAME_TUCK
			var sill: float = hole[0]
			var top := minf(head, full)
			# Each side, as far as it falls inside this run.
			for strip: Vector2 in [Vector2(0.0, left), Vector2(long - left, long)]:
				var start := maxf(strip.x - offset, from)
				var end := minf(strip.y - offset, to)
				if end - start > 0.005:
					parts.append([start, end, sill, top])
		return parts
	var radius := (to - from) / 2.0
	var width := radius * 2.0 / look.arch_slices
	for i in look.arch_slices:
		var off_middle := (i + 0.5) * width - radius
		var bottom := head - radius + sqrt(radius * radius - off_middle * off_middle)
		parts.append([from + i * width, from + (i + 1) * width, minf(bottom, full), full])
	return parts


## Two sides, and thin slices above the opening that follow the curve of the arch.
func _arch_parts(from: float, to: float, full: float) -> Array[Array]:
	var radius := minf(look.arch_width, to - from - look.arch_side_width * 2.0) / 2.0
	var spring := minf(look.arch_spring_height, full - radius - 0.1)
	var left := (from + to) / 2.0 - radius
	var parts: Array[Array] = [[from, left, 0.0, full], [left + radius * 2.0, to, 0.0, full]]
	var width := radius * 2.0 / look.arch_slices
	for i in look.arch_slices:
		var off_middle := (i + 0.5) * width - radius
		var bottom := spring + sqrt(radius * radius - off_middle * off_middle)
		parts.append([left + i * width, left + (i + 1) * width, bottom, full])
	return parts


## Which sides of an edge have floor, as the wall piece sees them: 1 behind it, 2 in front.
func _floor_sides(floor_index: int, edge: Vector3i) -> int:
	var beside := WallEdge.tiles_beside(edge)
	# Pieces along z are turned, which swaps their front and back.
	if edge.z == WallEdge.Axis.Z:
		beside.reverse()
	return int(data.indoor(floor_index, beside[0])) + 2 * int(data.indoor(floor_index, beside[1]))


## The finish of each face of a wall part: a painted style, siding outside, and baseboards.
func _add_faces(parent: Node3D, part: Array, axis: int, style: Array) -> void:
	var sides: int = style[2]
	for bit in [1, 2]:
		var side := -1.0 if bit == 1 else 1.0
		# Which of the two styles this face wears.
		var is_low := (side < 0.0) == (axis == WallEdge.Axis.X)
		var painted: StringName = style[3] if is_low else style[4]
		var offset := side * (look.wall_thickness + look.skin_thickness) / 2.0
		if not painted.is_empty():
			_add_skin(parent, part, _style_material(painted), offset)
		elif sides != 0 and not sides & bit:
			_add_skin(parent, part, _siding_material(), offset)
		if sides & bit and part[2] == 0.0:
			var board := [part[0], part[1], 0.0, minf(look.baseboard_height, part[3])]
			_add_skin(parent, board, _plain_material(look.baseboard_color),
					offset + side * look.skin_thickness / 2.0)


## A thin sheet on one face of a wall. part is [left, right, bottom, top].
func _add_skin(parent: Node3D, part: Array, material: Material, offset: float) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = _box(Vector3(part[1] - part[0], part[3] - part[2], look.skin_thickness),
			material)
	instance.position = Vector3((part[0] + part[1]) / 2.0, (part[2] + part[3]) / 2.0, offset)
	parent.add_child(instance)


## What to put on each face of a corner post that no wall covers.
func _post_faces(floor_index: int, corner: Vector2i, outside: bool) -> Dictionary:
	var story := data.get_floor(floor_index)
	var x := corner.x
	var y := corner.y
	# Direction: the wall that would cover that face, then the two cells on that side.
	var sides := {
		Vector2.UP: [Vector3i(x, y - 1, WallEdge.Axis.Z), Vector2i(x - 1, y - 1), Vector2i(x, y - 1)],
		Vector2.DOWN: [Vector3i(x, y, WallEdge.Axis.Z), Vector2i(x - 1, y), Vector2i(x, y)],
		Vector2.LEFT: [Vector3i(x - 1, y, WallEdge.Axis.X), Vector2i(x - 1, y - 1), Vector2i(x - 1, y)],
		Vector2.RIGHT: [Vector3i(x, y, WallEdge.Axis.X), Vector2i(x, y - 1), Vector2i(x, y)],
	}
	var faces := {}
	for direction: Vector2 in sides:
		if story.walls.has(sides[direction][0]):
			continue
		# A face in line with a painted wall takes its paint.
		var painted := _paint_beside(story, corner, direction)
		var floors := int(data.indoor(floor_index, sides[direction][1])) \
				+ int(data.indoor(floor_index, sides[direction][2]))
		if not painted.is_empty():
			faces[direction] = [painted, floors == 2]
		elif floors == 2:
			faces[direction] = [&"", true]
		elif floors == 0 and outside:
			faces[direction] = [&"siding", false]
	return faces


## The style of a wall face that carries straight on past this corner, facing the same way.
func _paint_beside(story: FloorData, corner: Vector2i, direction: Vector2) -> StringName:
	var across_x := direction.x != 0.0
	var axis := WallEdge.Axis.Z if across_x else WallEdge.Axis.X
	var back := Vector2i(0, 1) if across_x else Vector2i(1, 0)
	for at: Vector2i in [corner, corner - back]:
		var wall: HouseWall = story.walls.get(Vector3i(at.x, at.y, axis))
		if wall != null:
			var painted := wall.style_low if direction.x + direction.y < 0.0 else wall.style_high
			if not painted.is_empty():
				return painted
	return &""


# True if a wall upstairs stands on this corner, so the post below shows no cap.
func _carried_on(floor_index: int, corner: Vector2i) -> bool:
	if floor_index + 1 >= HouseData.MAX_FLOORS or not is_floor_shown(floor_index + 1):
		return false
	var walls := data.get_floor(floor_index + 1).walls
	return [Vector3i(corner.x, corner.y, WallEdge.Axis.X), Vector3i(corner.x - 1, corner.y, WallEdge.Axis.X),
			Vector3i(corner.x, corner.y, WallEdge.Axis.Z), Vector3i(corner.x, corner.y - 1, WallEdge.Axis.Z)
			].any(func(edge: Vector3i) -> bool: return walls.has(edge))


func _build_post(floor_index: int, corner: Vector2i, height: float, faces: Dictionary,
		cap: float) -> Node3D:
	var node := Node3D.new()
	node.position = _corner_position(corner, floor_index)
	_layers[floor_index].add_child(node)
	var half := look.wall_thickness / 2.0
	_add_box(node, -half, half, 0.0, height - cap, _plain_material(look.wall_color))
	if cap > 0.0:
		_add_box(node, -half, half, height - cap, height, _plain_material(_cap_color()))
	for direction: Vector2 in faces:
		var painted: StringName = faces[direction][0]
		var turn := 0.0 if direction.x == 0.0 else PI / 2.0
		var out := half + look.skin_thickness / 2.0
		var at := Vector3(direction.x * out, 0.0, direction.y * out)
		if not painted.is_empty():
			var material := _siding_material() if painted == &"siding" else _style_material(painted)
			# Siding wraps a little further, to close the outside corner.
			var wide := look.wall_thickness \
					+ (look.skin_thickness * 2.0 if painted == &"siding" else 0.0)
			_add_post_skin(node, wide, height - cap, material, at, turn)
		if faces[direction][1]:
			_add_post_skin(node, look.wall_thickness, minf(look.baseboard_height, height),
					_plain_material(look.baseboard_color),
					at + Vector3(direction.x, 0.0, direction.y) * look.skin_thickness / 2.0, turn)
	return node


func _add_post_skin(parent: Node3D, wide: float, high: float, material: Material, at: Vector3,
		turn: float) -> void:
	var skin := MeshInstance3D.new()
	skin.mesh = _box(Vector3(wide, high, look.skin_thickness), material)
	skin.position = at + Vector3(0.0, high / 2.0, 0.0)
	skin.rotation.y = turn
	parent.add_child(skin)


## Adds a box from left to right and bottom to top, as thick as a wall.
func _add_box(parent: Node3D, left: float, right: float, bottom: float, top: float,
		material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = _box(Vector3(right - left, top - bottom, look.wall_thickness), material)
	instance.position = Vector3((left + right) / 2.0, (bottom + top) / 2.0, 0.0)
	parent.add_child(instance)


## The world position of a cell corner, at the bottom of a story.
func _corner_position(corner: Vector2i, floor_index: int) -> Vector3:
	var point := Vector2(corner) * lot.cell_size - lot.size_m() / 2.0
	return Vector3(point.x, floor_base(floor_index), point.y)


## Meshes and materials are shared between pieces to keep the draw cost low.
func _box(size: Vector3, material: Material) -> BoxMesh:
	var key := str(size, material.get_instance_id())
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = material
		_meshes[key] = mesh
	return _meshes[key]


## Glass is clear and shiny, trim is satin, and wall paint has a plaster texture.
func _plain_material(color: Color) -> Material:
	if color == look.wall_color:
		return _surface(WALL_SHADER, "plaster", color, 0, Vector2.ONE, 0.92)
	var key := str(color)
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.45
		if color.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.roughness = 0.03
			material.metallic = 0.4
		_materials[key] = material
	return _materials[key]


func _siding_material() -> Material:
	return _surface(WALL_SHADER, "siding", look.siding_color, StyleItemDef.Pattern.BOARDS,
			Vector2(1.0, look.board_height), 0.7)


func _style_material(id: StringName) -> Material:
	var style := Catalog.get_item(id) as StyleItemDef
	return _surface(WALL_SHADER, id, style.color, style.pattern, style.piece_size, style.roughness)


func _floor_material(id: StringName) -> Material:
	var style := Catalog.get_item(id) as StyleItemDef
	if style == null:
		return _surface(FLOOR_SHADER, "floor", look.floor_color, StyleItemDef.Pattern.PLANKS,
				Vector2(1.8, 0.22), 0.34)
	return _surface(FLOOR_SHADER, "floor " + id, style.color, style.pattern, style.piece_size,
			style.roughness)


func _surface(shader: Shader, key: String, color: Color, pattern: int, piece: Vector2,
		roughness: float) -> Material:
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter(&"base_color", color)
		material.set_shader_parameter(&"pattern", pattern)
		material.set_shader_parameter(&"piece_size", piece)
		material.set_shader_parameter(&"roughness", roughness)
		material.set_shader_parameter(&"cell_size", lot.cell_size)
		_materials[key] = material
	return _materials[key]
