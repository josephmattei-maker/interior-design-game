# The motorbike: a road sport bike. Fast on tarmac, poor on grass. It handles like the dirt
# bike (same fork, bars, lean and rider) with its own model, numbers and a lower riding crouch.
class_name SportBike
extends DirtBike


func _init() -> void:
	super()
	id = &"sportbike"
	label = "motorbike"
	_paint_material = "bike_sport"
	_scene = preload("res://assets/models/vehicles/sportbike.glb")
	_head_axis = Vector3(0.0, 0.908, -0.418).normalized()
	_grip_at = Vector3(0.31, 0.945, 0.43)
	_pegs = [Vector3(0.22, 0.5, -0.30), Vector3(-0.22, 0.5, -0.30)]
	_seat = Vector3(0.0, 0.9, -0.3)
	wheel_radius = 0.31
	half_base = 0.72
	half_size = Vector2(0.4, 1.15)
	eye = Vector3(0.0, 1.5, 0.0)
	chase_height = 1.8
	look_height = 0.95
	top_speed = 16.0
	sprint_speed = 17.5
	pedal_pull = 5.2
	brake_pull = 9.0
	hand_brake_pull = 11.0
	coast_drag = 0.3
	grass_speed = 0.5
	grass_grip = 0.5
	grass_drag = 2.2
	road_grip = 8.5
	slow_steer = 0.55
	fast_steer = 0.11


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(7.2, layout.road_middle(lot) - layout.road_width / 2.0 - 0.9)
