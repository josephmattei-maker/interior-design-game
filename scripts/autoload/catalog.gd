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
	var loaded := _load_all(files)
	for i in files.size():
		var file := files[i]
		if not file.ends_with(".tres"):
			continue
		var item := loaded[i] as ItemDef
		if item == null:
			push_warning("Catalog: %s is not an ItemDef, skipped." % file)
		elif item.id.is_empty() or _by_id.has(item.id):
			push_warning("Catalog: %s has an empty or repeated id, skipped." % file)
		else:
			_by_id[item.id] = item
			_items.append(item)


# One file at a time is most of the start up wait, so they are read on several threads at once.
# This goes through the loader's own threads: items that bring a model with them would freeze a
# plain worker thread while the main one waits for it.
func _load_all(files: PackedStringArray) -> Array:
	for file in files:
		if file.ends_with(".tres"):
			ResourceLoader.load_threaded_request(ITEMS_DIR + file)
	var loaded := []
	for file in files:
		loaded.append(ResourceLoader.load_threaded_get(ITEMS_DIR + file)
				if file.ends_with(".tres") else null)
	return loaded
