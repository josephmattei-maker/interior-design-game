# What stairs do to the story above them: they cut a hole in its floor, and the hole gets a railing
# except where the stairs step out.
class_name Stairs
extends RefCounted

## The height, in meters, one story of the stair models climbs. Models are stretched to fit the
## real story height.
const MODEL_RISE := 2.9


## One entry per set of stairs on the story below: {"cells": every cell of the hole, "exit": the
## direction in cells (x, y) people step off in}.
static func openings(data: HouseData, floor_index: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if floor_index <= 0:
		return found
	for object: PlacedObject in data.get_floor(floor_index - 1).objects.values():
		var item := Catalog.get_item(object.item_id)
		if item == null or not item.stairs:
			continue
		var quarter := roundi(object.rotation / 90.0)
		var half := PlacementRules.half_size(item)
		if posmod(quarter, 2) == 1:
			half = Vector2(half.y, half.x)
		var low := HouseSpace.cell_at(object.position - half + Vector2.ONE * 0.05)
		var high := HouseSpace.cell_at(object.position + half - Vector2.ONE * 0.05)
		var cells: Array[Vector2i] = []
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				cells.append(Vector2i(x, y))
		found.append({"cells": cells, "exit": turned(item.stairs_exit, quarter)})
	return found


## Cells of a story left open by stairs on the story below.
static func holes(data: HouseData, floor_index: int) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	for opening in openings(data, floor_index):
		for cell: Vector2i in opening.cells:
			cells[cell] = true
	return cells


## A direction turned by whole quarter turns, the way a placed object turns.
static func turned(direction: Vector2i, quarter: int) -> Vector2i:
	var result := direction
	for i in posmod(quarter, 4):
		result = Vector2i(result.y, -result.x)
	return result


## True if the stairs below lead to a room on this story.
static func reaches_rooms(data: HouseData, floor_index: int) -> bool:
	var tiles := data.get_floor(floor_index).tiles
	for opening in openings(data, floor_index):
		for cell: Vector2i in opening.cells:
			if tiles.has(cell):
				return true
	return false
