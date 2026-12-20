# The town's streets: asphalt with its painted lines, kerbs and pavements, crossings at the
# junctions, street lamps down one side and wooden poles strung with wires down the other.
class_name Road
extends Node3D

@export var asphalt := Color(0.23, 0.23, 0.26)
@export var pavement := Color(0.74, 0.7, 0.63)
@export var joint := Color(0.58, 0.54, 0.48)
@export var kerb := Color(0.85, 0.82, 0.75)
@export var centre_line := Color(0.96, 0.72, 0.18)
@export var edge_line := Color(0.92, 0.9, 0.84)
@export var wood := Color(0.34, 0.23, 0.15)
@export var iron := Color(0.11, 0.13, 0.14)
@export var lamp_glow := Color(1.0, 0.76, 0.42)
@export var lamp_spacing: float = 22.0
@export var pole_spacing: float = 19.0
## How far along your street the lamps also throw real light at night, and how strongly.
@export var lit_reach: float = 48.0
@export var lamp_energy: float = 3.0
## Downtown lamps throw light only when the view is this close.
@export var downtown_light_reach: float = 55.0
## Streets are built in squares of ground this wide, so the unseen ones are skipped.
@export var chunk_size: float = 64.0

## Where posts and poles stand, for a walker to bump into.
var posts: Array[Vector2] = []
## Set before building: where a post may stand along the shop fronts.
var shop_gaps := PackedVector2Array()

var _plan: TownPlan
var _paint := StandardMaterial3D.new()
var _glow := StandardMaterial3D.new()
var _lights: Array[OmniLight3D] = []
# One mesh being built for each square: for the flat road, the things standing on it and lamps.
var _flat: Dictionary[Vector2i, SurfaceTool] = {}
var _tall: Dictionary[Vector2i, SurfaceTool] = {}
var _lamp_heads: Dictionary[Vector2i, SurfaceTool] = {}
var _wires: Array[Transform3D] = []
# A box one meter each way, stretched into every post, arm and lamp.
var _unit := BoxMesh.new().get_mesh_arrays()


func build(plan: TownPlan) -> void:
	for child in get_children():
		child.queue_free()
	_plan = plan
	posts.clear()
	_lights.clear()
	_wires.clear()
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.92
	_glow.albedo_color = lamp_glow
	_glow.emission_enabled = true
	_glow.emission = lamp_glow
	_glow.emission_energy_multiplier = 0.25
	for i in plan.streets.size():
		_surface(plan.streets[i], i)
		_lamps(plan.streets[i], i)
		_poles(plan.streets[i], i)
	_finish(_flat, _paint, false)
	_finish(_tall, _paint, true)
	_finish(_lamp_heads, _glow, false)
	_hang_wires()


## Lamps burn at night and at sunset.
func _on_time_changed(_index: int, time: TimeOfDay) -> void:
	var lit := clampf(time.lamp_strength - 1.0, 0.0, 1.0)
	for light in _lights:
		light.light_energy = lamp_energy * lit
		light.visible = lit > 0.0
	_glow.emission_energy_multiplier = 0.25 + 3.0 * lit


func _surface(street: TownPlan.Street, number: int) -> void:
	var points := street.points
	var half := street.width / 2.0
	# A hair higher for each street, so two never fight where they cross.
	var lift := number * 0.0004
	var junction: Array[bool] = []
	for point in points:
		junction.append(_plan.on_road(point, street, 0.3))
	var run := 0.0
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var side_a := street.ways[i].orthogonal()
		var side_b := street.ways[i + 1].orthogonal()
		var step := a.distance_to(b)
		run += step
		var strip := func(from: float, to: float, y: float, color: Color) -> void:
			_quad(a + side_a * from, a + side_a * to, b + side_b * to, b + side_b * from, y + lift,
					color)
		strip.call(-half, half, 0.03, asphalt)
		var middle := (a + b) / 2.0
		var across := (side_a + side_b).normalized()
		if _crossing(junction, i):
			# The stripes of a crossing, running with the street.
			var offset := -half + 0.6
			while offset < half - 0.9:
				strip.call(offset, offset + 0.5, 0.042, edge_line)
				offset += 1.0
		elif not _plan.on_road(middle, street, 0.2):
			for side: float in [-1.0, 1.0]:
				strip.call(side * 0.07, side * 0.19, 0.042, centre_line)
				strip.call(side * (half - 0.36), side * (half - 0.25), 0.042, edge_line)
		for side: float in [-1.0, 1.0]:
			var edge := middle + across * side * (half + 0.1)
			if not _plan.on_road(edge, street, 0.1):
				strip.call(side * half, side * (half + 0.2), 0.09, kerb)
				_face(a + side_a * side * half, b + side_b * side * half, 0.02, 0.09 + lift, kerb,
						-across * side)
			var inner := side * (half + 0.2)
			var outer := side * (half + 0.2 + street.pavement)
			var walk := middle + across * (inner + outer) / 2.0
			if not _plan.on_road(walk, street, street.pavement / 2.0):
				strip.call(inner, outer, 0.05, pavement)
				# A joint between paving slabs every couple of meters.
				if fmod(run, 1.8) < step:
					var along := street.ways[i] * 0.05
					_quad(a + side_a * inner, a + side_a * outer, a + side_a * outer + along,
							a + side_a * inner + along, 0.053 + lift, joint)


