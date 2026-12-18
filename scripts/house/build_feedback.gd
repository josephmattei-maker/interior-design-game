# A little dust where something new is built or set down.
class_name BuildFeedback
extends Node3D

@export var data: HouseData
@export var lot: LotSettings
@export var dust_color := Color(0.95, 0.92, 0.85, 0.7)
@export var dust_amount: int = 36

# What changed this frame, so one edit makes one puff.
var _added_cells: Array[Vector2i] = []
var _added_walls: Array[Vector3i] = []
var _queued := false


func _ready() -> void:
	data.room_added.connect(_on_room_added)
	data.walls_changed.connect(_on_walls_changed)


## A little dust round a thing that was set down.
func play_drop(item: ItemDef, at: Vector3) -> void:
	var half := Vector2(item.size.x, item.size.z) / 2.0
	_dust(at, half, 10)


func _on_room_added(_floor: int, _room_id: int, cells: Array[Vector2i]) -> void:
	_added_cells.append_array(cells)
	_queue()


func _on_walls_changed(floor_index: int, edges: Array) -> void:
	for edge: Vector3i in edges:
		if data.get_floor(floor_index).walls.has(edge):
			_added_walls.append(edge)
	_queue()


func _queue() -> void:
	if not _queued:
		_queued = true
		_play.call_deferred()


func _play() -> void:
	_queued = false
	var cells := _added_cells
	if cells.is_empty():
		for edge in _added_walls:
			cells.append(Vector2i(edge.x, edge.y))
	if not cells.is_empty():
		_puff(cells)
	_added_cells = []
	_added_walls = []


## Dust kicked up around the edges of the area that the cells cover.
func _puff(cells: Array[Vector2i]) -> void:
	var low := Vector2(cells[0])
	var high := low
	for cell in cells:
		low = low.min(Vector2(cell))
		high = high.max(Vector2(cell) + Vector2.ONE)
	var half := (high - low) * lot.cell_size / 2.0
	var middle := (low + high) * lot.cell_size / 2.0 - lot.size_m() / 2.0
	_dust(Vector3(middle.x, 0.0, middle.y), half, dust_amount)


# Soft, thin clouds that spread low along the ground and fade.
func _dust(at: Vector3, half: Vector2, amount: int) -> void:
	var points := PackedVector3Array()
	for i in amount:
		var along := randf_range(-1.0, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		points.append(Vector3(along * half.x, 0.0, side * half.y) if i % 4 < 2
				else Vector3(side * half.x, 0.0, along * half.y))
	var soft := Gradient.new()
	soft.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var dot := GradientTexture2D.new()
	dot.gradient = soft
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = dot
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.45, 0.45)
	sheet.material = material
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(dust_color, 0.3), Color(dust_color, 0.0)])
	var dust := CPUParticles3D.new()
	dust.mesh = sheet
	dust.amount = amount
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.lifetime = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	dust.emission_points = points
	dust.direction = Vector3.UP
	dust.spread = 85.0
	dust.initial_velocity_min = 0.15
	dust.initial_velocity_max = 0.5
	dust.damping_min = 0.4
	dust.damping_max = 0.8
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.3
	dust.color_ramp = fade
	dust.position = at + Vector3.UP * 0.1
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true
