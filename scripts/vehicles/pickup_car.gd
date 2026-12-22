# The 70s pickup: a two-seat cab with an open load bed. Rides high, grips well on grass.
class_name PickupCar
extends SedanCar


func _init() -> void:
	super()
	id = &"pickup"
	label = "70s pickup"
	_scene = preload("res://assets/models/vehicles/pickup.glb")
	_head_at = Vector3(0.70, 0.60, 2.46)
	_tail_at = Vector3(0.66, 0.84, -2.46)
	wheel_radius = 0.34
	half_base = 1.45
	radius = 0.98
	half_size = Vector2(0.95, 2.5)
	chase = 6.6
	chase_height = 2.8
	top_speed = 19.0
	sprint_speed = 19.0
	pedal_pull = 3.8
	grass_speed = 0.8
	grass_grip = 0.8
	grass_drag = 1.6
	road_grip = 8.0


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(47.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
