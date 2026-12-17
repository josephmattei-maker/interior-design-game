# Describes one thing that can be placed or painted. One .tres file in data/items/ per item.
class_name ItemDef
extends Resource

enum PlacementType { FLOOR, WALL_MOUNTED, IN_WALL, ROOM, STYLE_FLOOR, STYLE_WALL, LINE,
		WALL_PIECE, SURFACE, CEILING }
enum MaterialSound { WOOD, FABRIC, METAL, CERAMIC, STONE }

## Unique name used in code and save files. Never change it once houses have been saved.
@export var id: StringName
@export var display_name: String
@export_enum("Rooms", "Furniture", "Bedroom", "Kitchen", "Bathroom", "Floors", "Wall styles", "Walls",
		"Doors and windows", "Stairs", "Lighting", "Plants", "Decor", "Small props", "Electronics", "Hobbies",
		"Pets and kids", "Garden", "Outdoor",
		"Alternative rooms")
var category: String = "Furniture"
@export var thumbnail: Texture2D
## The 3D model that gets placed.
@export var scene: PackedScene
## Width (x) and depth (y) in sub-grid cells of 0.4 m.
@export var footprint: Vector2i = Vector2i.ONE
## Real width, height and depth of the model in meters.
@export var size := Vector3(0.4, 0.4, 0.4)
@export var placement_type: PlacementType = PlacementType.FLOOR
@export var price: int = 0
@export var material_sound: MaterialSound = MaterialSound.WOOD
## Rooms containing this item count as these types, for example "bedroom".
@export var room_type_tags: Array[StringName] = []
@export var unlocked: bool = true
## What it costs to buy this item with client money before it can be used. 0 means free.
@export var premium: int = 0
## Flat things like rugs lie under furniture and never block it.
@export var flat := false
## May stand on the lawn as well as indoors.
@export var outdoor := false
## Cuts a hole in the floor above.
@export var stairs := false
## Which way a person steps off the top of stairs, in the model's own grid (x, z). The railing
## round the hole upstairs leaves this side open. Turns with the object.
@export var stairs_exit := Vector2i(0, 1)
## For wall items: height of the model's bottom above the floor.
@export var mount_height: float = 0.0
## A hole with a round top, for archways.
@export var arched := false
## Tops that small props can stand on. Position y is the height; size x and z the area.
@export var surfaces: Array[AABB] = []
@export_group("Light")
## 0 means the item gives no light.
@export var light_energy: float = 0.0
@export var light_color := Color(1.0, 0.82, 0.6)
## Where the bulb sits, measured from the model's origin.
@export var light_offset := Vector3.ZERO
