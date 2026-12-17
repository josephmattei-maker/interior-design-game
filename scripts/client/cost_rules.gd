# What a house costs: the floor and walls themselves, what covers them, and everything in it.
class_name CostRules
extends Resource

## Price of bare floor, per square meter.
@export var floor_per_m2: float = 18.0
## Price of bare wall, per meter of length.
@export var wall_per_m: float = 25.0


func total(data: HouseData, lot: LotSettings) -> int:
	var cell := lot.cell_size
	var sum := 0.0
	for floor_index in HouseData.MAX_FLOORS:
		var story := data.get_floor(floor_index)
		for tile: HouseTile in story.tiles.values():
			sum += cell * cell * (floor_per_m2 + _price(tile.floor_style))
		for wall: HouseWall in story.walls.values():
			var piece := Catalog.get_item(wall.kind) as WallItemDef
			# Fences are not walls of the house, so they cost only their own price.
			var base := 0.0 if piece != null and piece.is_boundary() else wall_per_m
			sum += cell * (base + _price(wall.kind) + _price(wall.style_low)
					+ _price(wall.style_high))
		for object: PlacedObject in story.objects.values():
			sum += _price(object.item_id)
	return roundi(sum)


func _price(id: StringName) -> int:
	if id.is_empty():
		return 0
	var item := Catalog.get_item(id)
	return item.price if item != null else 0
