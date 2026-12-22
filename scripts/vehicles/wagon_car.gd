# The 70s station wagon: the sedan stretched, with a tailgate and a roof rack. Roomy and steady.
class_name WagonCar
extends SedanCar


func _init() -> void:
	super()
	id = &"wagon"
	label = "70s wagon"
	_scene = preload("res://assets/models/vehicles/wagon.glb")
	_tail_at = Vector3(0.56, 0.72, -2.35)
	_head_at = Vector3(0.60, 0.56, 2.35)
	wheel_radius = 0.31
	half_base = 1.35
	radius = 0.95
	half_size = Vector2(0.9, 2.4)
	chase = 6.4
	top_speed = 19.5
	sprint_speed = 19.5
	grass_speed = 0.6
	grass_grip = 0.6


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(31.0, layout.road_middle(lot) - layout.road_width / 2.0 + 1.1)
