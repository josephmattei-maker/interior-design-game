# A wall piece the player can draw along tile edges.
class_name WallItemDef
extends ItemDef

enum Shape { SOLID, GLASS, ARCH, FENCE, STONE }

@export var shape: Shape = Shape.SOLID
## Height in meters. 0 means a full-height wall.
@export var height: float = 0.0
## See-through colors (alpha below 1) work too.
@export var color := Color(0.74, 0.7, 0.66)


## Fences and stone walls mark out the garden: never cut down by the view, never painted.
func is_boundary() -> bool:
	return shape == Shape.FENCE or shape == Shape.STONE
