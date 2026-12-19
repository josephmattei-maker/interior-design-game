# Which items count as the same thing to a client. Every collection's piece counts like the plain
# one, and pieces of one family (all the rugs, all the sofas) stand in for each other.
class_name ItemKinds
extends RefCounted

## The starts of ids that only say which set or collection a piece is from.
const PREFIXES: PackedStringArray = ["atelier_", "bubble_", "coastal_", "colonial_", "farmhouse_",
		"foundry_", "gatsby_", "glamour_", "japandi_", "lakeside_", "loft_", "lookout_", "midcentury_",
		"paris_", "parlour_", "riviera_", "scandi_", "seventies_", "shaker_", "timber_", "mc_", "sc_",
		"ind_", "rus_", "deco_"]
## Each family by the word for it, with the kinds (ids without their set) that belong to it.
const FAMILIES: Dictionary[String, Array] = {
	"toilet": ["toilet"],
	"bathing": ["bathtub", "clawfoot_tub", "shower", "walk_in_shower"],
	"basin": ["wall_sink", "vanity", "double_vanity"],
	"kitchen sink": ["kitchen_sink", "sink"],
	"cooker": ["stove", "range_oven", "range"],
	"fridge": ["fridge", "mini_fridge", "french_fridge"],
	"counter": ["counter", "corner_counter", "island", "bar_counter"],
	"bed": ["bed", "bed_single", "bed_double", "four_poster", "bunk_bed", "crib", "mattress"],
	"bedroom storage": ["nightstand", "dresser", "wardrobe", "tall_drawers", "clothes_rack",
			"plastic_drawers", "tallboy", "blanket_chest", "credenza", "shelf", "hutch", "cabinet"],
	"dining table": ["dining_table", "round_table"],
	"chair": ["chair", "windsor_chair", "velvet_chair", "shell_chair", "folding_chair", "stool",
			"dining_chair"],
	"sofa": ["sofa", "linen_sofa", "velvet_sofa", "blush_loveseat", "loveseat", "chesterfield",
			"sectional"],
	"armchair": ["armchair", "boucle_armchair", "velvet_armchair"],
	"desk": ["desk", "walnut_desk", "sewing_table"],
	"bookcase": ["bookshelf", "bookcase", "shelving"],
	"tv": ["tv", "wall_tv", "cinema_seats"],
	"rug": ["rug", "rug_small", "rug_medium", "rug_large", "round_rug", "blush_rug", "checker_rug",
			"runner_rug", "runner"],
	"piano": ["grand_piano", "upright_piano"],
	"chandelier": ["chandelier", "crystal_chandelier"],
	"art": ["wall_art", "big_art", "gallery_wall", "sculpture", "macrame", "picture",
			"picture_frames"],
	"plant": ["plant", "plant_small", "plant_medium", "plant_large", "hanging_plant", "planter",
			"garden_box", "monstera", "palm", "snake_plant", "fiddle_fig", "bonsai", "cactus",
			"succulent"],
	"tree": ["tree", "tree_small", "tree_large", "pine_tree", "pine_tree_small", "pine_tree_large",
			"blossom_tree", "blossom_tree_small", "blossom_tree_large", "autumn_tree",
			"autumn_tree_small", "autumn_tree_large", "birch_tree", "birch_tree_small",
			"birch_tree_large"],
	"garden planting": ["flower_bed", "vegetable_bed", "shrub", "hedge", "rose_bush", "sunflowers",
			"hydrangea", "lavender", "topiary", "herb_planter", "planter", "garden_box", "greenhouse",
			"tree", "tree_small", "tree_large", "pine_tree", "pine_tree_small", "pine_tree_large",
			"blossom_tree", "blossom_tree_small", "blossom_tree_large", "autumn_tree",
			"autumn_tree_small", "autumn_tree_large", "birch_tree", "birch_tree_small",
			"birch_tree_large", "pond", "fountain", "bird_bath", "garden_gnome"],
	"backyard fun": ["bbq", "picnic_table", "patio_set", "patio_table", "patio_chair", "lawn_chair",
			"lounger", "hammock", "swing", "pool", "hot_tub", "fire_pit", "outdoor_kitchen",
			"barrel_sauna", "gazebo", "pergola", "dog_house", "bench", "bench_seat"],
	"porch seat": ["bench", "bench_seat", "lawn_chair", "lounge_chair", "lounger", "swing",
			"hammock", "patio_chair", "patio_set", "picnic_table", "armchair"],
	"porch light": ["outdoor_lamp", "garden_lantern", "lantern_post"],
	"door": ["door", "double_door", "glass_door", "french_door", "sliding_door"],
}


## An item's id without the set it comes from, so atelier_sofa is a sofa.
static func kind(id: StringName) -> String:
	var text := String(id)
	for prefix in PREFIXES:
		if text.begins_with(prefix):
			return text.substr(prefix.length())
	return text


## True if an item will do where this one was asked for.
static func covers(asked: StringName, item: StringName) -> bool:
	var wanted := kind(asked)
	var got := kind(item)
	if wanted == got:
		return true
	return FAMILIES.values().any(func(family: Array) -> bool:
			return family.has(wanted) and family.has(got))


## True if any of the items will do for any of those asked for.
static func any_covers(asked: Array, items: Array) -> bool:
	return asked.any(func(wanted: String) -> bool:
			return items.any(func(item: StringName) -> bool:
					return covers(StringName(wanted.strip_edges()), item)))
