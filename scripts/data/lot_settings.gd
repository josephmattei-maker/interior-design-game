# Size of the building lot. Edit data/lot_settings.tres to change it everywhere.
class_name LotSettings
extends Resource

@export var lot_tiles: Vector2i = Vector2i(20, 20)
## The last row of tiles that can be built on. The road runs just past it.
@export var road_row: int = 10
## Width of one square building tile in meters.
@export var tile_size: float = 4.0
## Width of one furniture snapping cell in meters.
@export var cell_size: float = 0.4


## Lot width (x) and depth (y) in meters. The lot is centered on the world origin.
func size_m() -> Vector2:
	return Vector2(lot_tiles) * tile_size


## How many small snapping cells fit along one side of a building tile.
func cells_per_tile() -> int:
	return roundi(tile_size / cell_size)


## Lot width and depth in cells. The house is stored on this grid.
func lot_cells() -> Vector2i:
	return lot_tiles * cells_per_tile()
