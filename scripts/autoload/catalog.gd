# Autoload "Catalog": loads every ItemDef in data/items/ and lists them by category.
extends Node

const ITEMS_DIR := "res://data/items/"

const TAGS := preload("res://data/item_tags.tres")

var _items: Array[ItemDef] = []
var _by_id: Dictionary[StringName, ItemDef] = {}


func _ready() -> void:
	_load_items()


## The item with this id, or null.
func get_item(id: StringName) -> ItemDef:
	return _by_id.get(id)


## True if a hidden search tag of the item contains the text, for example "plant" for a cactus.
func has_tag(item: ItemDef, text: String) -> bool:
	return TAGS.matches(item.id, text)


## Every item on offer, in file name order.
func all_items() -> Array[ItemDef]:
	return _items.filter(func(item: ItemDef) -> bool: return not item.retired)


## Items in one category, in file name order.
func get_by_category(category: String) -> Array[ItemDef]:
	return all_items().filter(func(item: ItemDef) -> bool: return item.category == category)


func _load_items() -> void:
	# ResourceLoader (not DirAccess) so the list is also correct in exported builds.
	var files := ResourceLoader.list_directory(ITEMS_DIR)
	files.sort()
	for file in files:
		if not file.ends_with(".tres"):
			continue
		var item := load(ITEMS_DIR + file) as ItemDef
		if item == null:
			push_warning("Catalog: %s is not an ItemDef, skipped." % file)
		elif item.id.is_empty() or _by_id.has(item.id):
			push_warning("Catalog: %s has an empty or repeated id, skipped." % file)
		else:
			_by_id[item.id] = item
			_items.append(item)
