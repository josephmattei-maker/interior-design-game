# Build timelapse: after a client job is handed in, replays every edit that built the house as
# a sped-up film. The slider is a scrubber, so you can drag back and forth through the build.
# Space plays or pauses, Esc goes back to the editor.
class_name Timelapse
extends Node3D

signal active_changed(on: bool)
## Keys that keep working here: photo, time of day and sound.
const PASS_THROUGH: Array[StringName] = [&"take_photo", &"time_of_day", &"toggle_sound"]

@export var client: ClientMode
@export var lot: LotSettings
@export var look: HouseLook
@export var rig: CameraRig
@export var rig_camera: Camera3D
@export var controller: BuildController
@export var interface: CanvasLayer
@export var sun: DirectionalLight3D
@export_group("Film")
## The whole film lasts this long at normal speed, however many edits there are.
@export var min_seconds: float = 8.0
@export var max_seconds: float = 40.0
@export var seconds_per_edit: float = 0.2
## Speeds the button cycles through.
@export var speeds: PackedFloat32Array = [1.0, 2.0, 4.0]
@export_group("View")
@export var place := Vector3(0.0, 0.0, -700.0)
@export var fov_degrees: float = 38.0
@export var pitch_degrees: float = 42.0
@export var turn_degrees_per_second: float = 7.0
@export var zoom_step: float = 1.12
@export var fade_seconds: float = 0.3

var _active := false
var _busy := false
var _playing := false
var _speed_index := 0
var _data: HouseData
var _house: HouseView
var _things: ObjectView
var _world := Node3D.new()
var _camera := Camera3D.new()
var _edits: Array[HouseEdit] = []
var _base := ""
# How many edits are applied right now, and the same as a fraction that grows while playing.
var _done := 0
var _clock := 0.0
var _seconds := 10.0
var _centre := Vector3.ZERO
var _distance := 20.0
var _yaw := 45.0
var _shown_yaw := -1000.0
var _was_interface := true
var _was_shadow := 0.0
var _overlay := CanvasLayer.new()
var _title := Label.new()
var _play := Button.new()
var _speed := Button.new()
var _slider := HSlider.new()
var _count := Label.new()
var _fade := ColorRect.new()
var _dragging := false


func _ready() -> void:
	position = place
	add_child(_world)
	_camera.fov = fov_degrees
	_camera.near = 0.3
	_camera.far = 1500.0
	add_child(_camera)
	_build_overlay()
	client.timelapse_requested.connect(start)


## Opens the film of a job: the house it began as, and the edits that were made to it.
func start(title: String, base: String, edits: Array[HouseEdit]) -> void:
	if _active or _busy or edits.is_empty():
		return
	_busy = true
	await _fade_to(1.0)
	_enter(title, base, edits)
	await _fade_to(0.0)
	_busy = false


## Goes back to the editor.
func stop() -> void:
	if not _active or _busy:
		return
	_busy = true
	await _fade_to(1.0)
	_leave()
	await _fade_to(0.0)
	_busy = false


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		for action in PASS_THROUGH:
			if event.is_action(action):
				return
		get_viewport().set_input_as_handled()
		if _busy or not event.is_pressed() or event.is_echo():
			return
		if event.is_action(&"cancel"):
			stop()
		elif event.keycode == KEY_SPACE:
			_toggle_play()
		elif event.keycode == KEY_LEFT:
			_scrub_to(_done - 1)
		elif event.keycode == KEY_RIGHT:
			_scrub_to(_done + 1)


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _busy:
		return
	if event.is_action_pressed(&"zoom_in", false, true):
		_distance = maxf(_distance / zoom_step, 4.0)
	elif event.is_action_pressed(&"zoom_out", false, true):
		_distance *= zoom_step
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_yaw -= (event as InputEventMouseMotion).relative.x * 0.3


func _process(delta: float) -> void:
	if not _active:
		return
	if _playing and not _dragging:
		_clock += delta * speeds[_speed_index]
		var target := mini(int(_clock / _seconds * _edits.size()), _edits.size())
		_move_to(target)
		if _done >= _edits.size():
			_playing = false
			_refresh()
	_yaw += turn_degrees_per_second * delta
	_place_camera()


func _enter(title: String, base: String, edits: Array[HouseEdit]) -> void:
	_edits = edits
	_base = base
	_was_shadow = sun.directional_shadow_max_distance
	controller.put_tools_away()
	controller.process_mode = Node.PROCESS_MODE_DISABLED
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	_was_interface = interface.visible
	interface.visible = false
	_build_world()
	_title.text = "%s  ·  the build, start to finish" % title
	_seconds = clampf(edits.size() * seconds_per_edit, min_seconds, max_seconds)
	_slider.max_value = edits.size()
	_slider.value = 0
	_speed_index = 0
	_clock = 0.0
	_done = 0
	_playing = true
	_shown_yaw = -1000.0
	_place_camera()
	_camera.make_current()
	_overlay.visible = true
	_active = true
	_refresh()
	active_changed.emit(true)


func _leave() -> void:
	_active = false
	_playing = false
	_overlay.visible = false
	for child in _world.get_children():
		child.queue_free()
	_data = null
	interface.visible = _was_interface
	sun.directional_shadow_max_distance = _was_shadow
	controller.process_mode = Node.PROCESS_MODE_INHERIT
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig_camera.make_current()
	active_changed.emit(false)


