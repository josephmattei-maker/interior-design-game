# Neighborhood mode: zoom out from the lot to a street. Your own home stands first, and every
# client house you finished stands beside it, so the street grows as you work. Fly over it with
# WASD, drag and scroll; Esc or F3 goes back to the editor.
class_name Neighborhood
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
## The walker, which also walks the street.
@export var walker_path: NodePath = ^"../Walkthrough"
## The room names over the house in the editor, which have no place on the street.
@export var room_labels_path: NodePath = ^"../RoomLabels"
@export var layout := StreetLayout.new()
@export_group("Place")
## The street is built this far from the lot, so the two never overlap.
@export var street_origin := Vector3(0.0, 0.0, 700.0)
@export_group("View")
@export var fov_degrees: float = 36.0
@export var pitch_degrees: float = 40.0
@export var min_distance: float = 25.0
@export var max_distance: float = 420.0
@export var start_distance: float = 110.0
@export var zoom_step: float = 1.15
@export var zoom_smoothing: float = 10.0
@export var pan_smoothing: float = 10.0
## Pan speed in screen heights per second.
@export var key_pan_speed: float = 0.8
## Past this far out the names are hidden.
@export var label_distance: float = 175.0
@export var fade_seconds: float = 0.3

var _active := false
var _busy := false
# True while on foot; the overview keys and camera rest.
var _walking := false
var _street := Street.new()
var _houses := Node3D.new()
var _camera := Camera3D.new()
var _focus := Vector3.ZERO
# Where the view is gliding to.
var _target_focus := Vector3.ZERO
var _distance := 80.0
var _target_distance := 80.0
# How far the view may drift: x along the street, y across it.
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _was_interface := true
# How many plots have a house (or an unbuilt home) on them, to open the view over them.
var _occupied := 1
var _was_shadow := 0.0
var _overlay := CanvasLayer.new()
var _help := Label.new()
var _bar := HBoxContainer.new()
var _fade := ColorRect.new()


func _ready() -> void:
	position = street_origin
	add_child(_street)
	add_child(_houses)
	_camera.fov = fov_degrees
	_camera.near = 0.5
	_camera.far = 3000.0
	add_child(_camera)
	_build_overlay()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_neighborhood", false, true):
		start()


## Opens the street.
func start() -> void:
	if _active or _busy:
		return
	_busy = true
	await _fade_to(1.0)
	_enter()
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


## Steps down onto the street, on the pavement beside whatever the view is over.
func walk() -> void:
	if not _active or _busy or _walking:
		return
	var walker := get_node(walker_path) as Walkthrough
	if not walker.street_left.is_connected(_on_walk_left):
		walker.street_left.connect(_on_walk_left)
	# On the pavement across the road from the row being looked at, facing it.
	var near_row := _focus.z > 1.0
	var pavement := layout.road_width / 2.0 + layout.verge_width + layout.pavement_width / 2.0
	var spot := Vector2(_focus.x, -pavement if near_row else pavement)
	if walker.start_street(_street_world(), spot, PI if near_row else 0.0, global_position):
		_walking = true
		_overlay.visible = false
		_show_names_on_foot(true)


# Back in the air, over the spot the walk ended.
func _on_walk_left(spot: Vector2) -> void:
	_walking = false
	_target_focus = Vector3.ZERO
	_move_focus(Vector3(spot.x, 0.0, spot.y))
	_focus = _target_focus
	_overlay.visible = true
	_show_names_on_foot(false)
	_place_camera()
	_camera.make_current()


# On foot, names hide behind walls and trees like anything else.
func _show_names_on_foot(on: bool) -> void:
	for child in _houses.get_children():
		if child is Label3D:
			child.no_depth_test = not on
			child.visible = true


# Everything on the street that is in the way of someone walking it.
func _street_world() -> StreetWorld:
	var world := StreetWorld.new()
	var depth := layout.road_width / 2.0 + layout.verge_width + layout.pavement_width \
			+ layout.plot_depth
	world.area = Rect2(_from.x, -depth, _to.x - _from.x, depth * 2.0)
	world.add_tree(_street, global_position)
	world.add_tree(_houses, global_position)
	for post in _street.posts:
		world.add_post(post, 0.12)
	for child in _houses.get_children():
		if child is NeighborHouse and not child.is_queued_for_deletion():
			child.add_solids(world)
	return world


