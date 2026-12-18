# Matching furniture: pieces of one set placed together in one room earn a style bonus, shown as
# "Mid-century set 3/7". The sets and their points are tunables, the rest is counting.
class_name FurnitureSets
extends Resource

## Each set: its name, and the item ids that belong to it.
@export var sets: Dictionary = {
	"Mid-century": [&"mc_sofa", &"mc_armchair", &"mc_coffee_table", &"mc_credenza", &"mc_bed",
			&"mc_floor_lamp", &"mc_dining_chair"],
	"Nordic": [&"sc_sofa", &"sc_armchair", &"sc_coffee_table", &"sc_shelf", &"sc_bed",
			&"sc_floor_lamp", &"sc_dining_chair"],
	"Loft": [&"ind_sofa", &"ind_armchair", &"ind_coffee_table", &"ind_shelf", &"ind_bed",
			&"ind_floor_lamp", &"ind_dining_chair"],
	"Cabin": [&"rus_sofa", &"rus_armchair", &"rus_coffee_table", &"rus_hutch", &"rus_bed",
			&"rus_floor_lamp", &"rus_dining_chair"],
	"Deco": [&"deco_sofa", &"deco_armchair", &"deco_coffee_table", &"deco_cabinet", &"deco_bed",
			&"deco_floor_lamp", &"deco_dining_chair"],
}
## A set shows up once this many different pieces share a room.
@export var min_pieces: int = 2
## Points for every different piece after the first, and for the whole set together.
@export var points_per_piece: int = 1
@export var complete_bonus: int = 2
## Style points from all sets together never pass this.
@export var max_points: int = 8
## Pieces that complete a furniture collection, which has far more than a room can hold.
@export var collection_size: int = 7


## The best room for every set that has shown up, as [{name, have, total, points}], fullest first.
func tally(data: HouseData, lot: LotSettings) -> Array[Dictionary]:
	var owner_of: Dictionary[StringName, String] = {}
	for set_name: String in sets:
		for id: StringName in sets[set_name]:
			owner_of[id] = set_name
	# The big collections are sets too, without being listed.
	for item: ItemDef in Catalog.all_items():
		if not item.collection.is_empty():
			owner_of[item.id] = item.collection
	# room key -> set name -> item ids seen in that room.
	var rooms: Dictionary[Vector3i, Dictionary] = {}
	var half := lot.size_m() / 2.0
	for floor_index in HouseData.MAX_FLOORS:
		var story := data.get_floor(floor_index)
		for object: PlacedObject in story.objects.values():
			if not owner_of.has(object.item_id):
				continue
			var cell := Vector2i(((object.position + half) / lot.cell_size).floor())
			if not story.tiles.has(cell):
				continue
			var tile: HouseTile = story.tiles[cell]
			var key := Vector3i(tile.room_id, floor_index, 0)
			if not rooms.has(key):
				rooms[key] = {}
			var found: Dictionary = rooms[key]
			var set_name := owner_of[object.item_id]
			if not found.has(set_name):
				found[set_name] = {}
			found[set_name][object.item_id] = true
	var best: Dictionary[String, int] = {}
	for found: Dictionary in rooms.values():
		for set_name: String in found:
			best[set_name] = maxi(best.get(set_name, 0), found[set_name].size())
	var result: Array[Dictionary] = []
	for set_name: String in best:
		var have := best[set_name]
		if have < min_pieces:
			continue
		var total: int = sets[set_name].size() if sets.has(set_name) else collection_size
		have = mini(have, total)
		var points := (have - 1) * points_per_piece + (complete_bonus if have >= total else 0)
		result.append({"name": set_name, "have": have, "total": total, "points": points})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.have > b.have)
	return result


## "Mid-century set 3/7" for one entry of tally().
static func label(entry: Dictionary) -> String:
	return "%s set %d/%d" % [entry.name, entry.have, entry.total]


## The style points of a tally, capped.
func points_of(found: Array[Dictionary]) -> int:
	var total := 0
	for entry in found:
		total += entry.points
	return mini(total, max_points)