# Just short of a junction, on its way in or out.
func _crossing(junction: Array[bool], i: int) -> bool:
	var last := junction.size() - 1
	for step in range(-1, 2):
		if junction[clampi(i + step, 0, last)]:
			return false
	for step in range(2, 5):
		if junction[maxi(i - step, 0)] or junction[mini(i + step, last)]:
			return true
	return false


# Spots beside a street every `spacing` meters, `off` from its middle, as
# [point, direction away from the street].
func _spots(street: TownPlan.Street, side: float, off: float, spacing: float, from: float,
		reach: float) -> Array:
	var found: Array = []
	var next := from
	var run := 0.0
	for i in range(1, street.points.size()):
		run += street.points[i - 1].distance_to(street.points[i])
		if run < next:
			continue
		next += spacing
		var away := street.ways[i].orthogonal() * side
		var at := street.points[i] + away * off
		if absf(at.x) <= reach and not _plan.on_road(at, street, 0.3):
			found.append([_clear_of_shops(at), away])
	return found


# A post that would stand before a shop moves along to the nearest gap between them.
func _clear_of_shops(at: Vector2) -> Vector2:
	if shop_gaps.is_empty() or at.x < shop_gaps[0].x - 1.0 or at.x > shop_gaps[-1].x + 1.0 \
			or at.y > shop_gaps[0].y or at.y < shop_gaps[0].y - 2.5:
		return at
	var best := shop_gaps[0].x
	for gap in shop_gaps:
		if absf(gap.x - at.x) < absf(best - at.x):
			best = gap.x
	# Not onto the street ahead of your door.
	return at if absf(best - at.x) > 5.0 else Vector2(best, at.y)


# Posts stand behind the pavement on your street, and by the kerb in town where lots come close.
func _post_line(street: TownPlan.Street, main: bool) -> float:
	return street.width / 2.0 + (street.pavement + 0.7 if main else 0.5)


func _lamps(street: TownPlan.Street, number: int) -> void:
	var main := number == 0
	# Your street's lamps run half as far as the road does.
	var spots := _spots(street, 1.0, _post_line(street, main), lamp_spacing if main else 26.0, 217.0 if main else 8.0,
			210.0 if main else INF)
	for i in spots.size():
		var at: Vector2 = spots[i][0]
		var toward: Vector2 = -spots[i][1]
		var turn := Basis(Vector3.UP, atan2(toward.x, toward.y))
		var base := Vector3(at.x, 0.0, at.y)
		posts.append(at)
		_box(_tall, base + Vector3(0.0, 0.2, 0.0), Vector3(0.3, 0.4, 0.3), iron, turn)
		_box(_tall, base + Vector3(0.0, 2.2, 0.0), Vector3(0.11, 4.4, 0.11), iron, turn)
		_box(_tall, base + turn * Vector3(0.0, 4.4, 0.45), Vector3(0.08, 0.08, 1.0), iron, turn)
		var head := base + turn * Vector3(0.0, 0.0, 0.9)
		_box(_tall, head + Vector3(0.0, 4.34, 0.0), Vector3(0.5, 0.12, 0.5), iron, turn)
		_box(_lamp_heads, head + Vector3(0.0, 4.18, 0.0), Vector3(0.26, 0.2, 0.26), lamp_glow, turn)
		if main and absf(at.x) < lit_reach:
			# A house can stand in reach of a lamp, and its walls have to stop the light.
			_light(head).shadow_enabled = true
		elif street.downtown and i % 2 == 0:
			_light(head).distance_fade_enabled = true


func _light(head: Vector3) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = head + Vector3(0.0, 3.95, 0.0)
	light.omni_range = 11.0
	light.distance_fade_begin = downtown_light_reach
	light.distance_fade_length = 12.0
	light.light_color = lamp_glow
	light.light_energy = 0.0
	light.visible = false
	add_child(light)
	_lights.append(light)
	return light


