# Works out what each room is from what is in it. A room can be several types at once.
class_name RoomRules
extends Resource

@export var rules: Array[RoomRule] = []


## One entry per walled space: {"cells", "rules": Array[RoomRule], "rule": the first or null, "floor"}.
func rooms(data: HouseData, lot: LotSettings) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var half := lot.size_m() / 2.0
	for floor_index in HouseData.MAX_FLOORS:
		var space_of: Dictionary[Vector2i, int] = {}
		var held: Array[Dictionary] = []
		for space: Array in data.get_spaces(floor_index):
			for cell: Vector2i in space:
				space_of[cell] = held.size()
			held.append({})
			found.append({"cells": space, "rules": [], "rule": null, "floor": floor_index})
		var first := found.size() - held.size()
		for object: PlacedObject in data.get_floor(floor_index).objects.values():
			var cell := Vector2i(((object.position + half) / lot.cell_size).floor())
			if space_of.has(cell):
				held[space_of[cell]][object.item_id] = true
		for i in held.size():
			for rule in rules:
				if rule.satisfied_by(held[i]):
					found[first + i].rules.append(rule)
			if not found[first + i].rules.is_empty():
				found[first + i].rule = found[first + i].rules[0]
	return found
