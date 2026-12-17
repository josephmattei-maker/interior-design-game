# Writes data/item_tags.tres: hidden search tags for every item. Run it from the project folder
# after adding items, it only adds tags and never touches the items:
#   godot --headless --path . -s tools/make_tags.gd
# Each group is a tag and the parts of item ids that earn it. Category tags come for free.
extends SceneTree

const GROUPS := {
	"plant": ["cactus", "succulent", "plant_", "monstera", "fiddle_fig", "snake_plant", "bonsai", "palm", "hydrangea", "lavender", "rose_bush", "sunflowers", "shrub", "topiary", "hedge", "tree", "flower", "herb_", "vegetable", "hanging_plant", "grass", "planter", "pond"],
	"green": ["cactus", "succulent", "plant_", "monstera", "fiddle_fig", "snake_plant", "palm", "shrub", "hedge", "grass", "paint_sage", "paint_forest", "floor_hex_green", "pine_tree", "topiary"],
	"garden": ["tree", "flower", "hedge", "shrub", "rose_bush", "sunflowers", "planter", "vegetable", "herb_", "bird_bath", "garden_gnome", "fountain", "pond", "path_stones", "stepping_stones", "boulders", "gazebo", "pergola", "greenhouse", "grass", "lavender", "hydrangea", "topiary", "bench", "swing", "lantern_post", "mailbox"],
	"outdoor": ["patio", "deck", "bbq", "fire_pit", "hot_tub", "pool", "picnic", "lawn_chair", "lounger", "hammock", "swing", "fence", "gate", "gazebo", "pergola", "greenhouse", "driveway", "terrace", "outdoor_", "mailbox", "dog_house", "barrel_sauna", "path_", "stepping", "cobbles", "pavers", "gravel", "pebbles", "asphalt", "boulders", "pond", "fountain", "porch", "garage", "stone_fence", "railing"],
	"tree": ["tree", "palm", "bonsai"],
	"flower": ["flower", "rose", "sunflowers", "hydrangea", "lavender", "blossom", "vase"],
	"set": ["mc_", "sc_", "ind_", "rus_", "deco_"],
	"mid-century": ["mc_"],
	"nordic": ["sc_"],
	"scandinavian": ["sc_"],
	"loft": ["ind_"],
	"industrial": ["ind_"],
	"cabin": ["rus_"],
	"deco": ["deco_"],
	"seat": ["chair", "sofa", "stool", "bench", "armchair", "loveseat", "chesterfield", "sectional", "bean_bag", "beanbag", "pouf", "ottoman", "cushion", "lounge", "swing", "hammock", "cinema_seats", "massage_chair", "shell_chair", "lounger"],
	"couch": ["sofa", "loveseat", "chesterfield", "sectional", "linen_sofa", "velvet_sofa"],
	"table": ["table", "desk", "counter", "island", "console", "sideboard", "nest_tables", "dressing_table", "bar_counter", "pool_table"],
	"bed": ["bed_", "bunk_bed", "four_poster", "crib", "mattress", "hammock", "cat_bed", "dog_bed"],
	"sleep": ["bed_", "bunk_bed", "four_poster", "crib", "mattress", "hammock", "pillows", "throw_blanket", "alarm_clock"],
	"storage": ["shelf", "shelves", "bookshelf", "drawers", "dresser", "wardrobe", "cabinet", "pantry", "rack", "cube_shelf", "trunk", "crate", "boxes", "basket", "sideboard", "filing", "shoe_rack", "wine_rack", "knife_block", "dish_rack", "coat_rack", "clothes_rack"],
	"light": ["lamp", "light", "chandelier", "lantern", "candles", "pendant", "neon", "lava_lamp", "string_lights", "fireplace", "fire_pit"],
	"lamp": ["lamp", "lantern", "pendant", "chandelier", "tripod", "arc_lamp", "globe_pendant"],
	"ceiling": ["ceiling_light", "chandelier", "pendant", "globe_pendant", "rattan_pendant", "crystal_chandelier"],
	"rug": ["rug", "runner_rug", "bath_mat", "carpet"],
	"decor": ["art", "vase", "sculpture", "frame", "mirror", "clock", "globe", "snow_globe", "trophy", "flamingo", "neon", "paper_", "macrame", "candles", "curtains", "pillows", "throw_blanket", "suit_of_armor", "gnome", "lantern", "bird_bath", "rubber_duck", "lava_lamp"],
	"art": ["art", "frame", "sculpture", "gallery_wall", "easel", "paper_", "neon_heart"],
	"mirror": ["mirror"],
	"window": ["window", "glass_wall", "glass_door", "french_door", "sliding_door", "greenhouse", "clerestory", "porthole"],
	"door": ["door", "gate", "archway", "arch_wall"],
	"wall": ["wall_", "half_wall", "full_wall", "glass_partition", "glass_balustrade", "railing", "fence", "arch_wall", "paint_"],
	"floor": ["floor_", "deck_tile", "patio", "driveway", "path_", "cobbles", "pavers", "gravel", "pebbles"],
	"paint": ["paint_"],
	"wallpaper": ["paper_"],
	"tile": ["tile", "mosaic", "hex", "checker", "subway", "terrazzo", "slate", "flagstone", "cobbles", "pavers"],
	"wood": ["wood", "parquet", "chevron", "cedar", "boards", "slats", "oak", "walnut", "four_poster", "bookshelf", "desk", "wardrobe", "barrel", "pergola", "deck", "picnic", "rocking_horse"],
	"stone": ["stone", "marble", "slate", "flagstone", "cobbles", "boulders", "brick", "concrete", "pavers", "terrazzo", "gazebo", "fountain", "bird_bath"],
	"brick": ["brick"],
	"glass": ["glass", "window", "aquarium", "greenhouse", "snow_globe", "globe", "vase", "bottles"],
	"gold": ["trophy", "crystal_chandelier", "chandelier", "sculpture", "harp", "globe_bar", "brass", "candles"],
	"fancy": ["crystal_chandelier", "chandelier", "grand_piano", "harp", "chesterfield", "velvet_", "four_poster", "marble", "hot_tub", "pool", "trophy", "wine_fridge", "globe_bar", "designer_lounge", "cinema_seats", "sculpture", "suit_of_armor", "espresso_station", "fountain", "gazebo"],
	"cheap": ["mattress", "crate", "boxes", "plastic_", "milk_crate", "stool", "folding_chair", "bean_bag", "beanbag", "mini_fridge", "hot_plate", "toaster", "kettle", "cup", "trash_bin", "mop_bucket", "laundry_basket", "floor_cushion", "bicycle"],
	"bathroom": ["toilet", "bathtub", "clawfoot", "shower", "sink", "vanity", "towel_rail", "bath_mat", "toiletries", "rubber_duck", "hot_tub", "mirror", "laundry"],
	"toilet": ["toilet"],
	"sink": ["sink", "vanity"],
	"bath": ["bathtub", "clawfoot", "shower", "hot_tub", "bath_mat", "towel", "toiletries", "rubber_duck", "barrel_sauna"],
	"wash": ["sink", "vanity", "shower", "bathtub", "clawfoot", "washer", "dryer", "dishwasher", "laundry", "mop_bucket", "ironing"],
	"kitchen": ["counter", "island", "stove", "range_", "hot_plate", "fridge", "kitchen_sink", "dishwasher", "microwave", "toaster", "kettle", "coffee", "espresso", "stand_mixer", "cooking_pots", "cutting_board", "knife_block", "dish_rack", "pantry", "upper_cabinet", "plates", "tea_set", "outdoor_kitchen", "bar_counter", "wine_", "fruit_bowl", "bread", "cake", "pizza", "cooler", "herb_planter"],
	"cook": ["stove", "range_", "hot_plate", "microwave", "toaster", "kettle", "stand_mixer", "cooking_pots", "cutting_board", "knife_block", "bbq", "outdoor_kitchen", "fire_pit"],
	"appliance": ["fridge", "stove", "range_", "microwave", "dishwasher", "washer", "dryer", "toaster", "kettle", "coffee", "espresso", "stand_mixer", "hot_plate", "desk_fan", "tv", "computer", "laptop", "speaker", "record_player", "game_console", "gaming_rig", "wine_fridge", "range_hood", "treadmill", "exercise_bike"],
	"cold": ["fridge", "cooler", "wine_fridge", "mini_fridge"],
	"drink": ["coffee", "espresso", "kettle", "tea_set", "cup", "bottles", "wine_", "globe_bar", "bar_", "milk_crate", "cooler"],
	"food": ["fruit_bowl", "bread", "cake", "pizza", "plates", "cooking_pots", "pantry", "vegetable", "herb_", "bbq", "picnic"],
	"laundry": ["washer", "dryer", "laundry_basket", "ironing_board", "mop_bucket", "clothes_rack"],
	"clothes": ["wardrobe", "dresser", "tall_drawers", "clothes_rack", "plastic_drawers", "coat_rack", "shoe_rack", "dressing_table", "sunglasses", "laundry", "ironing", "washer", "dryer", "suit_of_armor"],
	"electronics": ["tv", "computer", "laptop", "speaker", "record_player", "game_console", "gaming_rig", "arcade", "alarm_clock", "desk_fan", "telescope", "lava_lamp", "cinema_seats"],
	"screen": ["tv", "computer", "laptop", "gaming_rig", "arcade", "game_console"],
	"music": ["piano", "guitar", "drum_kit", "harp", "record_player", "speaker"],
	"instrument": ["piano", "guitar", "drum_kit", "harp"],
	"game": ["pool_table", "arcade", "chess_set", "game_console", "gaming_rig", "ball_pit", "toy_", "doll_house", "rocking_horse", "teddy_bear", "checker"],
	"toy": ["toy_", "doll_house", "rocking_horse", "teddy_bear", "ball_pit", "rubber_duck", "blocks", "snow_globe"],
	"kid": ["crib", "toy_", "doll_house", "rocking_horse", "teddy_bear", "ball_pit", "bunk_bed", "rubber_duck"],
	"pet": ["cat_", "dog_", "bird_bath", "aquarium", "bird"],
	"cat": ["cat_"],
	"dog": ["dog_"],
	"fish": ["aquarium", "pond", "fountain"],
	"exercise": ["treadmill", "exercise_bike", "weights", "yoga_mat", "punching", "bicycle", "barrel_sauna", "pool"],
	"fitness": ["treadmill", "exercise_bike", "weights", "yoga_mat", "bicycle"],
	"office": ["desk", "office_chair", "filing_cabinet", "laptop", "computer", "bookshelf", "globe", "desk_lamp", "library_ladder", "magazines", "books"],
	"book": ["book", "magazines", "library_ladder", "globe"],
	"hobby": ["easel", "sewing_table", "telescope", "chess_set", "guitar", "record_player", "weights", "yoga_mat", "tripod", "drum_kit", "harp", "bicycle"],
	"vehicle": ["car", "motorbike", "bicycle"],
	"car": ["car", "blue_car", "garage_door", "driveway"],
	"fire": ["fireplace", "fire_pit", "candles", "bbq", "lantern", "lava_lamp"],
	"warm": ["fireplace", "fire_pit", "throw_blanket", "hot_tub", "barrel_sauna", "pillows", "rug", "candles"],
	"soft": ["pillows", "throw_blanket", "rug", "carpet", "bean_bag", "beanbag", "pouf", "floor_cushion", "teddy_bear", "curtains", "cushion", "mattress", "velvet_", "boucle", "linen_", "chesterfield", "sectional"],
	"water": ["pool", "pond", "fountain", "bird_bath", "hot_tub", "aquarium", "shower", "bathtub", "clawfoot", "sink", "vanity"],
	"party": ["string_lights", "neon", "lava_lamp", "paper_", "cake", "pizza", "bottles", "wine_", "globe_bar", "bar_", "speaker", "pool_table", "arcade", "flamingo", "hot_tub"],
	"bar": ["bar_", "globe_bar", "wine_", "bottles", "bar_stool"],
	"wine": ["wine_"],
	"coffee": ["coffee", "espresso"],
	"tea": ["tea_set", "kettle"],
	"stairs": ["stairs", "ladder", "terrace_steps"],
	"ladder": ["ladder"],
	"roof": ["roof", "gazebo", "pergola"],
	"fence": ["fence", "gate", "railing", "glass_balustrade", "hedge"],
	"modern": ["glass_", "floating", "neon", "designer", "tripod", "arc_lamp", "globe_pendant", "floor_concrete", "wall_concrete", "wall_slats", "espresso", "gaming_rig", "floor_black_white"],
	"rustic": ["rus_", "barrel", "wicker", "rattan", "macrame", "stone_fence", "brick", "wall_cedar", "trunk", "crate", "milk_crate", "boulders", "dog_house", "picnic"],
	"vintage": ["record_player", "four_poster", "chesterfield", "rocking_horse", "clawfoot", "suit_of_armor", "grand_piano", "globe", "telescope", "floor_checker", "floor_black_white"],
	"cozy": ["fireplace", "throw_blanket", "pillows", "rug", "candles", "bean_bag", "beanbag", "armchair", "string_lights", "hammock", "cat_bed", "dog_bed"],
	"small": ["mini_fridge", "stool", "cup", "kettle", "toaster", "bonsai", "succulent", "desk_lamp", "alarm_clock", "plant_small", "rug_small"],
	"big": ["grand_piano", "pool", "hot_tub", "gazebo", "greenhouse", "pergola", "sectional", "plant_large", "rug_large", "big_art", "big_room", "tree", "car"],
	"hang": ["hanging_plant", "macrame", "hammock", "swing", "pendant", "chandelier", "wall_", "curtains", "paper_lantern", "string_lights"],
	"shop": [],
}
const BY_NAME := {
	"cactus": ["desert", "spiky"], "couch": ["sofa"], "sofa": ["couch"], "tv": ["television", "telly"],
	"fridge": ["refrigerator"], "toilet": ["loo", "wc"], "loo": [], "stove": ["oven", "cooker", "hob"],
	"range_oven": ["oven", "cooker"], "bathtub": ["bath", "tub"], "shower": ["bath"], "bed_single": ["bunk"],
	"dresser": ["chest of drawers"], "wardrobe": ["closet", "armoire"], "door": ["entrance", "front door"],
	"window": ["glass", "pane"], "lamp": [], "fan": ["cooling"], "computer": ["pc", "desktop"],
	"laptop": ["pc", "notebook"], "gaming_rig": ["pc", "computer"], "game_console": ["video game"],
	"car": ["automobile", "vehicle"], "blue_car": ["automobile"], "bicycle": ["bike", "cycle"],
	"motorbike": ["motorcycle", "bike"], "ceiling_light": ["lamp", "bulb"], "wall_art": ["painting", "picture"],
	"big_art": ["painting", "picture"], "picture_frames": ["photos", "picture"], "books": ["reading", "library"],
	"coffee_machine": ["espresso", "caffeine"], "coffee_maker": ["caffeine"], "cat_tree": ["scratcher"],
	"flamingo": ["bird", "pink"], "hot_tub": ["spa", "jacuzzi"], "barrel_sauna": ["spa"], "massage_chair": ["spa", "relax"],
	"sunglasses": ["glasses", "shades"], "trash_bin": ["rubbish", "garbage", "waste"], "milk_crate": ["box"],
	"cardboard_boxes": ["moving"], "teddy_bear": ["plush", "stuffed animal"], "lava_lamp": ["retro"],
	"neon_heart": ["sign"], "garden_gnome": ["elf", "statue"], "suit_of_armor": ["knight", "statue"],
	"mailbox": ["post", "letters"], "swing": ["playground"], "gazebo": ["shelter", "pavilion"],
	"wall_sink": ["basin", "washbasin"], "vanity": ["basin", "washbasin"], "kitchen_sink": ["basin"],
	"mop_bucket": ["cleaning"], "washer": ["washing machine"], "dryer": ["tumble"], "dishwasher": ["dishes"],
	"stairs": ["steps", "staircase"], "stairs_ladder": ["loft"], "stairs_spiral": ["spiral"], "terrace_steps": ["staircase"],
}


