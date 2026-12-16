# Size of the building lot. Edit data/lot_settings.tres to change it everywhere.
class_name LotSettings
extends Resource

@export var lot_tiles: Vector2i = Vector2i(20, 20)
## Width of one square building tile in meters.
@export var tile_size: float = 4.0
## Width of one furniture snapping cell in meters.
@export var cell_size: float = 0.4


## Lot width (x) and depth (y) in meters. The lot is centered on the world origin.
func size_m() -> Vector2:
	return Vector2(lot_tiles) * tile_size
