# A floor covering or wall finish that can be painted on.
class_name StyleItemDef
extends ItemDef

enum Pattern { PLAIN, PLANKS, TILES, MARBLE, CARPET, BRICK, PANELS, BOARDS, CHEVRON, HEXAGON,
		CHECKER, TERRAZZO, PARQUET, STRIPES, DOTS, FLOWERS, DIAMONDS, ASPHALT, PAVERS, FLAGSTONE,
		SLAB, PEBBLES, COBBLES }

@export var color := Color.WHITE
@export var pattern: Pattern = Pattern.PLAIN
## Size of one plank, tile, brick or panel in meters.
@export var piece_size := Vector2(1.0, 0.2)
@export var roughness: float = 0.8
