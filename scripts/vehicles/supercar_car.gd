# The supercars: low, wide and very fast, but twitchy on grass. Two colours share one class.
class_name SupercarCar
extends SedanCar

var _glb: String
var _slot: float


func _init(car_id: StringName = &"supercar_red", car_label := "red supercar", glb := "supercar_red", slot := 71.0) -> void:
	super()
	id = car_id
	label = car_label
	_glb = glb
	_slot = slot
	_scene = load("res://assets/models/vehicles/%s.glb" % glb)
	_head_at = Vector3(0.66, 0.50, 2.25)
	_tail_at = Vector3(0.62, 0.62, -2.25)
	_hips = Vector3(0.34, 0.34, -0.22)
	eye = Vector3(0.34, 1.0, -0.22)
	wheel_radius = 0.345
	half_base = 1.365
	radius = 0.95
	half_size = Vector2(1.0, 2.3)
	chase = 6.2
	chase_height = 2.2
	top_speed = 34.0
	sprint_speed = 34.0
	pedal_pull = 7.0
	grass_speed = 0.35
	grass_grip = 0.4
	road_grip = 8.5


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(_slot, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
