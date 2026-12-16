# Bottom slider that turns the camera. Shift snaps it to the four corner views.
extends HSlider

## Sent when the player moves the slider. Yaw is in degrees.
signal yaw_requested(yaw: float)

## The first corner angle, and the gap between corners.
@export var first_corner_degrees: float = 45.0
@export var corner_step_degrees: float = 90.0


func _ready() -> void:
	value_changed.connect(_on_value_changed)


## Moves the handle to match the camera, without asking it to turn again.
func show_yaw(yaw: float) -> void:
	set_value_no_signal(yaw)


func _on_value_changed(yaw: float) -> void:
	if Input.is_action_pressed(&"snap_rotation"):
		yaw = _nearest_corner(yaw)
		set_value_no_signal(yaw)
	yaw_requested.emit(yaw)


func _nearest_corner(yaw: float) -> float:
	# Kept inside the slider's range, so the handle never jumps to the other end.
	var last := first_corner_degrees + corner_step_degrees * (ceilf(360.0 / corner_step_degrees) - 1.0)
	return clampf(snappedf(yaw - first_corner_degrees, corner_step_degrees) + first_corner_degrees,
			first_corner_degrees, last)
