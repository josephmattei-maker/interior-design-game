# Makes up clients: the fifty on the list and the random ones. A client is only ever asked to do
# what can be done with the items and land at hand.
class_name ClientFactory
extends RefCounted

const FIRST_NAMES: PackedStringArray = ["Ada", "Bruno", "Camille", "Dev", "Elio", "Fatima", "Gus",
		"Hana", "Ines", "Jonas", "Kira", "Leo", "Mina", "Nils", "Opal", "Pablo", "Quinn", "Rhea",
		"Soren", "Tilda", "Uma", "Viktor", "Wren", "Xavi", "Yara", "Zane", "Alma", "Boris",
		"Cleo", "Dara", "Emil", "Freya", "Gideon", "Hattie", "Ivo", "Juno", "Kofi", "Lena",
		"Mateo", "Noor", "Orla", "Pia", "Rafi", "Sasha", "Theo", "Ursa", "Vera", "Wes", "Yusuf"]
const JOBS: PackedStringArray = ["the baker", "the pilot", "the florist", "the surgeon", "the poet",
		"the chef", "the mechanic", "the DJ", "the vet", "the architect", "the teacher", "the sailor",
		"the painter", "the lawyer", "the gardener", "the actor", "the engineer", "the nurse",
		"the writer", "the dancer", "the banker", "the farmer", "the potter", "the climber",
		"the magician", "the tailor", "the cyclist", "the librarian", "the chemist", "the golfer"]
const STORIES: PackedStringArray = [
		"I've found the spot and I'd love a home to match.",
		"Work has been wild. I want somewhere calm to come back to.",
		"We're moving in next month, so there's no time to waste!",
		"I know what I like, and I'd like to see it all in one place.",
		"Make it feel like mine, please. I trust you.",
		"A fresh start, and I'm ready to enjoy it.",
		"Friends are always over, so it has to work for company."]
const REACTIONS: Array[PackedStringArray] = [
		["It will do. Thank you.", "This is lovely, thank you!", "Better than I imagined!"],
		["Fine work.", "I'm happy with this.", "Wow. Just wow."],
		["That's a home.", "You listened. Thank you.", "I'm speechless. In a good way!"]]
const DOORS: PackedStringArray = ["door", "double_door", "glass_door"]
## Categories a client may wish for some pieces from.
const WISH_CATEGORIES: PackedStringArray = ["Plants", "Lighting", "Decor", "Small props", "Garden"]
## Room area plus the walls and gaps around it, as a share of the land one room really takes.
const ROOM_SPACE := 1.5
## Rough cost of furnishing one room, and of each square meter of it.
const ROOM_COST := 1200.0
const AREA_COST := 130.0


## A client who wants about this many rooms. usable says which item ids may be used, land is the
## area in square meters the house may cover and budget_scale stretches the budget.
static func make(seed_value: int, rooms: RoomRules, usable: Callable, land: float, room_count: int,
		budget_scale: float) -> ClientBrief:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var brief := ClientBrief.new()
	var picked := _pick_rooms(rng, rooms, usable, land, room_count)
	var area := 0.0
	for rule: RoomRule in picked:
		area += rule.min_area
		brief.needs.append(_need("A " + rule.display_name.to_lower(), 4, [String(rule.type)], 1))
	if picked.size() > 0:
		brief.needs.append(_need("A door", 0, Array(DOORS).filter(usable), 1))
	brief.min_plots = ceili(area * ROOM_SPACE / 16.0)
	var categories := Array(WISH_CATEGORIES).filter(func(category: String) -> bool:
			return _usable_in(category, usable) >= 2)
	_shuffle(categories, rng)
	for category: String in categories.slice(0, rng.randi_range(1, 2)):
		brief.wishes.append(_need("Some %s" % category.to_lower(), 1, [category],
				mini(_usable_in(category, usable), rng.randi_range(2, 4))))
	brief.budget = int(round((picked.size() * ROOM_COST + area * AREA_COST) * budget_scale
			* rng.randf_range(0.85, 1.45) / 100.0)) * 100
	# Some clients want a compact home.
	if rng.randf() < 0.25:
		brief.max_floor_m2 = ceili(area * ROOM_SPACE * 1.5)
	var job := JOBS[rng.randi() % JOBS.size()]
	brief.display_name = "%s, %s" % [FIRST_NAMES[rng.randi() % FIRST_NAMES.size()], job]
	brief.story = STORIES[rng.randi() % STORIES.size()]
	brief.emoji_color = Color.from_hsv(rng.randf(), 0.55, 0.85)
	brief.reactions = REACTIONS[rng.randi() % REACTIONS.size()]
	return brief


## Turns a client into a nightmare: a piece from every category going, lots of each, none of it
## optional. They pay double.
static func make_picky(brief: ClientBrief, usable: Callable) -> void:
	brief.wishes.clear()
	for category: String in WISH_CATEGORIES:
		if _usable_in(category, usable) > 0:
			brief.needs.append(_need("At least 6 %s" % category.to_lower(), 1, [category], 6))
	brief.max_floor_m2 = 0
	brief.pay_scale = 2.0
	brief.display_name += " (very picky)"
	brief.story = "I have VERY particular taste, and I will count everything. I pay double."
	brief.emoji_color = Color(0.75, 0.1, 0.15)


## Rooms for a house that fits the land: as many as asked, fewer if they would not fit.
static func _pick_rooms(rng: RandomNumberGenerator, rooms: RoomRules, usable: Callable,
		land: float, room_count: int) -> Array[RoomRule]:
	var possible: Array[RoomRule] = []
	for rule in rooms.rules:
		if rule.needs.all(func(need: String) -> bool: return _any_usable(need, usable)):
			possible.append(rule)
	var picked: Array[RoomRule] = []
	var used := 0.0
	# Bedrooms and bathrooms first, since a home needs them.
	var order: Array[RoomRule] = possible.filter(func(rule: RoomRule) -> bool:
			return rule.type in [&"bedroom", &"bathroom"])
	var rest := possible.filter(func(rule: RoomRule) -> bool: return not order.has(rule))
	_shuffle(rest, rng)
	order.append_array(rest)
	for rule in order:
		if picked.size() >= room_count or used + rule.min_area * ROOM_SPACE > land:
			continue
		picked.append(rule)
		used += rule.min_area * ROOM_SPACE
	return picked


## True if one of the comma separated item ids can be used.
static func _any_usable(ids: String, usable: Callable) -> bool:
	for id in ids.split(","):
		if usable.call(StringName(id.strip_edges())):
			return true
	return false


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = list[i]
		list[i] = list[j]
		list[j] = swap


static func _usable_in(category: String, usable: Callable) -> int:
	return Catalog.get_by_category(category).filter(
			func(item: ItemDef) -> bool: return usable.call(item.id)).size()


static func _need(text: String, kind: int, matches: Array, count: int) -> ClientWish:
	var wish := ClientWish.new()
	wish.text = text
	wish.kind = kind as ClientWish.Kind
	wish.matches = PackedStringArray(matches)
	wish.count = count
	return wish
