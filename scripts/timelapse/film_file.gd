# Turns a build film (the starting house and every edit since) into plain data and back, so a
# finished job can be watched again after the game has closed.
class_name FilmFile
extends RefCounted


static func save(path: String, base: String, edits: Array[HouseEdit]) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_var({"base": base, "edits": edits.map(_pack)})


## {base, edits}, or empty if there is no film at the path.
static func load_film(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if file == null:
		return {}
	var saved: Variant = file.get_var()
	if not saved is Dictionary:
		return {}
	var edits: Array[HouseEdit] = []
	for entry: Dictionary in saved.get("edits", []):
		edits.append(_unpack(entry))
	return {"base": saved.get("base", ""), "edits": edits}


static func _pack(edit: HouseEdit) -> Dictionary:
	return {"floor": edit.floor_index,
			"tiles": [_each(edit._tiles_before, _tile), _each(edit._tiles_after, _tile)],
			"walls": [_each(edit._walls_before, _wall), _each(edit._walls_after, _wall)],
			"objects": [_each(edit._objects_before, _object), _each(edit._objects_after, _object)],
			"roof": [edit._roof_before, edit.roof],
			"heights": [edit._heights_before, edit.wall_heights],
			"upper": _pack(edit.upper) if edit.upper != null else {}}


static func _unpack(saved: Dictionary) -> HouseEdit:
	var edit := HouseEdit.new(saved.floor)
	for key: Vector2i in saved.tiles[0]:
		edit._tiles_before[key] = _to_tile(saved.tiles[0][key])
		edit._tiles_after[key] = _to_tile(saved.tiles[1][key])
	for key: Vector3i in saved.walls[0]:
		edit._walls_before[key] = _to_wall(saved.walls[0][key])
		edit._walls_after[key] = _to_wall(saved.walls[1][key])
	for key: int in saved.objects[0]:
		edit._objects_before[key] = _to_object(saved.objects[0][key])
		edit._objects_after[key] = _to_object(saved.objects[1][key])
	edit._roof_before = saved.roof[0]
	edit.roof = saved.roof[1]
	edit._heights_before = saved.heights[0]
	edit.wall_heights = saved.heights[1]
	if not saved.upper.is_empty():
		edit.upper = _unpack(saved.upper)
	return edit


# A missing value (nothing there) is kept as an empty list.
static func _each(values: Dictionary, pack: Callable) -> Dictionary:
	var packed := {}
	for key: Variant in values:
		packed[key] = [] if values[key] == null else pack.call(values[key])
	return packed


static func _tile(tile: HouseTile) -> Array:
	return [tile.room_id, tile.floor_style, tile.open]


static func _wall(wall: HouseWall) -> Array:
	return [wall.kind, wall.style_low, wall.style_high]


static func _object(object: PlacedObject) -> Array:
	return [object.id, object.item_id, object.position, object.rotation, object.height,
			object.edge, object.side, object.parent_id, object.tint,
			object.mirrored, object.on_roof]


static func _to_tile(saved: Array) -> HouseTile:
	return null if saved.is_empty() else HouseTile.new(saved[0], saved[1], saved[2])


static func _to_wall(saved: Array) -> HouseWall:
	return null if saved.is_empty() else HouseWall.new(saved[0], saved[1], saved[2])


# An item that has since left the game is left out of the film.
static func _to_object(saved: Array) -> PlacedObject:
	if saved.is_empty() or Catalog.get_item(saved[1]) == null:
		return null
	var object := PlacedObject.new()
	object.id = saved[0]
	object.item_id = saved[1]
	object.position = saved[2]
	object.rotation = saved[3]
	object.height = saved[4]
	object.edge = saved[5]
	object.side = saved[6]
	object.parent_id = saved[7]
	object.tint = saved[8]
	# Films saved before things could be mirrored are shorter.
	object.mirrored = saved.size() > 9 and saved[9]
	object.on_roof = saved.size() > 10 and saved[10]
	return object
