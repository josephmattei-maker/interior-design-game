# A roof over whatever floor plan has been built, shown in exterior view. The shape and the
# covering are part of the house and can be changed in the Roof tab, for the whole roof or one
# small square at a time. RoofProfile works out the heights; this builds the sheets, the boards
# along the edges and the flat roof's rim.
class_name HouseRoof
extends MeshInstance3D

## The roof changed shape.
signal rebuilt

const SHADER := preload("res://assets/shaders/roof.gdshader")
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
## The shapes a roof can have, by id.
const SHAPES: Dictionary[StringName, String] = {
	&"gable": "Gable", &"hip": "Hip", &"dutch": "Dutch gable", &"gambrel": "Gambrel",
	&"pyramid": "Pyramid", &"saltbox": "Saltbox", &"shed": "Shed", &"flat": "Flat"}
## The coverings: a name, the pattern the shader draws, and two colors.
const MATERIALS: Dictionary[StringName, Dictionary] = {
	&"terracotta": {"name": "Clay tiles", "kind": 0, "clay": Color(0.68, 0.3, 0.2), "ridge": Color(0.45, 0.19, 0.14)},
	&"slate": {"name": "Slate", "kind": 1, "clay": Color(0.22, 0.25, 0.3), "ridge": Color(0.1, 0.11, 0.14)},
	&"shingle": {"name": "Brown shingles", "kind": 2, "clay": Color(0.38, 0.28, 0.2), "ridge": Color(0.16, 0.12, 0.09)},
	&"charcoal": {"name": "Charcoal shingles", "kind": 2, "clay": Color(0.2, 0.21, 0.23), "ridge": Color(0.08, 0.08, 0.09)},
	&"green_metal": {"name": "Green metal", "kind": 3, "clay": Color(0.18, 0.4, 0.31), "ridge": Color(0.1, 0.22, 0.17)},
	&"red_metal": {"name": "Red metal", "kind": 3, "clay": Color(0.62, 0.15, 0.12), "ridge": Color(0.35, 0.08, 0.07)},
	&"thatch": {"name": "Thatch", "kind": 5, "clay": Color(0.62, 0.5, 0.28), "ridge": Color(0.35, 0.27, 0.14)},
	&"membrane": {"name": "Grey membrane", "kind": 4, "clay": Color(0.52, 0.54, 0.55), "ridge": Color(0.34, 0.35, 0.36)},
	&"green_roof": {"name": "Green roof", "kind": 6, "clay": Color(0.3, 0.45, 0.2), "ridge": Color(0.2, 0.3, 0.12)},
	&"grass": {"name": "Grass", "kind": 7, "clay": Color(0.3, 0.52, 0.12), "ridge": Color(0.45, 0.62, 0.16)},
}

@export var data: HouseData
@export var house: HouseView
@export var lot: LotSettings
@export var look: HouseLook
## How many grid cells the roof sticks out past the walls.
@export var overhang: int = 1
@export var drop_seconds: float = 0.35
## The board along the low edge of a roof, and how far a flat roof's rim stands up.
@export var fascia_height: float = 0.16
@export var rim_height: float = 0.32

var _shown := false
# The height of each grid corner the roof covers.
var _tops: Dictionary[Vector2i, float] = {}
var _queued := false
var _materials: Dictionary[StringName, ShaderMaterial] = {}
# The triangles of the sheets, three points each, and the square each belongs to.
var _sheet := PackedVector3Array()
var _squares: Array[Vector3i] = []
var _highlight := MeshInstance3D.new()


func _ready() -> void:
	visible = false
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.35, 0.65, 1.0, 0.45)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_highlight.material_override = glow
	_highlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_highlight)
	house.walls_rebuilt.connect(_queue)
	house.exterior_changed.connect(_on_exterior_changed)
	data.roof_changed.connect(_queue)


func _material_of(id: StringName) -> ShaderMaterial:
	if not _materials.has(id):
		var covering: Dictionary = MATERIALS.get(id, MATERIALS[&"terracotta"])
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter(&"kind", covering.kind)
		material.set_shader_parameter(&"clay", covering.clay)
		material.set_shader_parameter(&"ridge", covering.ridge)
		_materials[id] = material
	return _materials[id]


