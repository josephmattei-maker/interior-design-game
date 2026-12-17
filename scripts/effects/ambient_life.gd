# Small living things around the house: butterflies and birds by day, fireflies at night.
extends Node3D

@export var lot: LotSettings
@export var butterflies: int = 14
@export var birds: int = 5
@export var fireflies: int = 90
@export var wing_colors: Array[Color] = [
	Color(0.98, 0.72, 0.18), Color(0.95, 0.96, 0.98), Color(0.45, 0.65, 0.98), Color(0.96, 0.45, 0.3)]

var _random := RandomNumberGenerator.new()
# Each flyer: its node, the middle of its path, the path's radius, speed and starting point.
var _flyers: Array[Array] = []
var _day := Node3D.new()
var _glow: CPUParticles3D
var _time := 0.0


func _ready() -> void:
	add_child(_day)
	var half := lot.size_m() / 2.0
	for i in butterflies:
		var middle := Vector3(_random.randf_range(-half.x, half.x), _random.randf_range(0.5, 1.4),
				_random.randf_range(-half.y, half.y))
		_add_flyer(wing_colors[i % wing_colors.size()], 0.11, middle,
				_random.randf_range(0.8, 2.6), _random.randf_range(0.3, 0.7), 16.0)
	for i in birds:
		var middle := Vector3(_random.randf_range(-12.0, 12.0), _random.randf_range(9.0, 13.0),
				_random.randf_range(-12.0, 12.0))
		_add_flyer(Color(0.93, 0.94, 0.97), 0.26, middle, _random.randf_range(12.0, 26.0),
				_random.randf_range(0.1, 0.2), 7.0)
	_add_fireflies(half)


func _process(delta: float) -> void:
	_time += delta
	if not _day.visible:
		return
	for flyer in _flyers:
		var node: Node3D = flyer[0]
		var turn: float = _time * flyer[3] + flyer[4]
		var radius: float = flyer[2]
		var at: Vector3 = flyer[1] + Vector3(cos(turn) * radius,
				sin(turn * 3.1) * minf(radius, 2.0) * 0.12, sin(turn * 1.3) * radius * 0.7)
		var ahead := at - node.position
		node.position = at
		if ahead.length_squared() > 0.000001:
			node.rotation.y = atan2(-ahead.x, -ahead.z)
		var flap := sin(_time * flyer[5] + flyer[4]) * 0.9
		(node.get_child(0) as Node3D).rotation.z = flap
		(node.get_child(1) as Node3D).rotation.z = -flap


func _on_time_changed(_index: int, time: TimeOfDay) -> void:
	_day.visible = not time.night
	_glow.emitting = time.night
	_glow.visible = time.night


## Two flat wings that flap around the body.
func _add_flyer(color: Color, wing: float, middle: Vector3, radius: float, speed: float,
		flapping: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for point: Vector3 in [Vector3(0, 0, -wing * 0.35), Vector3(side * wing, 0, -wing * 0.5),
				Vector3(side * wing * 0.7, 0, wing * 0.45), Vector3(0, 0, -wing * 0.35),
				Vector3(side * wing * 0.7, 0, wing * 0.45), Vector3(0, 0, wing * 0.25)]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
		var half := MeshInstance3D.new()
		half.mesh = tool.commit()
		half.material_override = material
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(half)
	_day.add_child(node)
	_flyers.append([node, middle, radius, speed, _random.randf_range(0.0, TAU), flapping])


func _add_fireflies(half: Vector2) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(2.6, 2.3, 0.8)
	var speck := SphereMesh.new()
	speck.radius = 0.025
	speck.height = 0.05
	speck.radial_segments = 6
	speck.rings = 3
	speck.material = material
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.5, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	_glow = CPUParticles3D.new()
	_glow.mesh = speck
	_glow.amount = fireflies
	_glow.lifetime = 6.0
	_glow.preprocess = 6.0
	_glow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_glow.emission_box_extents = Vector3(half.x, 0.6, half.y)
	_glow.position.y = 0.8
	_glow.gravity = Vector3.ZERO
	_glow.spread = 180.0
	_glow.initial_velocity_min = 0.05
	_glow.initial_velocity_max = 0.35
	_glow.scale_amount_curve = fade
	_glow.emitting = false
	_glow.visible = false
	add_child(_glow)
