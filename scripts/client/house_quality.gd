# Judges a finished house the way a client would: rooms that are too small, uneven, cramped or
# dark cost stars, and windows, fine woods, working appliances and gold add to them.
class_name HouseQuality
extends Resource

## At least this share of every room's floor must be free of furniture.
@export var min_free_share: float = 0.5
## The biggest normal room may be this many times the area of the smallest one.
@export var max_size_ratio: float = 3.0
## A room of this many small squares (40 cm each) or fewer is small. A bigger one is normal.
@export var small_cells: int = 36
## One small room is allowed for every this many normal rooms.
@export var normal_rooms_per_small: int = 3
## Smallest area, in square meters, for a room that is no particular type.
@export var untyped_min_area: float = 4.0
## Doors and windows that let daylight in.
@export var windows: Array[StringName] = [&"window", &"wide_window", &"glass_door", &"sliding_door"]
## Floors, walls and furniture in fine wood.
@export var wood_floors: Array[StringName] = [&"floor_wood_dark", &"floor_parquet", &"floor_chevron_walnut"]
@export var wood_walls: Array[StringName] = [&"wall_wood_panel"]
@export var wood_furniture: Array[StringName] = [&"walnut_desk", &"four_poster", &"grand_piano",
		&"library_ladder", &"sideboard", &"wardrobe", &"wine_rack", &"upright_piano"]
## Things a home is expected to have.
@export var functional: Array[StringName] = [&"toilet", &"bathtub", &"clawfoot_tub", &"shower",
		&"walk_in_shower", &"fridge", &"french_fridge", &"mini_fridge", &"stove", &"range_oven",
		&"microwave", &"dishwasher", &"washer", &"dryer", &"kitchen_sink", &"coffee_machine",
		&"espresso_station", &"toaster", &"tv", &"wall_tv", &"computer", &"laptop", &"gaming_rig",
		&"speaker", &"record_player"]
## Things made of gold or brass.
@export var gold: Array[StringName] = [&"trophy", &"sculpture", &"crystal_chandelier", &"chandelier",
		&"harp", &"globe", &"globe_bar", &"telescope", &"wall_clock", &"picture_frames"]
@export var points_per_window: int = 1
@export var max_window_points: int = 6
@export var points_per_wood_furniture: int = 2
@export var points_per_functional: int = 1
## A tile of fine wood floor, or a wall face of wood, is worth this little.
@export var wood_floor_tiles_per_point: int = 25
@export var wood_wall_faces_per_point: int = 10
## Points that make one bonus star, and the most bonus stars points can give.
@export var points_per_star: int = 10
@export var max_bonus_stars: int = 2
## Matching furniture earns style points.
@export var furniture_sets: FurnitureSets = FurnitureSets.new()
## Each gold item adds this much chance of a bonus star at hand in, up to the cap.
@export var gold_chance: float = 0.12
@export var max_gold_chance: float = 0.85


