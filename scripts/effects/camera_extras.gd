# The miniature lens, hiding the interface, and taking photos of the house. Each frame it also
# tells the lens where the sun is and how fast the camera is moving, for flare and motion blur.
extends CanvasLayer

signal photo_taken(path: String)

@export var interface: CanvasLayer
@export var camera: Camera3D
@export var sun: DirectionalLight3D
## How quickly the motion smear follows the camera, per second.
@export var motion_smoothing: float = 14.0
## Photos go in this folder inside the player's Pictures folder.
@export var folder := "House Builder"

var _busy := false

var _pivot_before := Vector3.ZERO
var _motion := Vector2.ZERO

@onready var _lens: ColorRect = $Lens
@onready var _flash: ColorRect = $Flash


func _process(delta: float) -> void:
	if not _lens.visible or camera == null or sun == null:
		return
	var material := _lens.material as ShaderMaterial
	# The sun's place on screen comes from its direction alone, as it is far away.
	var to_sun := sun.global_basis.z
	var basis := camera.global_basis
	material.set_shader_parameter(&"flare_pos",
			Vector2(0.5, 0.5) + Vector2(to_sun.dot(basis.x), -to_sun.dot(basis.y)) * 0.7)
	var in_front := clampf(0.55 + to_sun.dot(-basis.z), 0.0, 1.0)
	material.set_shader_parameter(&"flare_power", in_front * clampf(sun.light_energy / 1.5, 0.0, 1.0))
	# Where the point the camera looked at last frame is on screen now says how far it moved.
	var pivot := camera.get_parent().global_position as Vector3
	var size := get_viewport().get_visible_rect().size
	var moved := (camera.unproject_position(_pivot_before) - size / 2.0) / size
	_motion = _motion.lerp(moved, 1.0 - exp(-motion_smoothing * delta))
	material.set_shader_parameter(&"motion", _motion * 6.0)
	_pivot_before = pivot


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_lens"):
		_lens.visible = not _lens.visible
	elif event.is_action_pressed(&"toggle_interface"):
		interface.visible = not interface.visible
	elif event.is_action_pressed(&"take_photo"):
		take_photo()


## Saves the view without the interface, with a flash to say it happened.
func take_photo() -> void:
	if _busy:
		return
	_busy = true
	var shown := interface.visible
	interface.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	interface.visible = shown
	var where := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join(folder)
	DirAccess.make_dir_recursive_absolute(where)
	var path := where.path_join("house %s.png" %
			Time.get_datetime_string_from_system().replace(":", "-").replace("T", " "))
	if picture.save_png(path) == OK:
		photo_taken.emit(path)
	_flash.modulate.a = 0.85
	create_tween().tween_property(_flash, ^"modulate:a", 0.0, 0.45)
	_busy = false