## The roof under a ray: {square, point}, or empty. A square is (cell x, cell y, story).
func pick(origin: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	for i in _squares.size():
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, direction, _sheet[i * 3],
				_sheet[i * 3 + 1], _sheet[i * 3 + 2])
		if hit != null and origin.distance_squared_to(hit) < nearest:
			nearest = origin.distance_squared_to(hit)
			best = {"square": _squares[i], "point": hit}
	return best


## The height of the roof surface over a spot on the ground, or 0 where there is none.
func height_under(at: Vector2) -> float:
	var hit := pick(Vector3(at.x, 100.0, at.y), Vector3.DOWN)
	return 0.0 if hit.is_empty() else (hit.point as Vector3).y


## Lights up squares of the roof, for painting them.
func highlight(squares: Array[Vector3i]) -> void:
	if squares.is_empty():
		_highlight.mesh = null
		return
	var wanted: Dictionary[Vector3i, bool] = {}
	for square in squares:
		wanted[square] = true
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := false
	for i in _squares.size():
		if wanted.has(_squares[i]):
			lit = true
			for corner in 3:
				tool.add_vertex(_sheet[i * 3 + corner] + Vector3(0.0, 0.03, 0.0))
	_highlight.mesh = tool.commit() if lit else null


func _on_exterior_changed(on: bool) -> void:
	_shown = on
	visible = on
	if not on:
		return
	_queue()
	# Settles onto the house from just above.
	position.y = 1.2
	create_tween().tween_property(self, ^"position:y", 0.0, drop_seconds) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


## The height of the roof above a point on the ground, or 0 where there is none.
func height_at(at: Vector2) -> float:
	return _tops.get(Vector2i(((at + lot.size_m() / 2.0) / lot.cell_size).round()), 0.0)


func _queue() -> void:
	if _shown and not _queued:
		_queued = true
		_build.call_deferred()


func _build() -> void:
	_queued = false
	_tops.clear()
	_sheet.clear()
	_squares.clear()
	# One surface of the mesh for each covering in use.
	var tools: Dictionary[StringName, SurfaceTool] = {}
	for floor_index in HouseData.MAX_FLOORS:
		_add_story(tools, floor_index)
	var built := ArrayMesh.new()
	for id in tools:
		tools[id].commit(built)
		built.surface_set_material(built.get_surface_count() - 1, _material_of(id))
	mesh = built if not tools.is_empty() else null
	rebuilt.emit()


# The surface being built for the covering of a square.
func _surface(tools: Dictionary[StringName, SurfaceTool], square: Vector3i) -> SurfaceTool:
	var id := StringName(data.roof_paint.get(square, data.roof[1]))
	if not tools.has(id):
		tools[id] = SurfaceTool.new()
		tools[id].begin(Mesh.PRIMITIVE_TRIANGLES)
	return tools[id]


