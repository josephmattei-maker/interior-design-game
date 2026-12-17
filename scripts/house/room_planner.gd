# Works out which tiles and walls a room action changes. It only plans: nothing is changed here.
class_name RoomPlanner
extends RefCounted



## The tiles of a rectangle.
static func rectangle(area: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			tiles.append(Vector2i(x, y))
	return tiles


## True if every tile is on the lot and not taken.
static func fits(data: HouseData, lot: LotSettings, floor_index: int, tiles: Array[Vector2i],
		ignore_rooms: Array[int] = []) -> bool:
	var bounds := Rect2i(Vector2i.ZERO, lot.lot_cells())
	var taken := data.get_floor(floor_index).tiles
	for tile in tiles:
		# Upstairs only goes where there is house underneath.
		if floor_index > 0 and not data.indoor(floor_index - 1, tile):
			return false
		if not bounds.has_point(tile) or (taken.has(tile) and not ignore_rooms.has(taken[tile].room_id)):
			return false
	return true


## A new room. Walls go around the outside, except towards neighbor rooms, which open up
## into each other unless keep_walls is true. An outdoor area only adds its own edge where nothing
## stands yet.
static func place(data: HouseData, floor_index: int, tiles: Array[Vector2i],
		keep_walls: bool, kind: RoomItemDef = null) -> HouseEdit:
	var edit := HouseEdit.new(floor_index)
	var room_id := data.new_room_id()
	for tile in tiles:
		edit.set_tile(data, tile, HouseTile.new(room_id) if kind == null
				else HouseTile.new(room_id, kind.floor_style, kind.open))
	var own := _as_set(tiles)
	var outline := _as_set(WallEdge.outline(tiles))
	if kind != null and kind.open:
		if not kind.edge_wall.is_empty():
			for edge: Vector3i in outline:
				if edit.wall_after(data, edge) == null \
						and not _has_neighbor(data, edit, edge, own):
					edit.set_wall(data, edge, HouseWall.new(kind.edge_wall))
		return edit
	for edge in WallEdge.all(tiles):
		# Loose walls inside the new room go, and so do walls shared with a neighbor.
		var wanted := outline.has(edge) and (keep_walls or not _has_neighbor(data, edit, edge, own))
		if not wanted:
			edit.set_wall(data, edge, null)
		else:
			# A porch railing gives way to a proper wall.
			var wall := edit.wall_after(data, edge)
			if wall == null or wall.kind == &"railing":
				edit.set_wall(data, edge, HouseWall.new())
	return edit


## The tiles of these rooms.
static func room_tiles(data: HouseData, floor_index: int, room_ids: Array[int]) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var floor_tiles := data.get_floor(floor_index).tiles
	for tile in floor_tiles:
		if room_ids.has(floor_tiles[tile].room_id):
			tiles.append(tile)
	return tiles


## True if anything is built on top of these tiles, which holds them in place.
static func covered(data: HouseData, floor_index: int, tiles: Array[Vector2i]) -> bool:
	if floor_index + 1 >= HouseData.MAX_FLOORS:
		return false
	var above := data.get_floor(floor_index + 1).tiles
	return tiles.any(func(tile: Vector2i) -> bool: return above.has(tile))


## Deletes rooms. Neighbor rooms get their walls back where they touched it.
static func remove(data: HouseData, floor_index: int, room_ids: Array[int]) -> HouseEdit:
	var edit := HouseEdit.new(floor_index)
	var tiles := room_tiles(data, floor_index, room_ids)
	if covered(data, floor_index, tiles):
		return null
	_plan_removal(data, edit, tiles)
	for object in _objects_on(data, floor_index, tiles):
		edit.set_object(data, object.id, null)
	return edit


## Picks rooms up and puts them down moved or turned, with the walls drawn inside them.
## The same merge rule as placing applies at the new spot.
static func move(data: HouseData, floor_index: int, room_ids: Array[int], change: RoomTransform,
		keep_walls: bool) -> HouseEdit:
	var edit := HouseEdit.new(floor_index)
	var old_tiles := room_tiles(data, floor_index, room_ids)
	_plan_removal(data, edit, old_tiles)
	var new_tiles: Array[Vector2i] = []
	var open := false
	for tile in old_tiles:
		var landed := change.cell(tile)
		new_tiles.append(landed)
		var old := data.get_floor(floor_index).tiles[tile]
		open = old.open
		edit.set_tile(data, landed, HouseTile.new(old.room_id, old.floor_style, old.open))
	# The walls the rooms carry with them, by where they land.
	var carried_walls: Dictionary[Vector3i, HouseWall] = {}
	for edge in WallEdge.all(old_tiles):
		var wall: HouseWall = data.get_floor(floor_index).walls.get(edge)
		if wall == null:
			continue
		var swap := change.swaps_sides(edge)
		carried_walls[change.edge(edge)] = HouseWall.new(wall.kind,
				wall.style_high if swap else wall.style_low, wall.style_low if swap else wall.style_high)
	var own := _as_set(new_tiles)
	var outline := _as_set(WallEdge.outline(new_tiles))
	for edge in WallEdge.all(new_tiles):
		var carried: HouseWall = carried_walls.get(edge)
		if open:
			if carried != null and edit.wall_after(data, edge) == null:
				edit.set_wall(data, edge, carried)
		elif not outline.has(edge):
			edit.set_wall(data, edge, carried)
		elif not keep_walls and _has_neighbor(data, edit, edge, own):
			edit.set_wall(data, edge, null)
		elif edit.wall_after(data, edge) == null:
			edit.set_wall(data, edge, carried if carried != null else HouseWall.new())
	for object in _objects_on(data, floor_index, old_tiles):
		var moved := object.copy()
		moved.position = change.point(object.position)
		moved.rotation = fposmod(object.rotation + change.degrees(), 360.0)
		if moved.side != 0:
			var length := Catalog.get_item(object.item_id).footprint.x
			moved.edge = change.first_edge(object.edge, length)
			moved.side = -object.side if change.swaps_sides(object.edge) else object.side
		edit.set_object(data, object.id, moved)
	return edit


static func _plan_removal(data: HouseData, edit: HouseEdit, tiles: Array[Vector2i]) -> void:
	var own := _as_set(tiles)
	# Taking away an outdoor area never builds a wall.
	var open := not tiles.is_empty() and data.get_floor(edit.floor_index).tiles[tiles[0]].open
	for tile in tiles:
		edit.set_tile(data, tile, null)
	for edge in WallEdge.all(tiles):
		if open:
			# Its own railing goes; a wall of the house stays.
			var wall := edit.wall_after(data, edge)
			if wall != null and not _has_neighbor(data, edit, edge, own):
				edit.set_wall(data, edge, null)
			continue
		if not _has_neighbor(data, edit, edge, own):
			edit.set_wall(data, edge, null)
		elif edit.wall_after(data, edge) == null:
			edit.set_wall(data, edge, HouseWall.new())


## True if a tile beside this edge, other than the room's own, belongs to an indoor room.
static func _has_neighbor(data: HouseData, edit: HouseEdit, edge: Vector3i,
		own: Dictionary) -> bool:
	for tile in WallEdge.tiles_beside(edge):
		var there := edit.tile_after(data, tile)
		if not own.has(tile) and there != null and not there.open:
			return true
	return false


static func _as_set(items: Array) -> Dictionary:
	var found := {}
	for item: Variant in items:
		found[item] = true
	return found


## Objects standing on (or fixed to the inside of) these cells.
static func _objects_on(data: HouseData, floor_index: int,
		tiles: Array[Vector2i]) -> Array[PlacedObject]:
	var own := _as_set(tiles)
	var found: Array[PlacedObject] = []
	for object: PlacedObject in data.get_floor(floor_index).objects.values():
		if own.has(HouseSpace.cell_at(object.position)):
			found.append(object)
	return found
