# Draws the 3D text (room names, house names) again on top of the retro look, so it stays sharp. The
# labels move to a render layer of their own, which only this second camera sees.
class_name RetroText
extends SubViewportContainer

const TEXT_LAYER := 1 << 19

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _cameras: Array[Camera3D] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	_camera.cull_mask = TEXT_LAYER
	_camera.environment = Environment.new()
	_view.add_child(_camera)
	_camera.make_current()
	get_tree().node_added.connect(_take)
	for label in get_tree().root.find_children("*", "Label3D", true, false):
		_take(label)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_take)
	for label: Label3D in get_tree().root.find_children("*", "Label3D", true, false):
		label.layers = 1
	for camera in _cameras:
		if is_instance_valid(camera):
			camera.cull_mask |= TEXT_LAYER


# Follows whichever camera the game is looking through.
func _process(_delta: float) -> void:
	var seen := get_viewport().get_camera_3d()
	if seen == null:
		return
	if not _cameras.has(seen):
		_cameras.append(seen)
	seen.cull_mask &= ~TEXT_LAYER
	_camera.global_transform = seen.global_transform
	for property: StringName in [&"projection", &"fov", &"size", &"near", &"far",
			&"keep_aspect", &"h_offset", &"v_offset"]:
		_camera.set(property, seen.get(property))


func _take(node: Node) -> void:
	if node is Label3D:
		(node as Label3D).layers = TEXT_LAYER
