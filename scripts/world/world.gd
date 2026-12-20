# The world round the house. Levels the ground under your land, then has the ground, grass,
# trees, road and neighbours built on it, and does it again when land changes hands.
class_name World
extends Node

@export var lot: LotSettings
@export var look: HouseLook
@export var client: ClientMode
@export var data: HouseData
@export var ground: LotGround
@export var scenery: Scenery
@export var plot_trees: PlotTrees
@export var grass: Grass
@export var road: Road
@export var neighbors: Neighbors
@export var town: Town
@export var townsfolk: Node3D
@export var layout := WorldLayout.new()

## The street place whose lot is under the build grid for a job, or -1 at home.
var site := -1
var shops := Shops.new()

# Reshapes the land after a purchase, so the game keeps running meanwhile.
var _worker: Thread
# Land changed again while the worker was busy.
var _again := false
# A floor was laid or lifted out on wild land, and the land is about to be shaped again.
var _queued := false


func _ready() -> void:
	client.land_changed.connect(_on_land_changed)
	data.room_added.connect(_on_floor_changed)
	data.room_removed.connect(_on_floor_changed)
	client.changed.connect(_on_job)
	# The land is set up by the client mode, so wait until it has.
	_start.call_deferred()


func _start() -> void:
	_level()
	ground.rebuild()
	scenery.rebuild(layout)
	plot_trees.rebuild(layout)
	grass.rebuild(lot, layout, _mown.bind(client.plots, _floored()))
	road.shop_gaps = layout.shop_gaps(lot)
	road.build(layout.town(lot))
	town.build(layout.town(lot))
	# A child of the town, so it moves with it.
	town.add_child(shops)
	shops.build(layout, lot)
	_move_in()


func _exit_tree() -> void:
	if _worker != null and _worker.is_started():
		_worker.wait_to_finish()


func _on_land_changed() -> void:
	# The worker reads the levelled land, so it is not changed under its feet.
	if _worker != null:
		_again = true
		return
	_level()
	plot_trees.rebuild(layout)
	# The woods stand outside the lot, so only land bought at its edge moves them.
	var inner := Rect2i(Vector2i.ONE, lot.lot_tiles - Vector2i.ONE * 2)
	if not client.plots.tiles().all(inner.has_point):
		scenery.rebuild(layout)
	# A copy of the plots, so the worker never reads them while another one is being bought.
	var plots := Plots.new(lot)
	plots.set_tiles(client.plots.tiles())
	_worker = Thread.new()
	_worker.start(_reshape.bind(_mown.bind(plots, _floored())))


# A house can reach past your land (the example house, or a saved one). The wild grass there would
# grow up through its floor, so it is cut again.
func _on_floor_changed(floor_index: int, _room: int, cells: Array[Vector2i]) -> void:
	if floor_index != 0 or _queued:
		return
	for cell in cells:
		var tile := cell / lot.cells_per_tile()
		if not (client.plots.has_tile(tile) or client.plots.can_buy(tile)):
			_queued = true
			_replant.call_deferred()
			return


func _replant() -> void:
	_queued = false
	_on_land_changed()


# The cells of the ground floor, copied so the worker can read them.
func _floored() -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in data.get_floor(0).tiles:
		found[cell] = true
	return found


func _reshape(trim: Callable) -> void:
	var shaped := ground.shape(false)
	var found := grass.scatter(lot, layout, trim, false)
	_show_land.call_deferred(shaped, found, trim)


# The worker stays set until the grass is in, so a second purchase waits for all of it.
func _show_land(shaped: Array, found: Dictionary, trim: Callable) -> void:
	if _worker == null:
		return
	_worker.wait_to_finish()
	ground.apply(shaped)
	# The grass goes in a frame later, so the two do not add up to one long frame.
	await get_tree().process_frame
	await grass.plant(lot, layout, trim, found, true)
	_worker = null
	if _again:
		_again = false
		_on_land_changed()


