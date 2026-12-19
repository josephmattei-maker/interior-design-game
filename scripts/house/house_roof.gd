# A roof over whatever floor plan has been built, shown in exterior view. The shape and the
# covering are part of the house and can be changed in the Roof tab. RoofProfile works out the
# heights; this builds the sheets, the boards along the edges and the flat roof's rim.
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
var _material := ShaderMaterial.new()


func _ready() -> void:
	_material.shader = SHADER
	material_override = _material
	visible = false
	_apply_covering()
	house.walls_rebuilt.connect(_queue)
	house.exterior_changed.connect(_on_exterior_changed)
	data.roof_changed.connect(_on_roof_changed)


func _on_roof_changed() -> void:
	_apply_covering()
	_queue()


func _apply_covering() -> void:
	var covering: Dictionary = MATERIALS.get(StringName(data.roof[1]), MATERIALS[&"terracotta"])
	_material.set_shader_parameter(&"kind", covering.kind)
	_material.set_shader_parameter(&"clay", covering.clay)
	_material.set_shader_parameter(&"ridge", covering.ridge)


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
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var built := false
	for floor_index in HouseData.MAX_FLOORS:
		built = _add_story(tool, floor_index) or built
	mesh = tool.commit() if built else null
	rebuilt.emit()


## Roofs whatever part of a story has nothing built on top of it.
func _add_story(tool: SurfaceTool, floor_index: int) -> bool:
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
		return false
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
		for i in range(0, 6, 3):
			_triangle(tool, corners[order[i]], corners[order[i + 1]], corners[order[i + 2]])
	_close_edges(tool, profile, floor_index, eaves, shape == &"flat")
	return true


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
func _close_edges(tool: SurfaceTool, profile: RoofProfile, floor_index: int, eaves: float,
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