## What a house earns or loses. rooms come from RoomRules.rooms(). Returns {"problems": [{kind,
## text}], "points": int, "praise": Array[String], "gold": int, "bonus_stars": int}.
func assess(data: HouseData, lot: LotSettings, rooms: Array[Dictionary]) -> Dictionary:
	var problems: Array[Dictionary] = []
	var half := lot.size_m() / 2.0
	var sq := lot.cell_size * lot.cell_size
	var spaces: Array[Dictionary] = []
	for room in rooms:
		# The backyard has no floor to judge.
		if room.cells.is_empty():
			continue
		var first: Vector2i = room.cells[0]
		if data.indoor(room.floor, first):
			spaces.append({"room": room, "furniture": 0, "light": false, "windows": 0})
	var space_of: Dictionary[Vector3i, int] = {}
	for i in spaces.size():
		for cell: Vector2i in spaces[i].room.cells:
			space_of[Vector3i(cell.x, cell.y, spaces[i].room.floor)] = i
	var windows_total := 0
	var wood := 0
	var functional_seen: Dictionary[StringName, bool] = {}
	var gold_count := 0
	for floor_index in HouseData.MAX_FLOORS:
		var story := data.get_floor(floor_index)
		var wood_tiles := 0
		for tile: HouseTile in story.tiles.values():
			wood_tiles += 1 if wood_floors.has(tile.floor_style) and not tile.open else 0
		wood += wood_tiles / maxi(1, wood_floor_tiles_per_point)
		var wood_faces := 0
		for wall: HouseWall in story.walls.values():
			wood_faces += int(wood_walls.has(wall.style_low)) + int(wood_walls.has(wall.style_high))
		wood += wood_faces / maxi(1, wood_wall_faces_per_point)
		for object: PlacedObject in story.objects.values():
			var item := Catalog.get_item(object.item_id)
			if item == null:
				continue
			var is_window := windows.has(item.id)
			var home := _space_at(space_of, object.position, half, lot.cell_size, floor_index, is_window)
			if is_window and home >= 0:
				windows_total += 1
				spaces[home].windows += 1
				spaces[home].light = true
			if item.light_energy > 0.0 and home >= 0:
				spaces[home].light = true
			if wood_furniture.has(item.id):
				wood += points_per_wood_furniture
			if functional.has(item.id):
				functional_seen[item.id] = true
			if gold.has(item.id):
				gold_count += 1
			var on_floor := item.placement_type == ItemDef.PlacementType.FLOOR and not item.flat \
					and not item.stairs and object.parent_id == 0
			if on_floor and home >= 0:
				spaces[home].furniture += item.footprint.x * item.footprint.y
	_check_rooms(spaces, sq, problems)
	var matched := furniture_sets.tally(data, lot)
	var points := mini(windows_total * points_per_window, max_window_points) + wood \
			+ functional_seen.size() * points_per_functional + furniture_sets.points_of(matched)
	var praise: Array[String] = []
	for entry in matched:
		praise.append("%s. It all matches." % FurnitureSets.label(entry) if entry.have >= entry.total
				else "%s. Nice matching pieces." % FurnitureSets.label(entry))
	if windows_total >= 3:
		praise.append("Lovely windows, so much light.")
	if wood >= 4:
		praise.append("The fine wood is beautiful.")
	if functional_seen.size() >= 6:
		praise.append("Everything a home needs is here.")
	return {"problems": problems, "points": points, "praise": praise, "gold": gold_count,
			"bonus_stars": mini(points / maxi(1, points_per_star), max_bonus_stars)}


## The chance, from 0 to 1, that the gold in the house brings a bonus star.
func gold_luck(gold_count: int) -> float:
	return minf(gold_count * gold_chance, max_gold_chance)


## True for a small room that has no type: it counts as a small room.
func is_small_room(room: Dictionary, sq: float) -> bool:
	return room.rules.is_empty() and room.cells.size() <= small_cells


func _check_rooms(spaces: Array[Dictionary], sq: float, problems: Array[Dictionary]) -> void:
	var smallest := INF
	var biggest := 0.0
	var normal := 0
	var small_rooms := 0
	for space in spaces:
		var room: Dictionary = space.room
		var area: float = room.cells.size() * sq
		if room.cells.size() > small_cells:
			normal += 1
			smallest = minf(smallest, area)
			biggest = maxf(biggest, area)
		if is_small_room(room, sq):
			small_rooms += 1
			continue
		var name := _name_of(room)
		var needed := untyped_min_area
		for rule: RoomRule in room.rules:
			needed = maxf(needed, rule.min_area)
		if area < needed:
			problems.append({"kind": &"small", "text": "The %s is too small (%d m², it needs %d)." % [
					name, roundi(area), ceili(needed)]})
		if float(space.furniture) * sq > area * (1.0 - min_free_share):
			problems.append({"kind": &"cramped", "text": "The %s feels cramped. Keep half the floor free." % name})
		if not space.light:
			problems.append({"kind": &"dark", "text": "It is dark in the %s. Add a window or a lamp." % name})
	if normal > 1 and biggest > smallest * max_size_ratio:
		problems.append({"kind": &"uneven", "text": "The rooms are very different sizes. The largest can be 3 times the smallest."})
	if small_rooms > normal / maxi(1, normal_rooms_per_small):
		problems.append({"kind": &"small_rooms", "text": "Too many small rooms. You can have one for every 3 normal rooms."})


func _name_of(room: Dictionary) -> String:
	if room.rules.is_empty():
		return "room"
	return String(room.rules[0].display_name).to_lower()


# The space a point belongs to. A window sits on a wall, so it also looks a little to each side.
func _space_at(space_of: Dictionary[Vector3i, int], position: Vector2, half: Vector2,
		cell_size: float, floor_index: int, on_wall: bool) -> int:
	var reach := [Vector2.ZERO]
	if on_wall:
		reach = [Vector2(0.25, 0.0), Vector2(-0.25, 0.0), Vector2(0.0, 0.25), Vector2(0.0, -0.25)]
	for offset: Vector2 in reach:
		var cell := Vector2i(((position + offset + half) / cell_size).floor())
		var key := Vector3i(cell.x, cell.y, floor_index)
		if space_of.has(key):
			return space_of[key]
	return -1
