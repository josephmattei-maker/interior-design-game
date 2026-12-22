# Dollhouse camera: a pivot on the ground with a narrow-lens camera on an arm.
# The pivot is the middle of the screen: the wheel zooms towards it and the view turns around it.
class_name CameraRig
extends Node3D

## Sent when zoom or tilt changes. The farthest visible thing is this far from the camera.
signal view_depth_changed(far_distance: float)
## Sent whenever the view turns. Yaw is in degrees, 0 to 360.
signal camera_rotated(yaw: float)
## Sent when keys pick a new angle, so the slider can follow.
signal yaw_target_changed(yaw: float)

@export var lot: LotSettings

@export_group("Angle")
@export var start_yaw_degrees: float = 45.0
## How far the camera looks down at the start, and the limits when tilting.
@export var start_pitch_degrees: float = 35.0
@export var min_pitch_degrees: float = 20.0
@export var max_pitch_degrees: float = 75.0
## Lens angle. Smaller looks flatter, larger shows more perspective. Keep it below twice the min pitch.
@export_range(5.0, 35.0) var fov_degrees: float = 20.0
## Degrees tilted per pixel of vertical Ctrl+drag. A negative value reverses the direction.
@export var tilt_degrees_per_pixel: float = 0.2
## Degrees turned by one press of a rotate key or one Ctrl+scroll notch.
@export var rotate_step_degrees: float = 45.0
## Higher values reach the requested angle faster.
@export var rotate_smoothing: float = 12.0
## Scales all the smoothings: higher is stiffer, lower is more slippery. The settings set it.
var stiffness := 1.0

@export_group("Pan")
## WASD and arrow speed, in screen heights per second, so it feels the same at every zoom.
@export var key_pan_speed: float = 0.8
## How far past the lot edge the screen center may go, in meters.
@export var pan_margin: float = 4.0
## Higher values reach the panned-to spot or the focused object faster.
@export var pan_smoothing: float = 10.0

@export_group("Zoom")
## Zoom is the height of the view in meters at the screen center: smaller means closer.
@export var min_size: float = 8.0
@export var max_size: float = 90.0
@export var start_size: float = 46.0
## How much one wheel notch changes the zoom (1.15 = 15 percent).
@export var zoom_step: float = 1.15
## Higher values reach the target zoom faster.
@export var zoom_smoothing: float = 12.0
## Extra depth kept in front of and behind the view, so tall things are not cut off.
@export var depth_margin: float = 10.0

var _size: float
var _target_size: float
var _pitch: float
var _yaw: float
var _target_yaw: float
var _focus_target: Node3D
# The start screen's wide, low view over the town. The view from before is kept in
# _vista_saved and comes back when it ends, and that is what the save file gets meanwhile.
const VISTA_LIFT := 9.0
var _vista := false
var _vista_saved := {}
var _vista_fov := 20.0
# Where the pivot is gliding to.
var _target_position: Vector3

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_target_yaw = fposmod(start_yaw_degrees, 360.0)
	_set_yaw(_target_yaw)
	yaw_target_changed.emit(_target_yaw)
	_pitch = clampf(start_pitch_degrees, min_pitch_degrees, max_pitch_degrees)
	_target_size = clampf(start_size, min_size, max_size)
	_size = _target_size
	_camera.fov = fov_degrees
	_target_position = position
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	# Exact match, so Ctrl+scroll (rotate) and scroll (zoom) stay separate.
	if event.is_action_pressed(&"zoom_in", false, true):
		if not _zoom_locked():
			_zoom(1.0 / zoom_step)
	elif event.is_action_pressed(&"zoom_out", false, true):
		if not _zoom_locked():
			_zoom(zoom_step)
	elif event.is_action_pressed(&"camera_rotate_left", false, true):
		_step_yaw(-1)
	elif event.is_action_pressed(&"camera_rotate_right", false, true):
		_step_yaw(1)
	elif event.is_action_pressed(&"focus_selected") and is_instance_valid(_focus_target):
		_move_to(_focus_target.global_position)
	elif event is InputEventMouseMotion:
		_drag(event as InputEventMouseMotion)


