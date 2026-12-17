# Builds the example house on an empty lot, as one edit, so one undo takes it all away.
class_name ExampleHouse
extends Node

@export var data: HouseData
@export var controller: BuildController
@export var layout: ExampleLayout
@export var client: ClientMode


## Only an empty lot takes the example, so nothing of the player's is ever built over.
func can_build() -> bool:
	var floor_data := data.get_floor(0)
	return client.brief == null and data.get_floor(1).tiles.is_empty() \
			and floor_data.tiles.is_empty() and floor_data.walls.is_empty() \
			and floor_data.objects.is_empty()


func build() -> void:
	if not can_build():
		return
	controller.use_tool(null)
	var edit := HouseEdit.new(0)
	var rooms: Dictionary[int, int] = {}
	for entry: Array in layout.tiles:
		if not rooms.has(entry[1]):
			rooms[entry[1]] = data.new_room_id()
		edit.set_tile(data, entry[0], HouseTile.new(rooms[entry[1]], entry[2]))
	for entry: Array in layout.walls:
		edit.set_wall(data, entry[0], HouseWall.new(entry[1], entry[2], entry[3]))
	var ids: Dictionary[int, int] = {0: 0}
	for entry: Array in layout.objects:
		ids[entry[0]] = data.new_object_id()
	for entry: Array in layout.objects:
		var object := PlacedObject.new()
		object.id = ids[entry[0]]
		object.item_id = entry[1]
		object.position = entry[2]
		object.rotation = entry[3]
		object.height = entry[4]
		object.edge = entry[5]
		object.side = entry[6]
		object.parent_id = ids[entry[7]]
		edit.set_object(data, object.id, object)
	controller.history.commit(edit, true)
