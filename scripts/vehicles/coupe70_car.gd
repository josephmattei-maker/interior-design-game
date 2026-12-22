# The 70s coupe: two doors, a long nose and a low roof. The quickest of the mid tier.
class_name Coupe70Car
extends SedanCar


func _init() -> void:
	super()
	id = &"coupe70"
	label = "70s coupe"
	_scene = preload("res://assets/models/vehicles/coupe70.glb")
	_head_at = Vector3(0.64, 0.56, 2.40)
	_tail_at = Vector3(0.60, 0.72, -2.38)
	half_base = 1.35
	radius = 0.92
	half_size = Vector2(0.9, 2.4)
	chase = 6.2
	chase_height = 2.4
	top_speed = 24.0
	sprint_speed = 24.0
	pedal_pull = 5.0
	grass_speed = 0.5
	grass_grip = 0.5
	road_grip = 7.4


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(63.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
