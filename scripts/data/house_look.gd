# Sizes and colors of floors and walls. Edit data/house_look.tres to change them everywhere.
class_name HouseLook
extends Resource

@export var wall_height: float = 2.8
@export var wall_thickness: float = 0.18
@export var floor_thickness: float = 0.1
@export var wall_color := Color(0.87, 0.83, 0.77)
@export var floor_color := Color(0.66, 0.49, 0.32)
## The white strip on top of every wall.
@export var cap_height: float = 0.1
@export var cap_color := Color(0.98, 0.97, 0.95)
@export var dark_cap_color := Color(0.17, 0.18, 0.21)
## A new room drops into place from this high.
@export var drop_height: float = 0.5
@export var drop_seconds: float = 0.28
@export_group("Arch")
@export var arch_width: float = 2.2
@export var arch_spring_height: float = 1.2
## Solid wall kept on each side of the opening.
@export var arch_side_width: float = 0.15
## A shorter wall than this stays solid.
@export var arch_min_span: float = 0.9
@export var arch_slices: int = 20
@export_group("View")
## Height walls are cut to in interior view.
@export var low_wall_height: float = 0.8
@export_group("Preview")
@export var ghost_floor_height: float = 0.16
@export var valid_color := Color(0.25, 0.8, 0.35, 0.4)
@export var invalid_color := Color(0.95, 0.2, 0.15, 0.7)
@export var selected_color := Color(0.3, 0.6, 1.0, 0.35)
@export_group("Garden edges")
@export var picket_spacing: float = 0.19
## Dry-stone fences: wall thickness, the capping slab, and how much thicker and taller the posts are.
@export var stone_thickness: float = 0.3
@export var stone_cap_height: float = 0.1
@export var stone_post_extra: float = 0.14
@export var stone_post_rise: float = 0.18
@export_group("Trim")
## The outside face of walls that have a room on one side only.
@export var siding_color := Color(0.6, 0.66, 0.55)
@export var skin_thickness: float = 0.02
@export var board_height: float = 0.2
## The strip along the bottom of walls, on the room side.
@export var baseboard_color := Color(0.98, 0.97, 0.95)
@export var baseboard_height: float = 0.14
