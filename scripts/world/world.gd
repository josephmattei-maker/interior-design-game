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


func _ready() -> void:
	client.land_changed.connect(_on_land_changed)
	client.changed.connect(func(brief: ClientBrief, _report: Dictionary) -> void:
			if brief == null:
				_move_in())
	# The land is set up by the client mode, so wait until it has.
	_start.call_deferred()


func _start() -> void:
	_on_land_changed()
	road.build(lot, layout)
	_move_in()


func _on_land_changed() -> void:
	var pads: Array[Rect2] = [layout.corridor(lot)]
	for i in layout.places.size():
		pads.append(layout.plot(lot, i))
	Terrain.level(lot, client.plots.tiles(), pads)
	ground.rebuild()
	scenery.rebuild(layout)
	plot_trees.rebuild(layout)
	grass.rebuild(lot, layout, _mown)


# Your own plots, and the ones you could buy, are kept as lawn.
func _mown(x: float, z: float) -> bool:
	var tile := Vector2i(((Vector2(x, z) + lot.size_m() / 2.0) / lot.tile_size).floor())
	return client.plots.has_tile(tile) or client.plots.can_buy(tile)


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
