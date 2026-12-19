# The ground: level on your land and the road, bumpy elsewhere (see Terrain), with the grid
# lines and hovered tile highlight over the lot.
# Land that is not owned is dimmed, and plots that can be bought shine while buying.
class_name LotGround
extends MeshInstance3D

@export var lot: LotSettings
## How far the ground runs from the middle, and how finely it is shaped near and far.
@export var reach: float = 420.0
@export var fine_reach: float = 66.0
@export var fine_step: float = 1.0
@export var coarse_step: float = 10.0

@onready var _material := (mesh as PlaneMesh).material as ShaderMaterial

# On foot the ground is just ground: no plots, grid or highlight.
var _walking := false
var _was := {}


func _ready() -> void:
	material_override = _material
	_material.set_shader_parameter(&"lot_size", lot.size_m())
	_material.set_shader_parameter(&"tile_size", lot.tile_size)
	show_hovered_tile(GridService.NO_TILE)


## Shapes the ground again from the terrain.
func rebuild() -> void:
	apply(shape(true))


## Works out the new ground without touching the node, so it can be done off the main thread.
## There `parallel` is off, to leave the other cores to the game.
func shape(parallel: bool) -> Array:
	var lines := PackedFloat32Array()
	var at := -reach
	while at < reach:
		lines.append(at)
		at += fine_step if at >= -fine_reach and at < fine_reach else coarse_step
	lines.append(reach)
	var count := lines.size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var triangles := PackedInt32Array()
	# Each corner, then the four spots round it that give its slope.
	var spots := PackedVector2Array()
	for iz in count:
		for ix in count:
			var spot := Vector2(lines[ix], lines[iz])
			spots.append(spot)
			spots.append(spot + Vector2(-0.5, 0.0))
			spots.append(spot + Vector2(0.5, 0.0))
			spots.append(spot + Vector2(0.0, -0.5))
			spots.append(spot + Vector2(0.0, 0.5))
	var high := Terrain.heights(spots, parallel)
	for i in range(0, spots.size(), 5):
		points.append(Vector3(spots[i].x, high[i], spots[i].y))
		normals.append(Vector3(high[i + 1] - high[i + 2], 1.0, high[i + 3] - high[i + 4]).normalized())
	for iz in count - 1:
		for ix in count - 1:
			var a := iz * count + ix
			triangles.append_array(PackedInt32Array(
					[a, a + 1, a + count, a + 1, a + count + 1, a + count]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = triangles
	return arrays


func apply(arrays: Array) -> void:
	var shaped := ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = shaped


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_grid") and not _walking:
		# Null until it is first set, which means the shader's own default: shown.
		var shown: bool = _material.get_shader_parameter(&"show_grid") != false
		_material.set_shader_parameter(&"show_grid", not shown)


func show_hovered_tile(tile: Vector2i) -> void:
	_material.set_shader_parameter(&"hovered_tile", GridService.NO_TILE if _walking else tile)


## Puts every building mark away while walking, and back afterwards.
func set_walking(on: bool) -> void:
	if on == _walking:
		return
	_walking = on
	for key: StringName in [&"use_plots", &"show_grid", &"show_cells"]:
		if on:
			_was[key] = _material.get_shader_parameter(key)
			_material.set_shader_parameter(key, false)
		else:
			_material.set_shader_parameter(key, _was[key])
	show_hovered_tile(GridService.NO_TILE)


## Shows which tiles are owned. Tiles that could be bought have a faint glow, and the one picked
## (blue channel) glows brighter.
func show_plots(plots: Plots, buying: bool, picked := GridService.NO_TILE) -> void:
	var image := Image.create(lot.lot_tiles.x, lot.lot_tiles.y, false, Image.FORMAT_RG8)
	for x in lot.lot_tiles.x:
		for y in lot.lot_tiles.y:
			var tile := Vector2i(x, y)
			image.set_pixel(x, y, Color(1.0 if plots.has_tile(tile) else 0.0,
					1.0 if buying and plots.can_buy(tile) else 0.0,
					1.0 if tile == picked else 0.0))
	_material.set_shader_parameter(&"plots_mask", ImageTexture.create_from_image(image))
	_material.set_shader_parameter(&"use_plots", true)
	_material.set_shader_parameter(&"buying_land", buying)


## Shows the small snapping grid while a building tool is in hand.
func set_building(on: bool) -> void:
	_material.set_shader_parameter(&"show_cells", on)
