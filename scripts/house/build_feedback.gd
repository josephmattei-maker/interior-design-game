# A sound for every change to the house, and a puff of dust where something new lands.
class_name BuildFeedback
extends Node3D

const MIX_RATE := 22050

@export var data: HouseData
@export var lot: LotSettings
@export var volume_db: float = -8.0
@export var dust_color := Color(0.95, 0.92, 0.85, 0.7)
@export var dust_amount: int = 36
@export var spark_color := Color(1.0, 0.86, 0.42)
@export var spark_amount: int = 16

var _player := AudioStreamPlayer.new()
var _thud := _tone(150.0, 55.0, 0.22, 0.35)
var _knock := _tone(420.0, 250.0, 0.09, 0.2)
var _pop := _tone(520.0, 160.0, 0.12, 0.05)
var _tick := _tone(1300.0, 900.0, 0.03, 0.02)
# One drop sound for each ItemDef.MaterialSound: wood, fabric, metal, ceramic, stone.
var _drops: Array[AudioStreamWAV] = [_tone(260.0, 140.0, 0.12, 0.25), _tone(130.0, 70.0, 0.14, 0.6),
		_tone(760.0, 690.0, 0.22, 0.04), _tone(1150.0, 940.0, 0.12, 0.05),
		_tone(190.0, 90.0, 0.16, 0.55)]
var _taps := AudioStreamPlayer.new()
# What changed this frame, so one edit makes one sound.
var _added_cells: Array[Vector2i] = []
var _added_walls: Array[Vector3i] = []
var _removed := false
var _queued := false


func _ready() -> void:
	_player.volume_db = volume_db
	_player.bus = &"Effects"
	_taps.bus = &"Effects"
	add_child(_player)
	_taps.volume_db = volume_db
	_taps.max_polyphony = 4
	add_child(_taps)
	data.room_added.connect(_on_room_added)
	data.room_removed.connect(_on_room_removed)
	data.walls_changed.connect(_on_walls_changed)


## The sound of a thing landing, by what it is made of, and a few sparks where it landed.
func play_drop(item: ItemDef, at: Vector3) -> void:
	_tap(_drops[item.material_sound], 0.0)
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


## The small tick of the pointer crossing a panel tile.
func play_tick() -> void:
	_tap(_tick, -12.0)


func _tap(stream: AudioStreamWAV, quieter_db: float) -> void:
	_taps.stream = stream
	_taps.volume_db = volume_db + quieter_db
	_taps.pitch_scale = randf_range(0.94, 1.06)
	_taps.play()


func _on_room_added(_floor: int, _room_id: int, cells: Array[Vector2i]) -> void:
	_added_cells.append_array(cells)
	_queue()


func _on_room_removed(_floor: int, _room_id: int, _cells: Array[Vector2i]) -> void:
	_removed = true
	_queue()


func _on_walls_changed(floor_index: int, edges: Array) -> void:
	for edge: Vector3i in edges:
		if data.get_floor(floor_index).walls.has(edge):
			_added_walls.append(edge)
		else:
			_removed = true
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
	if not _added_cells.is_empty():
		_player.stream = _thud
	elif not _added_walls.is_empty():
		_player.stream = _knock
	else:
		_player.stream = _pop
	if _removed or not cells.is_empty():
		_player.pitch_scale = randf_range(0.92, 1.08)
		_player.play()
	if not cells.is_empty():
		_puff(cells)
	_added_cells = []
	_added_walls = []
	_removed = false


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


## A short falling tone with some noise in it, made here so no sound files are needed.
static func _tone(from_hz: float, to_hz: float, seconds: float, noise: float) -> AudioStreamWAV:
	var count := int(MIX_RATE * seconds)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	var rough := 0.0
	for i in count:
		var progress := float(i) / count
		# Lower and rounder: a deep body note, a gentle swell in, and a smooth tail.
		phase += TAU * lerpf(from_hz, to_hz, progress) * 0.8 / MIX_RATE
		var loudness := pow(1.0 - progress, 2.0) * minf(i / (MIX_RATE * 0.01), 1.0)
		# Noise passed through a soft filter, so it thumps instead of hisses.
		rough = lerpf(rough, randf_range(-1.0, 1.0), 0.12)
		var body := sin(phase) * 0.8 + sin(phase * 0.5) * 0.35
		var value := lerpf(body, rough * 3.0, noise * 0.5 * (1.0 - progress)) * loudness
		bytes.encode_s16(i * 2, int(value * 15000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = bytes
	return stream
