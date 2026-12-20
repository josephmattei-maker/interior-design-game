# The home a new game begins with: 4 by 4 meters on the free land, with the cheapest of
# everything. It is an ordinary house, so all of it can be changed.
class_name StarterHome
extends RefCounted

## The home's corner with the lowest x and z, in cells.
const CORNER := Vector2i(90, 95)


## True when nothing at all has been built.
static func is_bare(data: HouseData) -> bool:
	var ground := data.get_floor(0)
	return data.get_floor(1).tiles.is_empty() and ground.tiles.is_empty() \
			and ground.walls.is_empty() and ground.objects.is_empty()


## The whole home as one edit on an empty lot.
static func edit(data: HouseData, lot: LotSettings, look: HouseLook) -> HouseEdit:
	var made := HouseEdit.new(0)
	# Bedroom across the back, kitchen front left, bathroom front right.
	for room: Array in [[Rect2i(0, 0, 10, 5), &"floor_wood_light"],
			[Rect2i(0, 5, 5, 5), &"floor_wood_light"], [Rect2i(5, 5, 5, 5), &"floor_tile"]]:
		var area: Rect2i = room[0]
		var id := data.new_room_id()
		var tiles: Array[Vector2i] = []
		for x in area.size.x:
			for y in area.size.y:
				var tile := CORNER + area.position + Vector2i(x, y)
				tiles.append(tile)
				made.set_tile(data, tile, HouseTile.new(id, room[1]))
		for edge in WallEdge.outline(tiles):
			made.set_wall(data, edge, HouseWall.new())
	# Front door into the kitchen, and one from each front room into the bedroom.
	for door: Vector2i in [Vector2i(1, 10), Vector2i(1, 5), Vector2i(6, 5)]:
		_on_wall(made, data, lot, look, &"door", door, 0.0)
	_on_wall(made, data, lot, look, &"window", Vector2i(5, 0), 0.95)
	_stand(made, data, lot, &"sleeping_bag", Vector2(2.6, 1.0), 90.0)
	_stand(made, data, lot, &"floor_lamp", Vector2(9.4, 0.6), 0.0)
	var fridge := _stand(made, data, lot, &"mini_fridge", Vector2(0.6, 5.6), 0.0)
	var plate := _stand(made, data, lot, &"hot_plate", Vector2(0.6, 5.6), 0.0)
	plate.height = Catalog.get_item(&"mini_fridge").size.y
	plate.parent_id = fridge.id
	_stand(made, data, lot, &"shower", Vector2(8.4, 8.4), 0.0)
	_stand(made, data, lot, &"toilet", Vector2(5.7, 8.9), 180.0)
	# The sink hangs on the wall between the kitchen and the bathroom, facing into the bathroom.
	var sink := _stand(made, data, lot, &"wall_sink", Vector2(5.0, 7.0), 90.0)
	sink.edge = Vector3i(CORNER.x + 5, CORNER.y + 6, WallEdge.Axis.Z)
	sink.side = 1
	sink.position.x += (look.wall_thickness + Catalog.get_item(sink.item_id).size.z) / 2.0
	sink.height = Catalog.get_item(sink.item_id).mount_height
	return made


# Sets a thing down. at is in cells from the home's corner, and may fall between cells.
static func _stand(made: HouseEdit, data: HouseData, lot: LotSettings, item: StringName,
		at: Vector2, rotation: float) -> PlacedObject:
	var object := PlacedObject.new()
	object.id = data.new_object_id()
	object.item_id = item
	object.position = (Vector2(CORNER) + at) * lot.cell_size - lot.size_m() / 2.0
	object.rotation = rotation
	made.set_object(data, object.id, object)
	return object


# A door or window three cells long, on a wall that runs along x from this corner of the home.
static func _on_wall(made: HouseEdit, data: HouseData, lot: LotSettings, look: HouseLook,
		item: StringName, from: Vector2i, height: float) -> void:
	var object := _stand(made, data, lot, item, Vector2(from) + Vector2(1.5, 0.0), 0.0)
	var start := CORNER + from
	object.edge = Vector3i(start.x, start.y, WallEdge.Axis.X)
	object.side = 1
	object.height = height
