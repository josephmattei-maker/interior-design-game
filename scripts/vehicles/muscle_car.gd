# The brown muscle coupe: Car 2. Longer, wider and quicker than the hatchback, with the same
# cabin, so the driver sits and steers the same way.
class_name MuscleCar
extends Car


func _init() -> void:
	super()
	id = &"muscle"
	label = "muscle coupe"
	_scene = preload("res://assets/models/vehicles/muscle.glb")
	_paint_material = "car_brown"
	_head_at = Vector3(0.68, 0.565, 2.31)
	_tail_at = Vector3(0.58, 0.80, -2.33)
	wheel_radius = 0.335
	half_base = 1.36
	radius = 0.95
	half_size = Vector2(0.95, 2.4)
	chase = 6.4
	chase_height = 2.6
	top_speed = 18.0
	sprint_speed = 18.0
	pedal_pull = 4.6
	brake_pull = 8.0
	hand_brake_pull = 10.0
	grass_speed = 0.55
	grass_grip = 0.5
	road_grip = 8.0
	fast_steer = 0.12


# In the near lane, further along the street than the hatchback.
func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(16.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
