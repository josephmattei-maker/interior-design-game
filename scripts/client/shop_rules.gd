# What can be used from the start and what must be bought in the shop.
class_name ShopRules
extends Resource

## Everything in these categories is free from the start.
@export var free_categories: Array[String] = ["Rooms", "Walls", "Floors", "Wall styles",
		"Alternative rooms"]
## Anything this cheap is a basic, in any category.
@export var free_price: int = 120
## Basics that cost more but are needed for a first house.
@export var free_items: Array[StringName] = [&"door", &"window", &"bed_single", &"desk", &"sofa",
		&"dining_table", &"toilet", &"bathtub", &"shower", &"kitchen_sink", &"stove", &"fridge",
		&"counter", &"nightstand", &"wardrobe", &"ceiling_light", &"table_lamp", &"rug_small",
		&"tree", &"picket_fence", &"fence_gate", &"stairs", &"stairs_compact", &"stairs_ladder", &"wall_sink"]
## The shop price of an item is its price times this, unless the item names its own price.
@export var price_multiplier: float = 3.0
@export var min_price: int = 50


## Whether an item can be used without buying it.
func is_basic(item: ItemDef) -> bool:
	if item.premium > 0 or item.level > 1:
		return false
	if item.placement_type in [ItemDef.PlacementType.ROOM, ItemDef.PlacementType.STYLE_FLOOR,
			ItemDef.PlacementType.STYLE_WALL, ItemDef.PlacementType.LINE]:
		return true
	return free_categories.has(item.category) or item.price <= free_price \
			or free_items.has(item.id)


## What the shop asks for an item, or 0 for a basic.
func cost_of(item: ItemDef) -> int:
	if is_basic(item):
		return 0
	if item.premium > 0:
		return item.premium
	return maxi(min_price, int(round(item.price * price_multiplier / 10.0)) * 10)
