# Builds the example house on an empty lot, as one edit, so one undo takes it all away.
class_name ExampleHouse
extends Node

## Things further forward than this stood in front of the house.
const FRONT_GARDEN := 7.9

@export var data: HouseData
@export var controller: BuildController
@export var layout: ExampleLayout
@export var client: ClientMode
@export var lot: LotSettings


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
	# The layout was drawn round the middle of the lot: slide it back until it fronts the road.
	var front := 0
	for entry: Array in layout.tiles:
		front = maxi(front, (entry[0] as Vector2i).y + 1)
	var slide := (lot.road_row + 1) * lot.cells_per_tile() - front
	var meters := slide * lot.cell_size
	var step := Vector2i(0, slide)
	var edit := HouseEdit.new(0)
	var rooms: Dictionary[int, int] = {}
	for entry: Array in layout.tiles:
		if not rooms.has(entry[1]):
			rooms[entry[1]] = data.new_room_id()
		edit.set_tile(data, entry[0] + step, HouseTile.new(rooms[entry[1]], entry[2]))
	for entry: Array in layout.walls:
		edit.set_wall(data, entry[0] + Vector3i(0, slide, 0), HouseWall.new(entry[1], entry[2], entry[3]))
	var ids: Dictionary[int, int] = {0: 0}
	for entry: Array in layout.objects:
		ids[entry[0]] = data.new_object_id()
	for entry: Array in layout.objects:
		var object := PlacedObject.new()
		object.id = ids[entry[0]]
		object.item_id = entry[1]
		object.position = _moved(entry[1], entry[2], meters)
		object.rotation = entry[3]
		object.height = entry[4]
		object.edge = entry[5] + Vector3i(0, slide, 0)
		object.side = entry[6]
		object.parent_id = ids[entry[7]]
		edit.set_object(data, object.id, object)
	controller.history.commit(edit, true)


# Where a thing goes once the house has slid back. What stood in the front garden would be on the
# road, so it moves to the back garden; the mailbox stays by the pavement and the car beside the
# house.
func _moved(id: StringName, at: Vector2, slide: float) -> Vector2:
	if at.y < FRONT_GARDEN:
		return at + Vector2(0.0, slide)
	match id:
		&"mailbox":
			return Vector2(at.x, (lot.road_row + 1) * lot.tile_size - lot.size_m().y / 2.0 + 0.6)
		&"car", &"blue_car":
			return Vector2(at.x, at.y - 10.0)
	return Vector2(at.x, -at.y - 2.0 * FRONT_GARDEN - slide)