func _process(_delta: float) -> bool:
	var catalog: Node = root.get_node("Catalog")
	var out: Dictionary = {}
	for item: ItemDef in catalog.all_items():
		var id := String(item.id)
		var found: Array[String] = []
		for tag: String in GROUPS:
			for part: String in GROUPS[tag]:
				if id.contains(part):
					found.append(tag)
					break
		for tag: String in BY_NAME.get(id, []):
			found.append(tag)
		found.append(item.category.to_lower())
		# The words of the id that the name leaves out, for example "stairs_l" is also "l".
		for word in id.split("_"):
			if word.length() > 3 and not item.display_name.to_lower().contains(word):
				found.append(word)
		var unique := PackedStringArray()
		for tag in found:
			var plain := tag.to_lower()
			if not unique.has(plain) and not item.display_name.to_lower().contains(plain) or plain == item.category.to_lower() and not unique.has(plain):
				unique.append(plain)
		out[item.id] = unique
	var resource := ItemTags.new()
	resource.tags = out
	ResourceSaver.save(resource, "res://data/item_tags.tres")
	var empty := 0
	for id in out:
		empty += 1 if out[id].size() <= 1 else 0
		if out[id].size() <= 1:
			print("FEW ", id)
	print("TAGS ", out.size(), " items, ", empty, " with at most one tag")
	return true
