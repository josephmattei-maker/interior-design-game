# The land the player owns: a set of whole building tiles. Building is only allowed on it.
class_name Plots
extends RefCounted

## The set of owned tiles changed.
signal changed

var lot: LotSettings
var _owned: Dictionary[Vector2i, bool] = {}


func _init(new_lot: LotSettings) -> void:
	lot = new_lot


## Starts over with a block of plots in the middle of the lot.
func start(block: Vector2i) -> void:
	_owned.clear()
	var corner := (lot.lot_tiles - block) / 2
	for x in block.x:
		for y in block.y:
			_owned[corner + Vector2i(x, y)] = true
	changed.emit()


## Owns every tile, for tests and for a free lot.
func own_all() -> void:
	for x in lot.lot_tiles.x:
		for y in lot.lot_tiles.y:
			_owned[Vector2i(x, y)] = true
	changed.emit()


## Replaces the owned tiles with a list.
func set_tiles(tiles: Array) -> void:
	_owned.clear()
	for tile: Vector2i in tiles:
		_owned[tile] = true
	changed.emit()


func tiles() -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	list.assign(_owned.keys())
	return list


func count() -> int:
	return _owned.size()


func has_tile(tile: Vector2i) -> bool:
	return _owned.has(tile)


## True if this small cell is on owned land.
func has_cell(cell: Vector2i) -> bool:
	return _owned.has(Vector2i((Vector2(cell) / lot.cells_per_tile()).floor()))


## True if this ground position, in meters from the lot middle, is on owned land.
func has_point(point: Vector2) -> bool:
	var from_corner := point + lot.size_m() / 2.0
	return _owned.has(Vector2i((from_corner / lot.tile_size).floor()))


## True if a tile next to owned land could be bought.
func can_buy(tile: Vector2i) -> bool:
	if _owned.has(tile) or not Rect2i(Vector2i.ZERO, lot.lot_tiles).has_point(tile):
		return false
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if _owned.has(tile + step):
			return true
	return false


func add(tile: Vector2i) -> void:
	_owned[tile] = true
	changed.emit()
