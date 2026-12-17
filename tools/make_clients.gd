# Writes the client files in data/clients/ from number 6 up. Run it from the project folder:
#   godot --headless --path . -s tools/make_clients.gd
# The first five clients are written by hand. Each made client asks for more rooms and pays more
# than the one before, and unlocks one item that is dearer than the last one's.
extends SceneTree

const FIRST := 6
const LAST := 50
const FOLDER := "res://data/clients/"
const SKIP: PackedStringArray = ["Doors and windows", "Walls", "Rooms", "Alternative rooms"]


func _process(_delta: float) -> bool:
	var factory: GDScript = load("res://scripts/client/client_factory.gd")
	var rooms: Resource = load("res://data/room_rules.tres")
	var shop: Resource = load("res://data/shop_rules.tres")
	var catalog: Node = root.get_node("Catalog")
	var taken: Dictionary = {}
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".tres"):
			var brief: Resource = load(FOLDER + file)
			if int(brief.order) < FIRST:
				for id in brief.unlocks:
					taken[id] = true
	var prizes: Array = []
	for item: Resource in catalog.all_items():
		# Prizes are treats, never what a house cannot do without.
		if shop.cost_of(item) > 0 and not taken.has(item.id) and not SKIP.has(item.category) \
				and item.id != &"stairs":
			prizes.append(item)
	prizes.sort_custom(func(a: Resource, b: Resource) -> bool:
			return shop.cost_of(a) < shop.cost_of(b))
	var usable := func(id: StringName) -> bool:
		var item: Resource = catalog.get_item(id)
		return item != null and shop.cost_of(item) == 0
	var count := LAST - FIRST + 1
	for n in count:
		var tier := FIRST + n
		var prize: Resource = prizes[int(floor(n * (prizes.size() - 1) / float(count - 1)))]
		var wanted := clampi(3 + n / 6, 3, 9)
		var made: Resource = factory.make(tier * 7919, rooms, usable, 100000.0, wanted,
				pow(1.045, n))
		var first: String = factory.FIRST_NAMES[n % factory.FIRST_NAMES.size()]
		var job: String = factory.JOBS[(n * 7) % factory.JOBS.size()]
		made.display_name = "%s, %s" % [first, job]
		made.id = StringName("client_%d" % tier)
		made.order = tier
		made.unlocks = [prize.id] as Array[StringName]
		made.story += "\nI'd love to try the %s." % prize.display_name.to_lower()
		var path := FOLDER + "%02d_%s.tres" % [tier, first.to_lower()]
		var error := ResourceSaver.save(made, path)
		print(path, "  ", made.budget, "  ", prize.id, "  plots ", made.min_plots,
				"" if error == OK else "  FAILED %d" % error)
	return true
