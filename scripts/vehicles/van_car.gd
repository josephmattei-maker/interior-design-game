# The 70s van: tall, boxy and cab-forward. Slower than the other mid-tier cars but it grips well
# and shrugs off rough ground. Same cabin and driver as the hatchback.
class_name VanCar
extends SedanCar


func _init() -> void:
	super()
	id = &"van"
	label = "70s van"
	_scene = preload("res://assets/models/vehicles/van.glb")
	_head_at = Vector3(0.60, 0.56, 2.16)
	_tail_at = Vector3(0.56, 0.72, -2.16)
	half_base = 1.27
	radius = 0.9
	half_size = Vector2(0.9, 2.2)
	chase = 6.4
	chase_height = 2.9
	top_speed = 18.0
	sprint_speed = 18.0
	pedal_pull = 3.6
	grass_speed = 0.7
	grass_grip = 0.7
	grass_drag = 1.8
	road_grip = 8.2


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(39.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
