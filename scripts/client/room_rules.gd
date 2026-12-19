# Works out what each room is from what is in it. A room can be several types at once.
class_name RoomRules
extends Resource

@export var rules: Array[RoomRule] = []


## One entry per walled space: {"cells", "rules": Array[RoomRule], "rule": the first or null, "floor"}.
## The land behind the house, once it counts as a backyard, is one more entry without cells.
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
		var tiles := data.get_floor(floor_index).tiles
		for object: PlacedObject in data.get_floor(floor_index).objects.values():
			var cell := Vector2i(((object.position + half) / lot.cell_size).floor())
			if space_of.has(cell):
				held[space_of[cell]][object.item_id] = true
		for i in held.size():
			var open: bool = tiles[found[first + i].cells[0]].open
			var here := RoomRule.Place.OPEN if open else RoomRule.Place.INSIDE
			for rule in rules:
				if (rule.place == here or rule.place == RoomRule.Place.ANY) and rule.satisfied_by(held[i]):
					found[first + i].rules.append(rule)
			if not found[first + i].rules.is_empty():
				found[first + i].rule = found[first + i].rules[0]
	_add_backyard(data, lot, found)
	return found


# Behind the house means further from the road than its back wall, on open ground or a patio.
func _add_backyard(data: HouseData, lot: LotSettings, found: Array[Dictionary]) -> void:
	var back := INF
	var tiles := data.get_floor(0).tiles
	for cell: Vector2i in tiles:
		if not tiles[cell].open:
			back = minf(back, cell.y * lot.cell_size - lot.size_m().y / 2.0)
	if back == INF:
		return
	var held := {}
	for object: PlacedObject in data.get_floor(0).objects.values():
		if object.position.y < back and not object.on_roof:
			held[object.item_id] = true
	var met: Array = rules.filter(func(rule: RoomRule) -> bool:
			return rule.place == RoomRule.Place.BACKYARD and rule.satisfied_by(held))
	if not met.is_empty():
		found.append({"cells": [], "rules": met, "rule": met[0], "floor": 0})
