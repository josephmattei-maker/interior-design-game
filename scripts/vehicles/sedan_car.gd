# The 70s sedan: the first mid-tier car. Four doors, a boot, chrome bumpers, a steel-wheel stance.
# Same cabin and driver as the hatchback, so it drives the same way, only quicker and longer.
class_name SedanCar
extends Car


func _init() -> void:
	super()
	id = &"sedan"
	label = "70s sedan"
	_scene = preload("res://assets/models/vehicles/sedan.glb")
	_paint_material = "car_body"
	_head_at = Vector3(0.60, 0.56, 2.27)
	_tail_at = Vector3(0.56, 0.72, -2.27)
	wheel_radius = 0.31
	half_base = 1.31
	radius = 0.92
	half_size = Vector2(0.9, 2.3)
	chase = 6.2
	chase_height = 2.5
	top_speed = 19.0
	sprint_speed = 19.0
	pedal_pull = 4.0
	grass_speed = 0.55
	grass_grip = 0.55
	road_grip = 7.8


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(23.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