# Poles with two cross arms, and wires that sag from each to the next.
func _poles(street: TownPlan.Street, number: int) -> void:
	var main := number == 0
	var previous: Array[Vector3] = []
	for spot: Array in _spots(street, -1.0, _post_line(street, main), pole_spacing, 210.0 if main else 3.0,
			210.0 if main else INF):
		var at: Vector2 = spot[0]
		var away: Vector2 = spot[1]
		var turn := Basis(Vector3.UP, atan2(away.x, away.y))
		var base := Vector3(at.x, 0.0, at.y)
		posts.append(at)
		_box(_tall, base + Vector3(0.0, 3.9, 0.0), Vector3(0.22, 7.8, 0.22), wood, turn)
		var ends: Array[Vector3] = []
		for height: float in [7.4, 6.8]:
			_box(_tall, base + Vector3(0.0, height, 0.0), Vector3(0.1, 0.1, 1.5), wood, turn)
			for offset: float in [-0.62, -0.3, 0.3, 0.62]:
				_box(_tall, base + turn * Vector3(0.0, height + 0.1, offset),
						Vector3(0.07, 0.11, 0.07), iron, turn)
			for offset: float in [-0.62, 0.62]:
				ends.append(base + turn * Vector3(0.0, height + 0.14, offset))
		# No wire over a long gap, where a junction took a pole out.
		if not previous.is_empty() and previous[0].distance_to(ends[0]) < pole_spacing * 2.0:
			for i in ends.size():
				_sag(previous[i], ends[i])
		previous = ends


# Adds the short straight pieces of one hanging wire.
func _sag(from: Vector3, to: Vector3) -> void:
	var last := from
	for i in range(1, 7):
		var share := i / 6.0
		var point := from.lerp(to, share)
		point.y -= 4.0 * share * (1.0 - share) * 0.45
		var span := point - last
		var along := span.normalized()
		var side := along.cross(Vector3.UP).normalized()
		_wires.append(Transform3D(Basis(along * span.length(), side.cross(along), side),
				(last + point) / 2.0))
		last = point


func _hang_wires() -> void:
	var wire := BoxMesh.new()
	wire.size = Vector3(1.0, 0.018, 0.018)
	var material := StandardMaterial3D.new()
	material.albedo_color = iron
	wire.material = material
	var squares: Dictionary[Vector2i, Array] = {}
	for place in _wires:
		var square := _square(place.origin)
		if not squares.has(square):
			squares[square] = []
		squares[square].append(place)
	for square in squares:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = wire
		many.instance_count = squares[square].size()
		for i in many.instance_count:
			many.set_instance_transform(i, squares[square][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 360.0
		add_child(node)


func _square(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x, at.z) / chunk_size).floor())


func _tool(into: Dictionary[Vector2i, SurfaceTool], at: Vector3) -> SurfaceTool:
	var square := _square(at)
	if not into.has(square):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		into[square] = tool
	return into[square]


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float, color: Color) -> void:
	var tool := _tool(_flat, Vector3(a.x, 0.0, a.y))
	# Wound so the face looks up, whichever side of the street it is on.
	var points := [a, b, c, d] if (b - a).cross(c - a) > 0.0 else [a, d, c, b]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(color)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(points[i].x, y, points[i].y))


# The upright edge of a kerb, seen from the road.
func _face(a: Vector2, b: Vector2, low: float, high: float, color: Color, toward: Vector2) -> void:
	var tool := _tool(_flat, Vector3(a.x, 0.0, a.y))
	var points := [Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high, b.y),
			Vector3(a.x, high, a.y)]
	var normal := Vector3(toward.x, 0.0, toward.y)
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0:
		points = [points[0], points[3], points[2], points[1]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(color)
		tool.set_normal(normal)
		tool.add_vertex(points[i])


func _box(into: Dictionary[Vector2i, SurfaceTool], middle: Vector3, size: Vector3, color: Color,
		turn: Basis) -> void:
	var vertices: PackedVector3Array = _unit[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = _unit[Mesh.ARRAY_NORMAL]
	var tool := _tool(into, middle)
	for index: int in _unit[Mesh.ARRAY_INDEX]:
		tool.set_color(color)
		tool.set_normal(turn * normals[index])
		tool.add_vertex(middle + turn * (vertices[index] * size))


func _finish(tools: Dictionary[Vector2i, SurfaceTool], material: Material, shadows: bool) -> void:
	for square in tools:
		var node := MeshInstance3D.new()
		node.mesh = tools[square].commit()
		node.material_override = material
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	tools.clear()
