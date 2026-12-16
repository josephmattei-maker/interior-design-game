# Dollhouse camera: a pivot on the ground with a narrow-lens camera on an arm.
# The pivot is the middle of the screen: the wheel zooms towards it and Ctrl+drag turns around it.
extends Node3D

## Sent when zoom or tilt changes. The farthest visible thing is this far from the camera.
signal view_depth_changed(far_distance: float)

@export var lot: LotSettings

@export_group("Angle")
@export var start_yaw_degrees: float = 45.0
## How far the camera looks down at the start, and the limits when tilting.
@export var start_pitch_degrees: float = 35.0
@export var min_pitch_degrees: float = 20.0
@export var max_pitch_degrees: float = 75.0
## Lens angle. Smaller looks flatter, larger shows more perspective. Keep it below twice the min pitch.
@export_range(5.0, 35.0) var fov_degrees: float = 20.0
## Degrees turned per pixel of Ctrl+drag. A negative value reverses the direction.
@export var rotate_degrees_per_pixel: float = 0.3
## Degrees tilted per pixel of vertical Shift+drag. A negative value reverses the direction.
@export var tilt_degrees_per_pixel: float = 0.2

@export_group("Zoom")
## Zoom is the height of the view in meters at the screen center: smaller means closer.
@export var min_size: float = 8.0
@export var max_size: float = 90.0
@export var start_size: float = 78.0
## How much one wheel notch changes the zoom (1.15 = 15 percent).
@export var zoom_step: float = 1.15
## Higher values reach the target zoom faster.
@export var zoom_smoothing: float = 12.0
## Extra depth kept in front of and behind the view, so tall things are not cut off.
@export var depth_margin: float = 10.0

var _size: float
var _target_size: float
var _pitch: float

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	rotation_degrees.y = start_yaw_degrees
	_pitch = clampf(start_pitch_degrees, min_pitch_degrees, max_pitch_degrees)
	_target_size = clampf(start_size, min_size, max_size)
	_size = _target_size
	_camera.fov = fov_degrees
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	# Exact match, so Ctrl+scroll (camera rotation) does not also zoom.
	if event.is_action_pressed(&"zoom_in", false, true):
		_zoom(1.0 / zoom_step)
	elif event.is_action_pressed(&"zoom_out", false, true):
		_zoom(zoom_step)
	elif event is InputEventMouseMotion:
		_drag(event as InputEventMouseMotion)


func _process(delta: float) -> void:
	if _size == _target_size:
		return
	# Frame-rate independent easing towards the target.
	var next := lerpf(_size, _target_size, 1.0 - exp(-zoom_smoothing * delta))
	_size = _target_size if absf(next - _target_size) < 0.01 else next
	_place_camera()


func _zoom(factor: float) -> void:
	_target_size = clampf(_target_size * factor, min_size, max_size)


## Dragging pans. With Shift it tilts instead, and with Ctrl it rotates.
func _drag(motion: InputEventMouseMotion) -> void:
	if not Input.is_action_pressed(&"camera_pan_drag"):
		return
	if motion.ctrl_pressed:
		rotation_degrees.y -= motion.relative.x * rotate_degrees_per_pixel
	elif motion.shift_pressed:
		_tilt(motion.relative.y * tilt_degrees_per_pixel)
	else:
		_pan(motion.position - motion.relative, motion.position)

func _tilt(degrees: float) -> void:
	_pitch = clampf(_pitch + degrees, min_pitch_degrees, max_pitch_degrees)
	_place_camera()


## Puts the camera on its arm for the current tilt and zoom.
func _place_camera() -> void:
	var distance := _size / (2.0 * tan(deg_to_rad(fov_degrees) / 2.0))
	_camera.rotation_degrees = Vector3(-_pitch, 0.0, 0.0)
	_camera.position = _camera.basis.z * distance
	# Keep the near and far limits close around what is visible, which keeps shadows sharp.
	var depth := _size / (2.0 * tan(deg_to_rad(_pitch - fov_degrees / 2.0))) + depth_margin
	_camera.near = maxf(distance - depth, 1.0)
	_camera.far = distance + depth
	view_depth_changed.emit(_camera.far)


## Drags the ground with the mouse, never moving the pivot off the lot.
func _pan(from: Vector2, to: Vector2) -> void:
	var offset := _ground_point(from) - _ground_point(to)
	var half := lot.size_m() / 2.0
	position.x = clampf(position.x + offset.x, -half.x, half.x)
	position.z = clampf(position.z + offset.z, -half.y, half.y)


## Where the view ray through a screen point meets the ground.
func _ground_point(screen_point: Vector2) -> Vector3:
	var origin := _camera.project_ray_origin(screen_point)
	var direction := _camera.project_ray_normal(screen_point)
	return origin - direction * (origin.y / direction.y)
