# Draws a HouseData in 3D, rebuilding only the pieces the data says have changed.
# Walls stop short of grid corners, and a square post fills each corner a wall touches.
class_name HouseView
extends Node3D

@export var data: HouseData
@export var lot: LotSettings
@export var look: HouseLook

# Tiles and posts are keyed by (x, y, floor), walls by (x, y, axis, floor).
var _tiles: Dictionary[Vector3i, MeshInstance3D] = {}
var _walls: Dictionary[Vector4i, MeshInstance3D] = {}
var _posts: Dictionary[Vector3i, MeshInstance3D] = {}

var _tile_mesh: BoxMesh
var _wall_x_mesh: BoxMesh
var _wall_z_mesh: BoxMesh
var _post_mesh: BoxMesh


func _ready() -> void:
	_make_meshes()
	data.room_added.connect(_on_room_added)
	data.room_removed.connect(_on_room_removed)
	data.walls_changed.connect(_on_walls_changed)
	# Shows whatever was already in the data.
	for floor_index in HouseData.MAX_FLOORS:
		var floor_data := data.get_floor(floor_index)
		_on_room_added(floor_index, HouseData.NO_ROOM, floor_data.tiles.keys() as Array[Vector2i])
		_on_walls_changed(floor_index, floor_data.walls.keys() as Array[Vector3i])


func _on_room_added(floor_index: int, _room_id: int, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		var center := _corner_position(tile, floor_index) + Vector3(lot.tile_size, 0.0, lot.tile_size) / 2.0
		center.y += look.floor_thickness / 2.0
		_tiles[Vector3i(tile.x, tile.y, floor_index)] = _add_piece(_tile_mesh, center)


func _on_room_removed(floor_index: int, _room_id: int, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		_remove_piece(_tiles, Vector3i(tile.x, tile.y, floor_index))


func _on_walls_changed(floor_index: int, edges: Array[Vector3i]) -> void:
	for edge in edges:
		var key := Vector4i(edge.x, edge.y, edge.z, floor_index)
		_remove_piece(_walls, key)
		if data.get_floor(floor_index).walls.has(edge):
			_walls[key] = _add_wall(floor_index, edge)
		for corner in WallEdge.corners(edge):
			_refresh_post(floor_index, corner)


func _add_wall(floor_index: int, edge: Vector3i) -> MeshInstance3D:
	var along_x := edge.z == WallEdge.Axis.X
	var half := Vector3(lot.tile_size / 2.0, look.wall_height / 2.0, 0.0) if along_x \
			else Vector3(0.0, look.wall_height / 2.0, lot.tile_size / 2.0)
	var center := _corner_position(Vector2i(edge.x, edge.y), floor_index) + half
	return _add_piece(_wall_x_mesh if along_x else _wall_z_mesh, center)


## A corner has a post exactly while at least one wall ends there.
func _refresh_post(floor_index: int, corner: Vector2i) -> void:
	var walls := data.get_floor(floor_index).walls
	var needed := walls.has(Vector3i(corner.x, corner.y, WallEdge.Axis.X)) \
			or walls.has(Vector3i(corner.x - 1, corner.y, WallEdge.Axis.X)) \
			or walls.has(Vector3i(corner.x, corner.y, WallEdge.Axis.Z)) \
			or walls.has(Vector3i(corner.x, corner.y - 1, WallEdge.Axis.Z))
	var key := Vector3i(corner.x, corner.y, floor_index)
	if needed and not _posts.has(key):
		var center := _corner_position(corner, floor_index) + Vector3(0.0, look.wall_height / 2.0, 0.0)
		_posts[key] = _add_piece(_post_mesh, center)
	elif not needed:
		_remove_piece(_posts, key)


## The world position of a grid corner, at the bottom of a story.
func _corner_position(corner: Vector2i, floor_index: int) -> Vector3:
	var point := Vector2(corner) * lot.tile_size - lot.size_m() / 2.0
	var height := floor_index * (look.wall_height + look.floor_thickness)
	return Vector3(point.x, height, point.y)


func _add_piece(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	add_child(piece)
	return piece


func _remove_piece(pieces: Dictionary, key: Variant) -> void:
	var piece: MeshInstance3D = pieces.get(key)
	if piece != null:
		piece.queue_free()
		pieces.erase(key)


## One shared mesh per piece shape keeps the draw cost low.
func _make_meshes() -> void:
	var wall_material := _material(look.wall_color)
	var span := lot.tile_size - look.wall_thickness
	_tile_mesh = _box(Vector3(lot.tile_size, look.floor_thickness, lot.tile_size), _material(look.floor_color))
	_wall_x_mesh = _box(Vector3(span, look.wall_height, look.wall_thickness), wall_material)
	_wall_z_mesh = _box(Vector3(look.wall_thickness, look.wall_height, span), wall_material)
	_post_mesh = _box(Vector3(look.wall_thickness, look.wall_height, look.wall_thickness), wall_material)


func _box(size: Vector3, material: Material) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return mesh


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