func _level() -> void:
	var pads: Array[Rect2] = [layout.corridor(lot)]
	for i in layout.places.size():
		pads.append(layout.plot(lot, i))
	for i in layout.shop_places.size():
		pads.append(layout.shop_lot(lot, i))
	pads.append_array(TownPlan.FLATS)
	if site >= 0:
		var back := _shift().affine_inverse()
		for tile in client.plots.tiles():
			pads.append(back * _tile_area(tile))
	var cells := data.get_floor(0).tiles.keys()
	if not cells.is_empty():
		var house := Rect2(HouseSpace.corner(cells[0]), Vector2.ONE * lot.cell_size)
		for cell: Vector2i in cells:
			house = house.expand(HouseSpace.corner(cell))
			house = house.expand(HouseSpace.corner(cell + Vector2i.ONE))
		pads.append(house)
	Terrain.level(lot, client.plots.tiles(), pads)


# Your own plots, the ones you could buy, and the ground under and beside a floor are kept as lawn.
func _mown(x: float, z: float, plots: Plots, floored: Dictionary[Vector2i, bool]) -> bool:
	var tile := Vector2i(((Vector2(x, z) + lot.size_m() / 2.0) / lot.tile_size).floor())
	if plots.has_tile(tile) or plots.can_buy(tile):
		return true
	if floored.is_empty():
		return false
	# A clump spreads this far from its middle.
	for across: float in [-0.45, 0.0, 0.45]:
		for along: float in [-0.45, 0.0, 0.45]:
			if floored.has(HouseSpace.cell_at(Vector2(x + across, z + along))):
				return true
	return false


# A job brings the client's lot under the build grid, by moving the town round it.
func _on_job(brief: ClientBrief, _report: Dictionary) -> void:
	var wanted := -1 if brief == null else client.place_of(brief)
	if wanted == site and brief != null:
		return
	site = wanted
	var shift := _shift()
	var moved := Transform3D(Basis(Vector3.UP, -shift.get_rotation()),
			Vector3(shift.origin.x, 0.0, shift.origin.y))
	for part: Node3D in [ground, scenery, road, town, neighbors, grass]:
		part.transform = moved
	plot_trees.visible = site < 0
	townsfolk.visible = site < 0
	# Bought land can reach past the client's level plot, and the hills must not come up through it.
	if _past_the_pad():
		_level()
		ground.rebuild()
	_move_in()


func _past_the_pad() -> bool:
	if site < 0:
		return false
	var pad := Rect2(-layout.plot_width / 2.0, layout.front_edge(lot) - layout.plot_depth,
			layout.plot_width, layout.plot_depth)
	return client.plots.tiles().any(func(tile: Vector2i) -> bool: return not pad.encloses(_tile_area(tile)))


func _tile_area(tile: Vector2i) -> Rect2:
	return Rect2(Vector2(tile) * lot.tile_size - lot.size_m() / 2.0, Vector2.ONE * lot.tile_size)


# Takes the client's lot to where the building lot is, turning the street round if it is across.
func _shift() -> Transform2D:
	if site < 0:
		return Transform2D.IDENTITY
	var place := layout.places[site]
	if place.y > 0.0:
		return Transform2D(PI, Vector2(place.x, 2.0 * layout.road_middle(lot)))
	return Transform2D(0.0, Vector2(-place.x, 0.0))


func _move_in() -> void:
	neighbors.build(client.finished_houses(), lot, layout, look, site,
			client.free_house() if site >= 0 else "")


## Where a walker may go out of doors: your land and the town.
func walkable() -> Rect2:
	return TownPlan.BOUNDS


## Everything a walker outdoors could bump into.
func add_solids(world: WalkWorld) -> void:
	world.shift = _shift()
	for post in road.posts:
		world.add_post(post, 0.14)
	town.add_solids(world)
	shops.add_solids(world)
	scenery.add_solids(world)
	# The houses give their places as they stand, moved already.
	world.shift = Transform2D.IDENTITY
	neighbors.add_solids(world)
	if site < 0:
		plot_trees.add_solids(world)
