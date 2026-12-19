# The world round the house. Levels the ground under your land, then has the ground, grass,
# trees, road and neighbours built on it, and does it again when land changes hands.
class_name World
extends Node

@export var lot: LotSettings
@export var look: HouseLook
@export var client: ClientMode
@export var ground: LotGround
@export var scenery: Scenery
@export var plot_trees: PlotTrees
@export var grass: Grass
@export var road: Road
@export var neighbors: Neighbors
@export var layout := WorldLayout.new()

# Reshapes the land after a purchase, so the game keeps running meanwhile.
var _worker: Thread
# Land changed again while the worker was busy.
var _again := false


func _ready() -> void:
	client.land_changed.connect(_on_land_changed)
	client.changed.connect(func(brief: ClientBrief, _report: Dictionary) -> void:
			if brief == null:
				_move_in())
	# The land is set up by the client mode, so wait until it has.
	_start.call_deferred()


func _start() -> void:
	_level()
	ground.rebuild()
	scenery.rebuild(layout)
	plot_trees.rebuild(layout)
	grass.rebuild(lot, layout, _mown.bind(client.plots))
	road.build(lot, layout)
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
	_worker.start(_reshape.bind(_mown.bind(plots)))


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
	Terrain.level(lot, client.plots.tiles(), pads)


# Your own plots, and the ones you could buy, are kept as lawn.
func _mown(x: float, z: float, plots: Plots) -> bool:
	var tile := Vector2i(((Vector2(x, z) + lot.size_m() / 2.0) / lot.tile_size).floor())
	return plots.has_tile(tile) or plots.can_buy(tile)


func _move_in() -> void:
	neighbors.build(client.finished_houses(), lot, layout, look)


## Where a walker may go out of doors: your land, the road and its pavements.
func walkable() -> Rect2:
	var road := layout.corridor(lot)
	var near := -lot.size_m().y / 2.0
	return Rect2(-110.0, near, 220.0, road.end.y - near)


## Everything a walker outdoors could bump into.
func add_solids(world: WalkWorld) -> void:
	for post in road.posts:
		world.add_post(post, 0.14)
	neighbors.add_solids(world)
	scenery.add_solids(world)
	plot_trees.add_solids(world)