# A scratch house with its own views, so the player's lot is not touched.
func _build_world() -> void:
	for child in _world.get_children():
		child.queue_free()
	_data = HouseData.new()
	var start_edit := HouseFile.to_edit(_data, _base if not _base.is_empty() else HouseFile.EMPTY)
	if start_edit != null:
		start_edit.apply(_data)
	_find_frame()
	_house = HouseView.new()
	_house.data = _data
	_house.lot = lot
	_house.look = look
	_world.add_child(_house)
	_house.set_exterior(false)
	_house.show_floor(HouseData.MAX_FLOORS - 1)
	_things = ObjectView.new()
	_things.data = _data
	_things.house = _house
	_things.light_limit = 6
	_things.shadow_limit = 0
	_world.add_child(_things)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600.0, 600.0)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.30, 0.45, 0.22)
	grass.roughness = 1.0
	ground.material_override = grass
	ground.position.y = -0.02
	_world.add_child(ground)


# Works out where the finished house stands, so the camera can circle it.
func _find_frame() -> void:
	var done := HouseData.new()
	var first := HouseFile.to_edit(done, _base if not _base.is_empty() else HouseFile.EMPTY)
	if first != null:
		first.apply(done)
	for edit in _edits:
		edit.apply(done)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for floor_index in HouseData.MAX_FLOORS:
		for cell: Vector2i in done.get_floor(floor_index).tiles:
			var a := HouseSpace.corner(cell)
			var b := HouseSpace.corner(cell + Vector2i.ONE)
			low = low.min(a).min(b)
			high = high.max(a).max(b)
	if low.x == INF:
		low = Vector2(-4.0, -4.0)
		high = Vector2(4.0, 4.0)
	var middle := (low + high) / 2.0
	_centre = Vector3(middle.x, 1.2, middle.y)
	var big := maxf(high.x - low.x, high.y - low.y)
	_distance = big * 1.4 + 6.0


# Moves the film to this many edits, applying or reverting as needed.
func _move_to(target: int) -> void:
	target = clampi(target, 0, _edits.size())
	while _done < target:
		_edits[_done].apply(_data)
		_done += 1
	while _done > target:
		_done -= 1
		_edits[_done].revert(_data)
	_refresh()


func _scrub_to(target: int) -> void:
	_move_to(target)
	_clock = float(_done) / maxf(_edits.size(), 1) * _seconds


func _toggle_play() -> void:
	if _done >= _edits.size():
		_scrub_to(0)
	_playing = not _playing
	_refresh()


func _refresh() -> void:
	if _slider == null:
		return
	_slider.set_value_no_signal(_done)
	_count.text = "%d / %d" % [_done, _edits.size()]
	_play.text = "Pause" if _playing else ("Replay" if _done >= _edits.size() else "Play")
	_speed.text = "%d×" % int(speeds[_speed_index])


func _place_camera() -> void:
	var pitch := deg_to_rad(pitch_degrees)
	var yaw := deg_to_rad(_yaw)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * _distance
	_camera.global_position = global_position + _centre + offset
	_camera.look_at(global_position + _centre, Vector3.UP)
	sun.directional_shadow_max_distance = clampf(_distance * 3.0, 80.0, 300.0)
	# Walls that block the view are cut low, so the house follows the camera round in steps.
	var step := snappedf(_yaw, 15.0)
	if _house != null and absf(step - _shown_yaw) > 0.5:
		_shown_yaw = step
		_house.set_camera_yaw(fposmod(step, 360.0))


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, ^"color:a", alpha, fade_seconds)
	await tween.finished


func _build_overlay() -> void:
	_overlay.layer = 5
	_overlay.visible = false
	add_child(_overlay)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.offset_top = 18.0
	_title.add_theme_font_size_override(&"font_size", 24)
	_title.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_title.add_theme_constant_override(&"outline_size", 8)
	_overlay.add_child(_title)
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 80.0
	bar.offset_right = -80.0
	bar.offset_top = -86.0
	bar.offset_bottom = -22.0
	_overlay.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	bar.add_child(row)
	_play.custom_minimum_size.x = 90.0
	_play.pressed.connect(_toggle_play)
	row.add_child(_play)
	_speed.custom_minimum_size.x = 56.0
	_speed.pressed.connect(func() -> void:
			_speed_index = (_speed_index + 1) % speeds.size()
			_refresh())
	row.add_child(_speed)
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.step = 1.0
	_slider.value_changed.connect(func(value: float) -> void: _scrub_to(int(value)))
	_slider.drag_started.connect(func() -> void: _dragging = true)
	_slider.drag_ended.connect(func(_changed: bool) -> void: _dragging = false)
	row.add_child(_slider)
	_count.custom_minimum_size.x = 80.0
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_count)
	var close := Button.new()
	close.text = "Back"
	close.pressed.connect(stop)
	row.add_child(close)
	var help := Label.new()
	help.text = "Space: play or pause   ·   Drag the slider or ← →: go back and forth   ·   Drag or scroll: turn and zoom   ·   Esc: back to building"
	help.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.offset_bottom = -2.0
	help.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	help.add_theme_constant_override(&"outline_size", 6)
	_overlay.add_child(help)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 50
	add_child(fade_layer)
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)