func _input(event: InputEvent) -> void:
	if not _active or _walking:
		return
	for action in PASS_THROUGH:
		if event.is_action(action):
			return
	# The buttons at the bottom take their own clicks.
	if event is InputEventMouseButton and _bar.get_global_rect().has_point(event.position):
		return
	get_viewport().set_input_as_handled()
	if _busy:
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event.is_action(&"cancel") or event.is_action(&"toggle_neighborhood")):
		stop()
	elif event.is_action_pressed(&"toggle_walkthrough", false, true):
		walk()
	elif event.is_action_pressed(&"zoom_in", false, true):
		_target_distance = clampf(_target_distance / zoom_step, min_distance, max_distance)
	elif event.is_action_pressed(&"zoom_out", false, true):
		_target_distance = clampf(_target_distance * zoom_step, min_distance, max_distance)
	elif event is InputEventMouseMotion and (Input.is_action_pressed(&"camera_pan_drag") \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_pan_by_mouse((event as InputEventMouseMotion).relative)


func _process(delta: float) -> void:
	if not _active or _walking:
		return
	var keys := Input.get_vector(&"pan_left", &"pan_right", &"pan_up", &"pan_down")
	_move_focus(Vector3(keys.x, 0.0, keys.y) * _distance * key_pan_speed * delta)
	_distance = lerpf(_distance, _target_distance,
			1.0 - exp(-zoom_smoothing * rig.stiffness * delta))
	_focus = _focus.lerp(_target_focus, 1.0 - exp(-pan_smoothing * rig.stiffness * delta))
	_place_camera()
	# Names would pile on top of each other from far away.
	for child in _houses.get_children():
		if child is Label3D:
			child.visible = _distance < label_distance


func _pan_by_mouse(relative: Vector2) -> void:
	# One screen height is about this many meters on the ground.
	var per_pixel := 2.0 * _distance * tan(deg_to_rad(fov_degrees) / 2.0) \
			/ get_viewport().get_visible_rect().size.y
	_move_focus(Vector3(-relative.x, 0.0, -relative.y / sin(deg_to_rad(pitch_degrees))) * per_pixel)


func _move_focus(step: Vector3) -> void:
	_target_focus += step
	_target_focus.x = clampf(_target_focus.x, _from.x, _to.x)
	_target_focus.z = clampf(_target_focus.z, _from.y, _to.y)


func _place_camera() -> void:
	var pitch := deg_to_rad(pitch_degrees)
	var from := _focus + Vector3(0.0, sin(pitch), cos(pitch)) * _distance
	_camera.global_position = global_position + from
	_camera.look_at(global_position + _focus, Vector3.UP)
	sun.directional_shadow_max_distance = clampf(_distance * 2.5, 120.0, 900.0)


func _enter() -> void:
	_was_shadow = sun.directional_shadow_max_distance
	controller.put_tools_away()
	controller.process_mode = Node.PROCESS_MODE_DISABLED
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	_was_interface = interface.visible
	interface.visible = false
	(get_node(room_labels_path) as Node3D).visible = false
	_build_street()
	_distance = start_distance
	_target_distance = start_distance
	_focus = Vector3(clampf(layout.plot_centre(_occupied - 1).x / 2.0, _from.x, _to.x), 0.0, 0.0)
	_target_focus = _focus
	_place_camera()
	_camera.make_current()
	_overlay.visible = true
	_active = true
	active_changed.emit(true)


func _leave() -> void:
	_active = false
	_overlay.visible = false
	for child in _houses.get_children():
		child.queue_free()
	interface.visible = _was_interface
	(get_node(room_labels_path) as Node3D).visible = true
	sun.directional_shadow_max_distance = _was_shadow
	controller.process_mode = Node.PROCESS_MODE_INHERIT
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig_camera.make_current()
	active_changed.emit(false)


# Your home first, then every finished client house, each on its own plot.
func _build_street() -> void:
	for child in _houses.get_children():
		child.queue_free()
	var entries: Array[Dictionary] = [{"title": "Your home", "text": client.home_text()}]
	entries.append_array(client.finished_houses())
	_occupied = entries.size()
	for slot in entries.size():
		_add_house(slot, entries[slot])
	var plots := layout.plots_for(entries.size())
	_street.build(layout, layout.street_length(plots))
	_from = Vector2(-layout.plot_width / 2.0 - _street.park_length, -layout.plot_depth)
	_to = Vector2(layout.street_length(plots) - layout.plot_width / 2.0, layout.plot_depth)
	for slot in range(entries.size(), plots):
		_add_yard(slot, null)
		_add_label(layout.plot_centre(slot) + Vector3(0.0, 1.0, 0.0),
				"Empty plot" if slot == entries.size() else "")


func _add_house(slot: int, entry: Dictionary) -> void:
	var house := NeighborHouse.new()
	_houses.add_child(house)
	var title: String = entry.title
	if house.build(entry.text, lot, look):
		house.place(layout.plot_centre(slot), layout.facing(slot), layout.largest_house)
		_add_label(house.position + Vector3(0.0, house.top(), 0.0), title)
		_add_yard(slot, house)
	else:
		house.queue_free()
		_add_yard(slot, null)
		_add_label(layout.plot_centre(slot) + Vector3(0.0, 3.0, 0.0), title)


func _add_yard(slot: int, house: NeighborHouse) -> void:
	var yard := Yard.new()
	_houses.add_child(yard)
	yard.build(layout, slot, house)


func _add_label(at: Vector3, text: String) -> void:
	if text.is_empty():
		return
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.no_depth_test = true
	label.pixel_size = 0.00038
	label.font_size = 48
	label.outline_size = 10
	label.position = at
	_houses.add_child(label)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, ^"color:a", alpha, fade_seconds)
	await tween.finished


func _build_overlay() -> void:
	_overlay.layer = 5
	_overlay.visible = false
	add_child(_overlay)
	var panel := PanelContainer.new()
	panel.theme = Walkthrough.THEME
	panel.theme_type_variation = &"Bar"
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -18.0
	_overlay.add_child(panel)
	_bar.add_theme_constant_override(&"separation", 16)
	panel.add_child(_bar)
	_help.text = "Drag or W A S D: fly   ·   Scroll: zoom"
	_bar.add_child(_help)
	for entry: Array in [["Walk here (F2)", walk], ["Back to building (Esc)", stop]]:
		var button := Button.new()
		button.text = entry[0]
		button.theme_type_variation = &"Chip"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(entry[1])
		_bar.add_child(button)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 50
	add_child(fade_layer)
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)
