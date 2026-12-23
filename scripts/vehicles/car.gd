# The yellow 1970s hatchback: the first car. Its front wheels steer and all four turn as it rolls.
# From the driver's seat the glass is cleared so the road can be seen.
class_name Car
extends Vehicle

var _scene: PackedScene = preload("res://assets/models/vehicles/hatchback.glb")

## The driver, drawn at the wheel.
var rider := Rider.new()
var _wheel: Node3D
var _turn := 0.0
var _front: Array[Node3D] = []
var _rear: Array[Node3D] = []
var _glass: StandardMaterial3D
var _glass_alpha := 1.0
var _driven := false
var _lens: StandardMaterial3D
var _tail: StandardMaterial3D
var _headlights: Array[SpotLight3D] = []
var _tail_lights: Array[OmniLight3D] = []

# The steering wheel's spin axis: along the car, tipped down at the front. The face looks back at
# the driver. It turns this far for each radian of the front wheels.
const WHEEL_AXIS := Vector3(0.0, -0.4472136, 0.8944272)
const WHEEL_RATIO := 3.0
const WHEEL_LOCK := 1.9
# How far round the hands follow it.
const HAND_TURN := 0.7
# Lamps: the front lamps sit at the corners of the grille, the tail lamps at the back corners.
var _head_at := Vector3(0.575, 0.562, 1.9)
var _tail_at := Vector3(0.56, 0.62, -1.88)
const DIM_TAIL := 0.9
const BRAKE_TAIL := 4.0
const LAMP_BEAM := 7.0
# Where the driver's hips are, and where the feet rest.
var _hips := Vector3(0.34, 0.50, -0.22)
const FEET: Array[Vector3] = [Vector3(0.45, 0.34, 0.30), Vector3(0.23, 0.34, 0.30)]


func _init() -> void:
	id = &"hatchback"
	label = "hatchback"
	board_verb = "get in"
	wheel_radius = 0.30
	half_base = 1.175
	radius = 0.78
	half_size = Vector2(0.8, 1.9)
	eye = Vector3(0.34, 1.17, -0.22)
	chase = 5.6
	chase_height = 2.4
	look_height = 0.9
	_paint_material = "car_yellow"
	top_speed = 14.0
	sprint_speed = 14.0
	back_speed = 3.0
	pedal_pull = 3.2
	brake_pull = 7.0
	hand_brake_pull = 9.0
	coast_drag = 0.9
	grass_speed = 0.6
	grass_grip = 0.6
	grass_drag = 2.5
	road_grip = 7.5
	slow_steer = 0.6
	fast_steer = 0.14


func _ready() -> void:
	_model = _scene.instantiate() as Node3D
	add_child(_model)
	for name: String in ["wheel_fl", "wheel_fr"]:
		_front.append(_model.get_node(name) as Node3D)
	for name: String in ["wheel_rl", "wheel_rr"]:
		_rear.append(_model.get_node(name) as Node3D)
	_wheel = _model.get_node(^"helm") as Node3D
	add_child(rider)
	rider.visible = false
	var body := _model.get_node(^"body") as MeshInstance3D
	for surface in body.mesh.get_surface_count():
		var material := body.mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null and material.resource_name == "car_glass":
			_glass = material.duplicate() as StandardMaterial3D
			_glass_alpha = _glass.albedo_color.a
			body.set_surface_override_material(surface, _glass)
		elif material != null and material.resource_name == "car_headlamp":
			_lens = material.duplicate() as StandardMaterial3D
			body.set_surface_override_material(surface, _lens)
		elif material != null and material.resource_name == "car_taillamp":
			_tail = material.duplicate() as StandardMaterial3D
			body.set_surface_override_material(surface, _tail)
	for material: StandardMaterial3D in [_lens, _tail]:
		if material != null:
			material.emission_enabled = true
			material.emission_energy_multiplier = 0.0
	if _lens != null:
		_lens.emission = Color(1.0, 0.94, 0.78)
	if _tail != null:
		_tail.emission = Color(1.0, 0.1, 0.04)
	_make_lamps()


func is_solid() -> bool:
	return true


func _make_lamps() -> void:
	for s in [1.0, -1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(_head_at.x * s, _head_at.y, _head_at.z)
		# A spot shines along its own -Z, so it is turned to face the front, tipped a little down.
		beam.rotation = Vector3(deg_to_rad(-4.0), PI, 0.0)
		beam.spot_range = 32.0
		beam.spot_angle = 30.0
		beam.spot_angle_attenuation = 0.7
		beam.light_color = Color(1.0, 0.93, 0.78)
		beam.light_energy = LAMP_BEAM
		beam.shadow_enabled = true
		beam.visible = false
		_model.add_child(beam)
		_headlights.append(beam)
		var glow := OmniLight3D.new()
		glow.position = Vector3(_tail_at.x * s, _tail_at.y, _tail_at.z - 0.1)
		glow.omni_range = 3.2
		glow.light_color = Color(1.0, 0.1, 0.05)
		glow.light_energy = 0.0
		glow.shadow_enabled = false
		_model.add_child(glow)
		_tail_lights.append(glow)


# Headlamps after dusk and tail lamps with them, brighter under the brake. Only a car someone is
# driving shows them.
func _light_lamps() -> void:
	var lit := _driven and dark
	for beam in _headlights:
		beam.visible = lit
	if _lens != null:
		_lens.emission_energy_multiplier = 2.5 if lit else 0.0
	var tail := BRAKE_TAIL if _driven and braking_lamps else (DIM_TAIL if lit else 0.0)
	if _tail != null:
		_tail.emission_energy_multiplier = tail
	for glow in _tail_lights:
		glow.light_energy = tail * 0.25
		glow.visible = tail > 0.0


# In the near lane of your street, a little way along from the garage post.
func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(9.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)


func bumpers() -> PackedFloat32Array:
	return PackedFloat32Array([half_base, -half_base, 0.0])


func set_driven(on: bool, behind: bool) -> void:
	_driven = on
	rider.visible = on
	if on:
		rider.show_whole(behind)
	if _glass != null:
		_glass.albedo_color.a = 0.1 if on and not behind else _glass_alpha


func pose(ground: float) -> void:
	super(ground)
	var spin := Basis(Vector3.RIGHT, _turned / wheel_radius)
	for wheel in _front:
		wheel.basis = Basis(Vector3.UP, -_steer) * spin
	for wheel in _rear:
		wheel.basis = spin
	_turn = clampf(_steer * WHEEL_RATIO, -WHEEL_LOCK, WHEEL_LOCK)
	_light_lamps()
	_wheel.basis = Basis(WHEEL_AXIS, _turn)
	if rider.visible:
		_seat_driver()


# Hands on the rim at the left and right of the wheel. They go round with it for a quarter turn or
# so, then slide along the rim, so they stay near nine and three o'clock.
func _seat_driver() -> void:
	var hands: Array[Vector3] = []
	var along: Array[Vector3] = []
	var palm: Array[Vector3] = []
	var turned := Basis(WHEEL_AXIS, clampf(_turn, -HAND_TURN, HAND_TURN))
	var forward := WHEEL_AXIS
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var out := turned * Vector3(s, 0.0, 0.0)
		# The rim, tipped with the wheel: x across, and up and forward a little.
		var point := _wheel.position + turned * Vector3(s * 0.17, 0.0, 0.0)
		hands.append(point)
		var up := turned * Vector3(0.0, 0.894, 0.447)
		along.append((forward * 0.6 + up * 0.55 - out * 0.3).normalized())
		palm.append((-out * 0.8 - forward * 0.2).normalized())
	rider.seat(_hips, hands, along, palm, FEET)
