# Describes one thing that can be placed or painted. One .tres file in data/items/ per item.
class_name ItemDef
extends Resource

enum PlacementType { FLOOR, WALL_MOUNTED, IN_WALL, ROOM, STYLE_FLOOR, STYLE_WALL, LINE }
enum MaterialSound { WOOD, FABRIC, METAL, CERAMIC, STONE }

## Unique name used in code and save files. Never change it once houses have been saved.
@export var id: StringName
@export var display_name: String
@export_enum("Rooms", "Furniture", "Floors", "Wall styles", "Walls", "Doors and windows",
		"Lighting", "Plants and decor", "Outdoor", "Alternative rooms")
var category: String = "Furniture"
@export var thumbnail: Texture2D
## The 3D model that gets placed.
@export var scene: PackedScene
## Width (x) and depth (y) in sub-grid cells of 0.4 m.
@export var footprint: Vector2i = Vector2i.ONE
@export var placement_type: PlacementType = PlacementType.FLOOR
@export var price: int = 0
@export var material_sound: MaterialSound = MaterialSound.WOOD
## Rooms containing this item count as these types, for example "bedroom".
@export var room_type_tags: Array[StringName] = []
@export var unlocked: bool = true
