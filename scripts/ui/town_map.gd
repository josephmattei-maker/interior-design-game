# The map app: the whole town from above with everything marked. A click sets a waypoint, a right
# click takes it away. It covers the screen and Escape goes back to the phone.
class_name TownMap
extends Control

signal closed

const PIXELS_PER_METER := 2.4
const KINDS: Dictionary[StringName, Color] = {
	&"home": Color(0.3, 0.75, 1.0), &"client": Color(1.0, 0.72, 0.2), &"shop": Color(0.3, 0.85, 0.6),
	&"garage": Color(0.75, 0.75, 0.82), &"vehicle": Color(1.0, 0.92, 0.35), &"you": Color.WHITE,
}

var walk: Walkthrough
var visits: Visits

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _picture := TextureRect.new()
var _marks := Control.new()
var _scale := 1.0
var _waited := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color(0.03, 0.05, 0.09, 0.97)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var bounds := TownPlan.BOUNDS
	_view.size = Vector2i(bounds.size * PIXELS_PER_METER)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = bounds.size.y
	_camera.rotation.x = -PI / 2.0
	_camera.far = 400.0
	# Seen clear, without the haze that hangs over the street.
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.05, 0.08, 0.12)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.78, 0.8, 0.85)
	air.ambient_light_energy = 0.7
	_camera.environment = air
	var middle := bounds.get_center()
	_camera.position = Vector3(middle.x, 200.0, middle.y)
	_view.add_child(_camera)
	_picture.texture = _view.get_texture()
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_marks.mouse_filter = Control.MOUSE_FILTER_STOP
	_marks.draw.connect(_draw_marks)
	_marks.gui_input.connect(_on_click)
	add_child(_marks)
	var title := Label.new()
	title.theme_type_variation = &"Title"
	title.text = "Map"
	title.add_theme_color_override(&"font_color", Color.WHITE)
	title.position = Vector2(28.0, 18.0)
	add_child(title)
	var hint := Label.new()
	hint.theme_type_variation = &"Caption"
	hint.text = "Click to set a waypoint. Right click takes it away. Esc goes back."
	hint.add_theme_color_override(&"font_color", Color(0.8, 0.84, 0.9))
	hint.position = Vector2(28.0, 62.0)
	add_child(hint)
	var back_button := Button.new()
	back_button.text = "‹ Phone"
	back_button.theme_type_variation = &"Chip"
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.position = Vector2(28.0, 96.0)
	back_button.pressed.connect(closed.emit)
	add_child(back_button)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	var bounds := TownPlan.BOUNDS
	var room := Vector2(size.x - 56.0, size.y - 190.0)
	_scale = minf(room.x / bounds.size.x, room.y / bounds.size.y)
	var shown := bounds.size * _scale
	_picture.size = shown
	_picture.position = Vector2((size.x - shown.x) / 2.0, 150.0 + (room.y - shown.y) / 2.0)
	_marks.size = shown
	_marks.position = _picture.position


func _process(_delta: float) -> void:
	# The picture is taken once, and the marks follow the walker and the vehicles.
	_waited += 1
	_marks.queue_redraw()


func _to_map(spot: Vector2) -> Vector2:
	return (spot - TownPlan.BOUNDS.position) * _scale


func _to_world(point: Vector2) -> Vector2:
	return point / _scale + TownPlan.BOUNDS.position


func _draw_marks() -> void:
	_marks.draw_rect(Rect2(Vector2.ZERO, _marks.size), Color(1, 1, 1, 0.7), false, 2.0)
	var font := ThemeDB.fallback_font
	var you := Vector2.INF
	for mark: Dictionary in walk.town_marks():
		var kind: StringName = mark.kind
		var spot := _to_map(mark.at)
		if kind == &"you":
			you = spot
			continue
		var colour: Color = KINDS[kind]
		_marks.draw_circle(spot, 8.0, Color(0, 0, 0, 0.7))
		_marks.draw_circle(spot, 5.5, colour)
		# Places in the crowd by the shops are named when the pointer is near.
		var always := kind == &"home" or kind == &"client"
		if always or spot.distance_to(_marks.get_local_mouse_position()) < 22.0:
			_marks.draw_string_outline(font, spot + Vector2(9.0, 4.0), mark.label,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.85))
			_marks.draw_string(font, spot + Vector2(9.0, 4.0), mark.label, HORIZONTAL_ALIGNMENT_LEFT,
					-1, 14, colour)
	var waypoint := visits.waypoint if visits != null else Vector2.INF
	if waypoint != Vector2.INF:
		var there := _to_map(waypoint)
		if you != Vector2.INF:
			_marks.draw_dashed_line(you, there, Minimap.WAYPOINT, 2.0, 7.0)
		_marks.draw_colored_polygon(PackedVector2Array([there + Vector2(0, -10), there + Vector2(10, 0),
				there + Vector2(0, 10), there + Vector2(-10, 0)]), Minimap.WAYPOINT)
		var away := walk.player_spot().distance_to(waypoint)
		_marks.draw_string_outline(font, there + Vector2(12.0, 5.0), "%d m" % roundi(away),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.85))
		_marks.draw_string(font, there + Vector2(12.0, 5.0), "%d m" % roundi(away),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if you != Vector2.INF:
		var camera := get_viewport().get_camera_3d()
		var way := Vector2(0.0, -1.0)
		if camera != null:
			var ahead := -camera.global_basis.z
			way = Vector2(ahead.x, ahead.z).normalized()
		var side := way.orthogonal()
		_marks.draw_colored_polygon(PackedVector2Array([you + way * 13.0, you - way * 8.0 + side * 8.0,
				you - way * 8.0 - side * 8.0]), Color(0, 0, 0, 0.8))
		_marks.draw_colored_polygon(PackedVector2Array([you + way * 10.0, you - way * 6.0 + side * 6.0,
				you - way * 6.0 - side * 6.0]), Color.WHITE)


func _on_click(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or visits == null:
		return
	var press := event as InputEventMouseButton
	if press.button_index == MOUSE_BUTTON_LEFT:
		visits.set_waypoint(_to_world(press.position))
	elif press.button_index == MOUSE_BUTTON_RIGHT:
		visits.set_waypoint(Vector2.INF)
