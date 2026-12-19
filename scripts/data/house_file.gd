# Turns a house into text for a save file, and back into an edit that puts it on the lot.
class_name HouseFile
extends RefCounted

const VERSION := 1
## A bare lot.
const EMPTY := '{"version":1,"tiles":[],"walls":[],"objects":[]}'


static func to_text(data: HouseData) -> String:
	var saved := _floor_to_dictionary(data, 0)
	saved.version = VERSION
	saved.upper = _floor_to_dictionary(data, 1)
	saved.roof = Array(data.roof)
	var painted := []
	for key: Vector3i in data.roof_paint:
		painted.append([key.x, key.y, key.z, data.roof_paint[key]])
	saved.roof_paint = painted
	saved.wall_heights = Array(data.wall_heights)
	return JSON.stringify(saved)


## One edit that swaps what is on the lot for the saved house, so it can be undone. Returns null
## if the text is not a house.
static func to_edit(data: HouseData, text: String) -> HouseEdit:
	var saved: Variant = JSON.parse_string(text)
	if not saved is Dictionary or saved.get("version") != VERSION:
		return null
	var edit := _floor_to_edit(data, 0, saved)
	var roof := PackedStringArray(saved.get("roof", ["hip", "terracotta", "brick"]))
	# Houses saved before roofs had a height are at normal height.
	if roof.size() < 4:
		roof.append("100")
	edit.set_roof(data, roof)
	var painted: Dictionary[Vector3i, String] = {}
	for entry: Array in saved.get("roof_paint", []):
		painted[Vector3i(int(entry[0]), int(entry[1]), int(entry[2]))] = entry[3]
	edit.set_roof_paint(data, painted)
	edit.set_wall_heights(data, PackedFloat32Array(saved.get("wall_heights", [0.0, 0.0])))
	# Houses saved before there were stairs have no upper story.
	edit.upper = _floor_to_edit(data, 1, saved.get("upper", {}))
	return edit


static func _floor_to_dictionary(data: HouseData, floor_index: int) -> Dictionary:
	var floor_data := data.get_floor(floor_index)
	var tiles := []
	for tile: Vector2i in floor_data.tiles:
		var value := floor_data.tiles[tile]
		tiles.append([tile.x, tile.y, value.room_id, value.floor_style, value.open])
	var walls := []
	for edge: Vector3i in floor_data.walls:
		var value := floor_data.walls[edge]
		walls.append([edge.x, edge.y, edge.z, value.kind, value.style_low, value.style_high])
	var objects := []
	for object: PlacedObject in floor_data.objects.values():
		objects.append([object.id, object.item_id, object.position.x, object.position.y,
				object.rotation, object.height, object.edge.x, object.edge.y, object.edge.z,
				object.side, object.parent_id,
				object.tint.to_html() if object.tint.a > 0.0 else "", int(object.mirrored),
				int(object.on_roof)])
	return {"tiles": tiles, "walls": walls, "objects": objects}


static func _floor_to_edit(data: HouseData, floor_index: int, saved: Dictionary) -> HouseEdit:
	var edit := HouseEdit.new(floor_index)
	var floor_data := data.get_floor(floor_index)
	for tile: Vector2i in floor_data.tiles:
		edit.set_tile(data, tile, null)
	for wall: Vector3i in floor_data.walls:
		edit.set_wall(data, wall, null)
	for id: int in floor_data.objects:
		edit.set_object(data, id, null)
	var rooms: Dictionary[int, int] = {}
	for entry: Array in saved.get("tiles", []):
		var room := int(entry[2])
		if not rooms.has(room):
			rooms[room] = data.new_room_id()
		edit.set_tile(data, Vector2i(int(entry[0]), int(entry[1])),
				HouseTile.new(rooms[room], StringName(entry[3]),
						entry.size() > 4 and entry[4]))
	for entry: Array in saved.get("walls", []):
		edit.set_wall(data, Vector3i(int(entry[0]), int(entry[1]), int(entry[2])),
				HouseWall.new(StringName(entry[3]), StringName(entry[4]), StringName(entry[5])))
	var ids: Dictionary[int, int] = {0: 0}
	for entry: Array in saved.get("objects", []):
		ids[int(entry[0])] = data.new_object_id()
	for entry: Array in saved.get("objects", []):
		# An item that no longer exists is left out, not treated as a broken file.
		if Catalog.get_item(StringName(entry[1])) == null:
			continue
		var object := PlacedObject.new()
		object.id = ids[int(entry[0])]
		object.item_id = StringName(entry[1])
		object.position = Vector2(entry[2], entry[3])
		object.rotation = entry[4]
		object.height = entry[5]
		object.edge = Vector3i(int(entry[6]), int(entry[7]), int(entry[8]))
		object.side = int(entry[9])
		object.parent_id = ids.get(int(entry[10]), 0)
		if entry.size() > 11 and not String(entry[11]).is_empty():
			object.tint = Color.html(entry[11])
		object.mirrored = entry.size() > 12 and int(entry[12]) == 1
		object.on_roof = entry.size() > 13 and int(entry[13]) == 1
		edit.set_object(data, object.id, object)
	return edit