func _process(delta: float) -> void:
	_pan_with_keys(delta)
	_ease_pan(delta)
	_ease_yaw(delta)
	_ease_zoom(delta)


# The wheel scrolls menus and lists; the view stays where it is while the pointer is on any
# control or a menu is open.
func _zoom_locked() -> bool:
	if get_viewport().gui_get_hovered_control() != null:
		return true
	return get_tree().get_nodes_in_group(&"modal_ui").any(
			func(panel: Node) -> bool: return (panel as CanvasItem).is_visible_in_tree())


## Where the view is and how it is turned and zoomed, for the save file.
func state() -> Dictionary:
	if _vista:
		return _vista_saved
	return {"x": _target_position.x, "z": _target_position.z, "size": _target_size,
			"yaw": _target_yaw, "pitch": _pitch}


## Puts a saved view back at once, without gliding there.
func restore(saved: Dictionary) -> void:
	if not saved.has_all(["x", "z", "size", "yaw", "pitch"]):
		return
	if _vista:
		_vista_saved = saved
		return
	_target_position = Vector3(saved.x, position.y, saved.z)
	position = _target_position
	_target_size = clampf(saved.size, min_size, max_size)
	_size = _target_size
	_pitch = clampf(saved.pitch, min_pitch_degrees, max_pitch_degrees)
	_target_yaw = fposmod(saved.yaw, 360.0)
	_set_yaw(_target_yaw)
	yaw_target_changed.emit(_target_yaw)
	_place_camera()


## The object F moves to. The selection system (ticket 308) sets this; null clears it.
func set_focus_target(target: Node3D) -> void:
	_focus_target = target


## A low, wide look over the town with the sky above it, for the start screen. Off puts the
## ordinary building view back.
func vista(on: bool) -> void:
	if on == _vista:
		return
	if on:
		_vista_saved = state()
		_vista = true
		_vista_fov = 52.0
		_camera.fov = _vista_fov
		_pitch = 13.0
		_target_size = 70.0
		_size = _target_size
		_target_position = Vector3(0.0, position.y + VISTA_LIFT, 0.0)
		position = _target_position
		_place_camera()
	else:
		_vista = false
		_camera.fov = fov_degrees
		position.y -= VISTA_LIFT
		_target_position.y = position.y
		var back := _vista_saved
		_vista_saved = {}
		if back.is_empty():
			_pitch = clampf(start_pitch_degrees, min_pitch_degrees, max_pitch_degrees)
			_target_size = clampf(start_size, min_size, max_size)
			_size = _target_size
			_place_camera()
		else:
			restore(back)


## Turns on and on, as the start screen does behind the menu.
func drift(degrees: float) -> void:
	_target_yaw = fposmod(_target_yaw + degrees, 360.0)
	_yaw = _target_yaw
	_set_yaw(_yaw)


## Turns smoothly to an angle in degrees. The slider calls this.
func turn_to(yaw: float) -> void:
	_target_yaw = fposmod(yaw, 360.0)


## Goes to the next multiple of the step angle, left (-1) or right (1).
func _step_yaw(direction: int) -> void:
	var steps := _target_yaw / rotate_step_degrees
	var next := floorf(steps + 0.001) + 1.0 if direction > 0 else ceilf(steps - 0.001) - 1.0
	turn_to(next * rotate_step_degrees)
	yaw_target_changed.emit(_target_yaw)


func _ease_yaw(delta: float) -> void:
	if _yaw == _target_yaw:
		return
	# lerp_angle takes the short way round, for example from 350 to 10 degrees.
	var weight := 1.0 - exp(-rotate_smoothing * stiffness * delta)
	var next := rad_to_deg(lerp_angle(deg_to_rad(_yaw), deg_to_rad(_target_yaw), weight))
	var left := absf(angle_difference(deg_to_rad(next), deg_to_rad(_target_yaw)))
	_set_yaw(_target_yaw if left < 0.001 else fposmod(next, 360.0))


