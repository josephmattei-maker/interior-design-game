# The flat ground of the lot: sized from LotSettings, with grid lines and a hovered tile highlight.
extends MeshInstance3D

@export var lot: LotSettings

@onready var _material := (mesh as PlaneMesh).material as ShaderMaterial


func _ready() -> void:
	(mesh as PlaneMesh).size = lot.size_m()
	_material.set_shader_parameter(&"lot_size", lot.size_m())
	_material.set_shader_parameter(&"tile_size", lot.tile_size)
	show_hovered_tile(GridService.NO_TILE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_grid"):
		var shown: bool = _material.get_shader_parameter(&"show_grid")
		_material.set_shader_parameter(&"show_grid", not shown)


func show_hovered_tile(tile: Vector2i) -> void:
	_material.set_shader_parameter(&"hovered_tile", tile)
