# The map in the top left while you are out: the town from above, north up, with you in the middle.
# Jobs and home are marked; what is further off sits on the edge, towards it.
class_name Minimap
extends CanvasLayer

const SIDE := 240
const MARGIN := 16.0
## Meters of town from one side of the map to the other.
const SPAN := 130.0
const HOME := Color(0.3, 0.75, 1.0)
const JOB := Color(1.0, 0.72, 0.2)
const WAYPOINT := Color(0.95, 0.3, 0.7)

## [x and z in the world, colour] for each thing to mark.
var marks: Array = []
## Where the phone sent you, or INF. A line runs towards it.
var waypoint := Vector2.INF

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _dots := Control.new()
var _at := Vector2.ZERO
var _wait := 0.0


func _ready() -> void:
	_view.size = Vector2i(SIDE, SIDE)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = SPAN
	_camera.rotation.x = -PI / 2.0
	_camera.far = 300.0
	_view.add_child(_camera)
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	picture.position = Vector2.ONE * MARGIN
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	_dots.position = picture.position
	_dots.size = Vector2.ONE * SIDE
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_marks)
	add_child(_dots)


## Call each frame while the map shows. spot is the walker on the ground plan.
func follow(spot: Vector2, delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		# The town barely changes, so a few pictures a second are plenty.
		_wait = 0.2
		_at = spot
		_camera.position = Vector3(spot.x, 150.0, spot.y)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_dots.queue_redraw()


func _draw_marks() -> void:
	var middle := Vector2.ONE * SIDE / 2.0
	var scale_up := SIDE / SPAN
	_dots.draw_rect(Rect2(Vector2.ZERO, _dots.size), Color(1, 1, 1, 0.8), false, 2.0)
	for mark: Array in marks:
		var spot: Vector2 = middle + (mark[0] - _at) * scale_up
		spot = spot.clamp(Vector2.ONE * 9.0, _dots.size - Vector2.ONE * 9.0)
		_dots.draw_circle(spot, 8.0, Color(0, 0, 0, 0.6))
		_dots.draw_circle(spot, 6.0, mark[1])
	if waypoint != Vector2.INF:
		var there: Vector2 = middle + (waypoint - _at) * scale_up
		var edge := there.clamp(Vector2.ONE * 9.0, _dots.size - Vector2.ONE * 9.0)
		_dots.draw_dashed_line(middle, edge, Color(WAYPOINT, 0.9), 2.0, 6.0)
		var d := 7.0
		_dots.draw_colored_polygon(PackedVector2Array([edge + Vector2(0, -d), edge + Vector2(d, 0),
				edge + Vector2(0, d), edge + Vector2(-d, 0)]), WAYPOINT)
		_dots.draw_string(ThemeDB.fallback_font, Vector2(8.0, _dots.size.y - 8.0),
				"%d m" % roundi(_at.distance_to(waypoint)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				Color.WHITE)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var ahead := -camera.global_basis.z
		var way := Vector2(ahead.x, ahead.z).normalized()
		var side := way.orthogonal()
		_dots.draw_colored_polygon(PackedVector2Array([middle + way * 10.0,
				middle - way * 6.0 + side * 6.0, middle - way * 6.0 - side * 6.0]), Color.WHITE)
