# The flat ground of the lot: sized from LotSettings, with grid lines and a hovered tile highlight.
# Land that is not owned is dimmed, and plots that can be bought shine while buying.
class_name LotGround
extends MeshInstance3D

@export var lot: LotSettings

@onready var _material := (mesh as PlaneMesh).material as ShaderMaterial

# On foot the ground is just ground: no plots, grid or highlight.
var _walking := false
var _was := {}


func _ready() -> void:
	(mesh as PlaneMesh).size = lot.size_m()
	_material.set_shader_parameter(&"lot_size", lot.size_m())
	_material.set_shader_parameter(&"tile_size", lot.tile_size)
	show_hovered_tile(GridService.NO_TILE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_grid") and not _walking:
		var shown: bool = _material.get_shader_parameter(&"show_grid")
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
