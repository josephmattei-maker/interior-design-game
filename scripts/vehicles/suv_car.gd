# The 70s SUV: tall, boxy, big wheels. The best of the mid tier off the road.
class_name SuvCar
extends SedanCar


func _init() -> void:
	super()
	id = &"suv"
	label = "70s SUV"
	_scene = preload("res://assets/models/vehicles/suv.glb")
	_head_at = Vector3(0.64, 0.66, 2.05)
	_tail_at = Vector3(0.60, 0.82, -2.05)
	wheel_radius = 0.37
	half_base = 1.16
	radius = 0.95
	half_size = Vector2(0.95, 2.1)
	chase = 6.4
	chase_height = 2.9
	top_speed = 20.0
	sprint_speed = 20.0
	pedal_pull = 4.2
	grass_speed = 0.92
	grass_grip = 0.92
	grass_drag = 1.2
	road_grip = 8.0


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(55.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