func _set_yaw(yaw: float) -> void:
	_yaw = yaw
	rotation_degrees.y = yaw
	camera_rotated.emit(yaw)


func _ease_zoom(delta: float) -> void:
	if _size == _target_size:
		return
	# Frame-rate independent easing towards the target.
	var next := lerpf(_size, _target_size, 1.0 - exp(-zoom_smoothing * stiffness * delta))
	_size = _target_size if absf(next - _target_size) < 0.01 else next
	_place_camera()


func _zoom(factor: float) -> void:
	_target_size = clampf(_target_size * factor, min_size, max_size)


## Dragging pans. With Ctrl, moving up or down tilts instead. Shift does nothing.
func _drag(motion: InputEventMouseMotion) -> void:
	if _vista:
		return
	if motion.shift_pressed or not Input.is_action_pressed(&"camera_pan_drag"):
		return
	if motion.ctrl_pressed:
		_tilt(motion.relative.y * tilt_degrees_per_pixel)
	else:
		_pan(motion.position - motion.relative, motion.position)

func _tilt(degrees: float) -> void:
	_pitch = clampf(_pitch + degrees, min_pitch_degrees, max_pitch_degrees)
	_place_camera()


## Puts the camera on its arm for the current tilt and zoom.
func _place_camera() -> void:
	if _vista:
		_camera.rotation_degrees = Vector3(-_pitch, 0.0, 0.0)
		_camera.position = _camera.basis.z * (_size / (2.0 * tan(deg_to_rad(_vista_fov) / 2.0)))
		_camera.near = 0.5
		_camera.far = 3000.0
		view_depth_changed.emit(_camera.far)
		return
	var distance := _size / (2.0 * tan(deg_to_rad(fov_degrees) / 2.0))
	_camera.rotation_degrees = Vector3(-_pitch, 0.0, 0.0)
	_camera.position = _camera.basis.z * distance
	# Keep the near and far limits close around what is visible, which keeps shadows sharp.
	var depth := _size / (2.0 * tan(deg_to_rad(_pitch - fov_degrees / 2.0))) + depth_margin
	_camera.near = maxf(distance - depth, 1.0)
	_camera.far = distance + depth
	view_depth_changed.emit(_camera.far)


## Drags the ground with the mouse.
func _pan(from: Vector2, to: Vector2) -> void:
	_move_to(_target_position + _ground_point(from) - _ground_point(to))


## WASD and arrows, relative to the way the camera faces.
func _pan_with_keys(delta: float) -> void:
	if _vista:
		return
	# Ctrl+S and Ctrl+D are shortcuts, not panning.
	# Not while typing in the search box.
	if Input.is_key_pressed(KEY_CTRL) or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var input := Input.get_vector(&"pan_left", &"pan_right", &"pan_up", &"pan_down")
	if input == Vector2.ZERO:
		return
	_move_to(_target_position
			+ basis * Vector3(input.x, 0.0, input.y) * _size * key_pan_speed * delta)


func _ease_pan(delta: float) -> void:
	if position == _target_position:
		return
	var next := position.lerp(_target_position, 1.0 - exp(-pan_smoothing * stiffness * delta))
	position = _target_position if next.distance_to(_target_position) < 0.005 else next


## Sends the pivot to a spot on the ground, never far off the lot.
func _move_to(point: Vector3) -> void:
	var limit := lot.size_m() / 2.0 + Vector2(pan_margin, pan_margin)
	_target_position.x = clampf(point.x, -limit.x, limit.x)
	_target_position.z = clampf(point.z, -limit.y, limit.y)

## Where the view ray through a screen point meets the ground.
func _ground_point(screen_point: Vector2) -> Vector3:
	# The tilt limits keep every view ray pointing down, so there is always a hit.
	return GridService.screen_to_ground(_camera, screen_point)
