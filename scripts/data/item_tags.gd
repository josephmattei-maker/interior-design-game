# Hidden words for finding items in the search box, for example a cactus is also found by "plant".
# Written by tools/make_tags.gd. Items found only through a tag come after those found by name.
class_name ItemTags
extends Resource

## Item id to its tags.
@export var tags: Dictionary = {}


## The tags of an item.
func of(id: StringName) -> PackedStringArray:
	return tags.get(id, PackedStringArray())


## True if any tag of the item contains the text.
func matches(id: StringName, text: String) -> bool:
	for tag in of(id):
		if tag.contains(text):
			return true
	return false
