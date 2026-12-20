# Where things are round the lot: the road runs along x just past the front edge of the first
# plots, with verges and pavements, and the neighbours' plots stand along both sides of it.
class_name WorldLayout
extends Resource

@export var verge_width: float = 1.5
@export var pavement_width: float = 2.0
@export var road_width: float = 7.0
## How far the road runs each way from the middle.
@export var road_reach: float = 420.0
## Room for one neighbour: along the road and back from the pavement.
@export var plot_width: float = 30.0
@export var plot_depth: float = 24.0
## Houses bigger than this are scaled down to fit.
@export var largest_house: float = 22.0
## Neighbours' places, in the order they are filled: how far along the road, and which side
## (1 across the road, -1 beside your own land).
@export var places: Array[Vector2] = [Vector2(-38, 1), Vector2(38, 1), Vector2(-58, -1),
		Vector2(58, -1), Vector2(-70, 1), Vector2(70, 1), Vector2(-90, -1), Vector2(90, -1),
		Vector2(-104, 1), Vector2(104, 1), Vector2(-124, -1), Vector2(124, -1), Vector2(-144, 1)]


## The same seed always lays out the same town.
@export var town_seed: int = 2024
## The shops across the road: the middle of each along it, clear of the street ahead of your door
## and of the neighbours' plots.
@export var shop_places := PackedFloat32Array([-18.6, -10.4, 10.4, 18.6])
@export var shop_size := Vector2(8.0, 9.0)

var _town: TownPlan


## The town round your street, worked out the first time it is asked for.
func town(lot: LotSettings) -> TownPlan:
	if _town == null:
		var keep: Array[Rect2] = [Rect2(-lot.size_m() / 2.0, lot.size_m()).grow(4.0),
				corridor(lot)]
		for i in places.size():
			keep.append(plot(lot, i).grow(1.0))
		for i in shop_places.size():
			keep.append(shop_lot(lot, i).grow(0.3))
		_town = TownPlan.new(town_seed, road_middle(lot), road_reach, road_width, pavement_width,
				keep)
	return _town


## The z of the front edge of the land that can be built on.
func front_edge(lot: LotSettings) -> float:
	return (lot.road_row + 1) * lot.tile_size - lot.size_m().y / 2.0


## The z of the middle of the road.
func road_middle(lot: LotSettings) -> float:
	return front_edge(lot) + verge_width + pavement_width + road_width / 2.0


## Everything from the near verge to the far one.
func corridor(lot: LotSettings) -> Rect2:
	var width := 2.0 * (verge_width + pavement_width) + road_width
	return Rect2(-road_reach, front_edge(lot), 2.0 * road_reach, width)


## The ground a neighbour's house and garden take.
func plot(lot: LotSettings, index: int) -> Rect2:
	var place := places[index]
	var road := corridor(lot)
	var near := road.end.y if place.y > 0.0 else road.position.y - plot_depth
	return Rect2(place.x - plot_width / 2.0, near, plot_width, plot_depth)


## The ground a shop stands on, its front at the far pavement.
func shop_lot(lot: LotSettings, index: int) -> Rect2:
	return Rect2(shop_places[index] - shop_size.x / 2.0, corridor(lot).end.y, shop_size.x, shop_size.y)


func in_shop(lot: LotSettings, point: Vector2) -> bool:
	for i in shop_places.size():
		if shop_lot(lot, i).grow(0.15).has_point(point):
			return true
	return false


## The places along the road between and beside the shops, where a post hides no way in.
func shop_gaps(lot: LotSettings) -> PackedVector2Array:
	var gaps := PackedVector2Array()
	for i in shop_places.size():
		var area := shop_lot(lot, i)
		for x: float in [area.position.x, area.end.x]:
			gaps.append(Vector2(x, area.position.y))
	return gaps


## The garage post, on your verge a few steps from the front door.
func garage_spot(lot: LotSettings) -> Vector2:
	return Vector2(-5.0, front_edge(lot) + verge_width / 2.0)


## The direction (x, z) a neighbour faces: towards the road.
func facing(index: int) -> Vector2:
	return Vector2(0.0, -places[index].y)


## True on a street or its pavements, a building lot, the verges or a neighbour's plot.
func taken(lot: LotSettings, x: float, z: float, margin := 0.0) -> bool:
	var point := Vector2(x, z)
	if town(lot).taken(x, z, margin) or corridor(lot).grow(margin).has_point(point):
		return true
	for i in places.size():
		if plot(lot, i).grow(margin).has_point(point):
			return true
	for i in shop_places.size():
		if shop_lot(lot, i).grow(margin).has_point(point):
			return true
	return false
