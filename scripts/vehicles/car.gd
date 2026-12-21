# The yellow 1970s hatchback: the first car. Its front wheels steer and all four turn as it rolls.
# From the driver's seat the glass is cleared so the road can be seen.
class_name Car
extends Vehicle

const MODEL := preload("res://assets/models/vehicles/hatchback.glb")

var _front: Array[Node3D] = []
var _rear: Array[Node3D] = []
var _glass: StandardMaterial3D
var _glass_alpha := 1.0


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
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	for name: String in ["wheel_fl", "wheel_fr"]:
		_front.append(_model.get_node(name) as Node3D)
	for name: String in ["wheel_rl", "wheel_rr"]:
		_rear.append(_model.get_node(name) as Node3D)
	var body := _model.get_node(^"body") as MeshInstance3D
	for surface in body.mesh.get_surface_count():
		var material := body.mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null and material.resource_name == "car_glass":
			_glass = material.duplicate() as StandardMaterial3D
			_glass_alpha = _glass.albedo_color.a
			body.set_surface_override_material(surface, _glass)


func is_solid() -> bool:
	return true


# In the near lane of your street, a little way along from the garage post.
func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(9.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)


func bumpers() -> PackedFloat32Array:
	return PackedFloat32Array([half_base, -half_base, 0.0])


func set_driven(on: bool, behind: bool) -> void:
	if _glass != null:
		_glass.albedo_color.a = 0.1 if on and not behind else _glass_alpha


func pose(ground: float) -> void:
	super(ground)
	var spin := Basis(Vector3.RIGHT, _turned / wheel_radius)
	for wheel in _front:
		wheel.basis = Basis(Vector3.UP, -_steer) * spin
	for wheel in _rear:
		wheel.basis = spin
