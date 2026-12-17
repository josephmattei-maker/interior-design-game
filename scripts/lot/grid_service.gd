# Converts between screen, world, tile and sub-cell positions, and tracks the tile under the mouse.
# Tile (0, 0) and cell (0, 0) are at the lot corner with the lowest x and z.
class_name GridService
extends Node

## Sent when the mouse moves to another tile. NO_TILE means it is not over the lot.
signal hovered_tile_changed(tile: Vector2i)

const NO_TILE := Vector2i(-1, -1)

@export var lot: LotSettings

var hovered_tile := NO_TILE

var _mouse_in_window := true


func _process(_delta: float) -> void:
	# Checked every frame because the camera can move while the mouse stays still.
	var tile := NO_TILE
	var viewport := get_viewport()
	if _mouse_in_window and viewport.gui_get_hovered_control() == null:
		tile = screen_to_tile(viewport.get_camera_3d(), viewport.get_mouse_position())
	if tile != hovered_tile:
		hovered_tile = tile
		hovered_tile_changed.emit(tile)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_mouse_in_window = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_mouse_in_window = true


## Where the view ray through a screen point meets the ground, or null if it never does.
static func screen_to_ground(camera: Camera3D, screen_point: Vector2, height := 0.0) -> Variant:
	var origin := camera.project_ray_origin(screen_point)
	return Plane(Vector3.UP, height).intersects_ray(origin, camera.project_ray_normal(screen_point))


## The tile under a screen point, or NO_TILE outside the lot.
func screen_to_tile(camera: Camera3D, screen_point: Vector2) -> Vector2i:
	var point: Variant = screen_to_ground(camera, screen_point)
	if point == null:
		return NO_TILE
	var tile := world_to_tile(point)
	return tile if Rect2i(Vector2i.ZERO, lot.lot_tiles).has_point(tile) else NO_TILE


func world_to_tile(point: Vector3) -> Vector2i:
	return _world_to_square(point, lot.tile_size)


func world_to_cell(point: Vector3) -> Vector2i:
	return _world_to_square(point, lot.cell_size)


## The center of a tile, on the ground.
func tile_to_world(tile: Vector2i) -> Vector3:
	var center := (Vector2(tile) + Vector2(0.5, 0.5)) * lot.tile_size - lot.size_m() / 2.0
	return Vector3(center.x, 0.0, center.y)


func _world_to_square(point: Vector3, square_size: float) -> Vector2i:
	var from_corner := Vector2(point.x, point.z) + lot.size_m() / 2.0
	return Vector2i((from_corner / square_size).floor())