## Roofs whatever part of a story has nothing built on top of it.
func _add_story(tools: Dictionary[StringName, SurfaceTool], floor_index: int) -> void:
	var shape := StringName(data.roof[0])
	var reach := 0 if shape == &"flat" else overhang
	var cells: Dictionary[Vector2i, bool] = {}
	var top := floor_index + 1 == HouseData.MAX_FLOORS
	for tile: Vector2i in data.get_floor(floor_index).tiles:
		# A porch or balcony upstairs covers the room below as much as a room does.
		if not data.indoor(floor_index, tile) \
				or (not top and data.get_floor(floor_index + 1).tiles.has(tile)):
			continue
		for x in range(-reach, reach + 1):
			for y in range(-reach, reach + 1):
				# A lower roof stops at the walls of the story above.
				var cell := tile + Vector2i(x, y)
				if top or not data.get_floor(floor_index + 1).tiles.has(cell):
					cells[cell] = true
	if cells.is_empty():
		return
	var profile := RoofProfile.new(cells, lot.cell_size, shape, reach)
	profile.height_scale = float(data.roof[3]) / 100.0
	# Just over the top of the walls.
	var wall_top := house.floor_top(floor_index) + house.wall_height(floor_index)
	var eaves := wall_top + 0.01
	eaves += 0.04 if shape == &"flat" else -profile.drop()
	var half := lot.size_m() / 2.0
	for cell in cells:
		var corners: Array[Vector3] = []
		for step in CORNERS:
			var corner := cell + step
			var at := Vector2(corner) * lot.cell_size - half
			var height := eaves + profile.rise(corner)
			# Over a room the roof never dips into it, as it would where it meets a story above.
			if _over_room(floor_index, corner):
				height = maxf(height, wall_top + 0.01)
			corners.append(Vector3(at.x, height, at.y))
			_tops[corner] = maxf(_tops.get(corner, 0.0), height)
		# Split along the level diagonal, so the hips come out as straight lines.
		var order := [0, 1, 2, 0, 2, 3] if is_equal_approx(corners[0].y, corners[2].y) \
				else [0, 1, 3, 1, 2, 3]
		var square := Vector3i(cell.x, cell.y, floor_index)
		var tool := _surface(tools, square)
		for i in range(0, 6, 3):
			_triangle(tool, corners[order[i]], corners[order[i + 1]], corners[order[i + 2]])
			_sheet.append_array(PackedVector3Array(
					[corners[order[i]], corners[order[i + 1]], corners[order[i + 2]]]))
			_squares.append(square)
	_close_edges(tools, profile, floor_index, eaves, shape == &"flat")


# True if a grid corner has a room of this story on every side.
func _over_room(floor_index: int, corner: Vector2i) -> bool:
	for step in CORNERS:
		if not data.indoor(floor_index, corner - step):
			return false
	return true


func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for point: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.add_vertex(point)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(tool, a, b, c)
	_triangle(tool, a, c, d)


## Boards along every open side of the roof: a fascia under a low edge, the closed triangle of
## a gable end, and the rim around a flat roof.
func _close_edges(tools: Dictionary[StringName, SurfaceTool], profile: RoofProfile,
		floor_index: int, eaves: float,
		rimmed: bool) -> void:
	var half := lot.size_m() / 2.0
	for cell in profile.cells:
		for side in RoofProfile.SIDES:
			if profile.cells.has(cell + side):
				continue
			# Against the story above there is its wall, and a board would hang into the room below.
			if floor_index + 1 < HouseData.MAX_FLOORS \
					and data.get_floor(floor_index + 1).tiles.has(cell + side):
				continue
			var tool := _surface(tools, Vector3i(cell.x, cell.y, floor_index))
			# The two corners of this cell side, found by which way it faces.
			var from := cell + (Vector2i(1, 0) if side.x > 0 else Vector2i(0, 1) if side.y > 0 else Vector2i.ZERO)
			var to := from + (Vector2i(0, 1) if side.x != 0 else Vector2i(1, 0))
			var a := Vector2(from) * lot.cell_size - half
			var b := Vector2(to) * lot.cell_size - half
			var rise_a := profile.rise(from)
			var rise_b := profile.rise(to)
			var a_top := Vector3(a.x, eaves + rise_a, a.y)
			var b_top := Vector3(b.x, eaves + rise_b, b.y)
			var low := eaves if maxf(rise_a, rise_b) > fascia_height * 2.0 else eaves + minf(rise_a, rise_b) - fascia_height
			if rimmed:
				# The rim stands up from the roof, with a painted board on its outside.
				var lift := Vector3(0.0, rim_height, 0.0)
				_quad(tool, a_top - Vector3(0.0, fascia_height, 0.0), b_top - Vector3(0.0, fascia_height, 0.0),
						b_top + lift, a_top + lift)
				continue
			var a_low := Vector3(a.x, minf(low, a_top.y - fascia_height), a.y)
			var b_low := Vector3(b.x, minf(low, b_top.y - fascia_height), b.y)
			_quad(tool, a_low, b_low, b_top, a_top)
