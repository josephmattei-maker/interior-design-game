# One thing a client asks for, and how to tell whether the house has it.
class_name ClientWish
extends Resource

enum Kind { ITEMS, CATEGORY, FLOOR_STYLE, WALL_STYLE, ROOMS, STOREYS, COLLECTION }

@export var text: String
@export var kind: Kind = Kind.ITEMS
## Item ids, a category name, the start of style ids, or a room type, depending on the kind.
## COLLECTION takes a furniture collection's name. STOREYS needs none: count is how many floors with rooms the house must have.
@export var matches: PackedStringArray
@export var count: int = 1


## How many the house has so far.
func have(data: HouseData, rooms: Array[Dictionary]) -> int:
	var found := 0
	for floor_index in HouseData.MAX_FLOORS:
		var story := data.get_floor(floor_index)
		match kind:
			Kind.ITEMS:
				for object: PlacedObject in story.objects.values():
					found += 1 if ItemKinds.any_covers(Array(matches), [object.item_id]) else 0
			Kind.CATEGORY:
				for object: PlacedObject in story.objects.values():
					var item := Catalog.get_item(object.item_id)
					found += 1 if item != null and matches.has(item.category) else 0
			Kind.COLLECTION:
				for object: PlacedObject in story.objects.values():
					var piece := Catalog.get_item(object.item_id)
					found += 1 if piece != null and matches.has(piece.collection) else 0
			Kind.FLOOR_STYLE:
				for tile: HouseTile in story.tiles.values():
					found += 1 if _starts(tile.floor_style) else 0
			Kind.STOREYS:
				found += 1 if not story.tiles.is_empty() else 0
			Kind.WALL_STYLE:
				for wall: HouseWall in story.walls.values():
					found += 1 if _starts(wall.style_low) or _starts(wall.style_high) else 0
	if kind == Kind.ROOMS:
		for room in rooms:
			found += 1 if room.rules.any(func(rule: RoomRule) -> bool: return matches.has(rule.type)) else 0
	return found


## What to build to meet this, in plain words, for the hint button.
func hint(book: RoomRules) -> String:
	match kind:
		Kind.ROOMS:
			var parts: Array[String] = []
			for rule in book.rules:
				if not matches.has(rule.type):
					continue
				var needs: Array[String] = []
				for need in rule.needs:
					var ids := need.split(",")
					var names := _names(ids, 4)
					needs.append(names if ids.size() == 1 else "one of " + names)
				var where: String = ["", " (a Porch or Patio room)", "",
						" (outside, behind the house)"][rule.place]
				parts.append("%s%s: %s" % [rule.display_name, where, "; ".join(needs)])
			return "\n".join(parts)
		Kind.ITEMS:
			return "Any of: " + _names(matches, 6)
		Kind.CATEGORY:
			return "Anything from the %s tab." % " or ".join(matches)
		Kind.COLLECTION:
			return "Anything from the %s collection. Choose it in the list above the furniture." % matches[0]
		Kind.FLOOR_STYLE:
			return "Lay a matching floor in a room."
		Kind.WALL_STYLE:
			return "Paint or cover walls in a matching style."
		Kind.STOREYS:
			return "Build rooms on both floors, with stairs between."
	return ""


# Item names for some ids, a few at most.
func _names(ids: PackedStringArray, most: int) -> String:
	var names: Array[String] = []
	for id in ids:
		var item := Catalog.get_item(StringName(id.strip_edges()))
		if item != null and not names.has(item.display_name.to_lower()):
			names.append(item.display_name.to_lower())
	var shown := names.slice(0, most)
	return ", ".join(shown) + ("…" if names.size() > most else "")


func _starts(style: StringName) -> bool:
	for start in matches:
		if String(style).begins_with(start):
			return true
	return false
