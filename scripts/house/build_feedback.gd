# A puff of dust where something new is built, and sparks where a thing lands.
class_name BuildFeedback
extends Node3D

@export var data: HouseData
@export var lot: LotSettings
@export var dust_color := Color(0.95, 0.92, 0.85, 0.7)
@export var dust_amount: int = 36
@export var spark_color := Color(1.0, 0.86, 0.42)
@export var spark_amount: int = 16

# What changed this frame, so one edit makes one puff.
var _added_cells: Array[Vector2i] = []
var _added_walls: Array[Vector3i] = []
var _queued := false


func _ready() -> void:
	data.room_added.connect(_on_room_added)
	data.walls_changed.connect(_on_walls_changed)


## A few sparks where a thing landed.
func play_drop(item: ItemDef, at: Vector3) -> void:
	_sparkle(at, maxf(item.size.x, item.size.z) / 2.0, item.size.y)


func _sparkle(at: Vector3, radius: float, height: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = spark_color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var spark := SphereMesh.new()
	spark.radius = 0.035
	spark.height = 0.07
	spark.radial_segments = 4
	spark.rings = 2
	spark.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var sparks := CPUParticles3D.new()
	sparks.mesh = spark
	sparks.amount = spark_amount
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.lifetime = 0.5
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = radius + 0.1
	sparks.emission_ring_inner_radius = radius
	sparks.emission_ring_height = 0.05
	sparks.direction = Vector3.UP
	sparks.spread = 45.0
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 1.0 + height
	sparks.gravity = Vector3(0.0, -2.5, 0.0)
	sparks.scale_amount_curve = shrink
	sparks.position = at + Vector3.UP * 0.1
	sparks.finished.connect(sparks.queue_free)
	add_child(sparks)
	sparks.emitting = true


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
	var points := PackedVector3Array()
	for i in dust_amount:
		var along := randf_range(-1.0, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		points.append(Vector3(along * half.x, 0.0, side * half.y) if i % 4 < 2
				else Vector3(side * half.x, 0.0, along * half.y))
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.radial_segments = 6
	ball.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = dust_color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var dust := CPUParticles3D.new()
	dust.mesh = ball
	dust.amount = dust_amount
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.lifetime = 0.6
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	dust.emission_points = points
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.6
	dust.initial_velocity_max = 1.8
	dust.gravity = Vector3(0.0, -1.5, 0.0)
	dust.scale_amount_curve = shrink
	dust.position = Vector3(middle.x, 0.15, middle.y)
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true
