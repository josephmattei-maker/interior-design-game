# Sizes and colors of floors and walls. Edit data/house_look.tres to change them everywhere.
class_name HouseLook
extends Resource

@export var wall_height: float = 2.8
@export var wall_thickness: float = 0.25
@export var floor_thickness: float = 0.1
@export var wall_color := Color(0.74, 0.7, 0.66)
@export var floor_color := Color(0.66, 0.5, 0.33)
