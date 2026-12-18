# Everything that can be used while walking: what each thing is, what E or a click does to it, the
# movement, particles and sound that go with it, and putting it all back when the walk ends.
class_name WalkInteractions
extends Node3D

## Item id to what it does. The words shown come from VERBS.
const KINDS: Dictionary[String, Array] = {
	"fire": ["fireplace", "fire_pit", "candles", "cake"],
	"tv": ["tv", "wall_tv", "computer", "laptop", "game_console", "gaming_rig", "arcade"],
	"radio": ["record_player", "speaker"],
	"piano": ["grand_piano", "upright_piano"],
	"guitar": ["guitar"], "drums": ["drum_kit"], "harp": ["harp"],
	"water": ["kitchen_sink", "wall_sink", "double_vanity", "bathtub", "clawfoot_tub", "shower",
			"walk_in_shower", "outdoor_kitchen"],
	"flush": ["toilet"],
	"splash": ["fountain", "pond", "pool", "hot_tub", "bird_bath", "aquarium"],
	"cook": ["stove", "range_oven", "hot_plate", "cooking_pots", "coffee_machine", "coffee_maker",
			"espresso_station", "range_hood"],
	"kettle": ["kettle", "tea_set"],
	"toaster": ["toaster"], "microwave": ["microwave"],
	"machine": ["washer", "dryer", "dishwasher", "sewing_table", "stand_mixer"],
	"open": ["fridge", "french_fridge", "mini_fridge", "wine_fridge", "wardrobe", "pantry", "trunk",
			"dresser", "nightstand", "tall_drawers", "filing_cabinet", "cardboard_boxes",
			"cooler", "mc_credenza", "deco_cabinet", "rus_hutch", "sideboard"],
	"sit": ["chair", "armchair", "sofa", "sectional", "bench", "bench_seat", "bar_stool", "stool",
			"office_chair", "velvet_chair", "velvet_armchair", "velvet_sofa", "linen_sofa",
			"blush_loveseat", "boucle_armchair", "chesterfield", "designer_lounge", "lounge_chair",
			"shell_chair", "windsor_chair", "folding_chair", "lawn_chair", "bean_bag", "beanbag",
			"pouf", "ottoman_bench", "floor_cushion", "cinema_seats", "massage_chair",
			"picnic_table", "mc_sofa", "mc_armchair", "mc_dining_chair", "sc_sofa", "sc_armchair",
			"sc_dining_chair", "ind_sofa", "ind_armchair", "ind_dining_chair", "rus_sofa",
			"rus_armchair", "rus_dining_chair", "deco_sofa", "deco_armchair", "deco_dining_chair"],
	"sleep": ["bed_single", "bed_double", "bunk_bed", "four_poster", "hammock", "lounger",
			"mc_bed", "sc_bed", "ind_bed", "rus_bed", "deco_bed"],
	"rock": ["rocking_horse", "swing", "crib"],
	"spin": ["globe", "desk_fan", "globe_bar", "toy_train"],
	"squeak": ["teddy_bear", "rubber_duck", "flamingo", "garden_gnome", "doll_house",
			"toy_blocks", "ball_pit", "snow_globe"],
	"alarm": ["alarm_clock"], "clock": ["wall_clock"],
	"grill": ["bbq"],
	"rustle": ["tree", "tree_small", "tree_large", "pine_tree", "pine_tree_small",
			"pine_tree_large", "birch_tree", "birch_tree_small", "birch_tree_large", "blossom_tree",
			"blossom_tree_small", "blossom_tree_large", "autumn_tree", "autumn_tree_small",
			"autumn_tree_large", "plant_small", "plant_medium", "plant_large", "monstera",
			"snake_plant", "fiddle_fig", "palm", "cactus", "bonsai", "succulent", "rose_bush",
			"hydrangea", "lavender", "sunflowers", "shrub", "topiary", "hedge", "flower_bed",
			"vegetable_bed", "herb_planter", "flower_vase", "grass_clump", "planter",
			"greenhouse"],
	"read": ["bookshelf", "books", "magazines", "cube_shelf", "ind_shelf", "sc_shelf",
			"library_ladder"],
	"workout": ["treadmill", "exercise_bike", "weights"],
	"cat": ["cat_bed", "cat_tree"], "dog": ["dog_bed", "dog_house"],
	"stargaze": ["telescope"],
	"honk": ["car", "blue_car", "motorbike"], "bell": ["bicycle"],
	"admire": ["mirror", "round_mirror", "floor_mirror", "vanity", "dressing_table", "easel",
			"sculpture", "suit_of_armor", "trophy", "big_art", "wall_art", "gallery_wall",
			"neon_heart", "chess_set"],
	"pool": ["pool_table"],
	"mailbox": ["mailbox"],
}
const VERBS: Dictionary[String, String] = {
	"light": "switch", "fire": "light or put out", "tv": "switch on or off", "radio": "play",
	"piano": "play", "guitar": "strum", "drums": "play", "harp": "play", "water": "run the water at",
	"flush": "flush", "splash": "splash", "cook": "use", "kettle": "boil", "toaster": "make toast in",
	"microwave": "heat something in", "machine": "start", "open": "open", "sit": "sit on",
	"sleep": "lie down on", "rock": "push", "spin": "spin", "squeak": "squeeze", "alarm": "set off",
	"clock": "wind", "grill": "grill on", "rustle": "water", "read": "read from",
	"workout": "work out with", "cat": "say hello at", "dog": "say hello at",
	"stargaze": "look through", "honk": "honk", "bell": "ring the bell of", "admire": "admire",
	"pool": "play on", "mailbox": "check",
}
const QUOTES: Array[String] = [
	"\"A home is built one small choice at a time.\"",
	"Chapter 4: in which the sofa is moved for the ninth time.",
	"Recipe card: toast. Step one, bread. Step two, patience.",
	"\"Never trust a chair you have not sat in.\"",
	"A pressed flower falls out from between the pages.",
	"\"The window seat is always taken by the cat.\"",
]
const COMPLIMENTS: Array[String] = ["Looking sharp.", "Very tasteful.", "You could stare all day.",
		"A fine piece.", "Hmm. Yes. Art."]
## Lights shown by screens and flames.
const SCREEN_HUES: Array[Color] = [Color(0.4, 0.6, 1.0), Color(0.5, 1.0, 0.7), Color(1.0, 0.55, 0.75),
		Color(1.0, 0.85, 0.5)]

@export var reach: float = 2.4

var walk: Walkthrough

var _kind_of: Dictionary[String, String] = {}
# Object id to what is running on it now: {"nodes", "tween"}.
var _running: Dictionary[int, Dictionary] = {}
# Model to its transform before it was first moved, and lamps to whether they were lit.
var _moved: Dictionary[Node3D, Transform3D] = {}
var _lamps: Dictionary[Light3D, bool] = {}
var _tweens: Array[Tween] = []
var _extras: Array[Node] = []


func _init() -> void:
	for kind in KINDS:
		for id: String in KINDS[kind]:
			_kind_of[id] = kind


## What using this item does, or "" for nothing.
func kind_of(item: ItemDef) -> String:
	var kind: String = _kind_of.get(String(item.id), "")
	if kind.is_empty() and item.light_energy > 0.0:
		return "light"
	return kind


## The usable object in the middle of the view: {"id", "distance", "verb", "name"}, or empty.
func aim(floor_index: int, origin: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var best_distance := reach
	for object: PlacedObject in walk.data.get_floor(floor_index).objects.values():
		var item := Catalog.get_item(object.item_id)
		var kind := kind_of(item)
		var node := walk.things.node_of(object.id)
		if kind.is_empty() or node == null:
			continue
		var into := walk.things.transform_of(object, floor_index).affine_inverse()
		var size := item.size.max(Vector3(0.2, 0.2, 0.2))
		var box := AABB(Vector3(-size.x / 2.0, 0.0, -size.z / 2.0), size)
		var start := into * origin
		var hit: Variant = box.intersects_ray(start, into.basis * direction)
		if hit == null:
			continue
		var distance := start.distance_to(hit)
		if distance < best_distance:
			best_distance = distance
			best = {"id": object.id, "distance": distance, "verb": VERBS[kind],
					"name": item.display_name.to_lower()}
	return best


func use(id: int, floor_index: int) -> void:
	var object: PlacedObject = walk.data.get_floor(floor_index).objects.get(id)
	var node := walk.things.node_of(id)
	if object == null or node == null:
		return
	var item := Catalog.get_item(object.item_id)
	var at := walk.things.transform_of(object, floor_index)
	var top := at.origin + Vector3.UP * item.size.y
	var middle := at.origin + Vector3.UP * item.size.y * 0.5
	var front := at.basis.z
	match kind_of(item):
		"light":
			_sound(&"click", middle)
			_bounce(node, 0.05)
			for lamp: Light3D in node.find_children("*", "Light3D", true, false):
				if not _lamps.has(lamp):
					_lamps[lamp] = lamp.visible
				lamp.visible = not lamp.visible
				_note(top, "on" if lamp.visible else "off")
		"fire":
			if not _stop(id):
				_sound(&"whoosh", middle)
				var flames := _particles(at.origin + Vector3.UP * minf(item.size.y * 0.35, 0.5)
						+ front * 0.1, Color(1.0, 0.55, 0.12), 0.045, 40, 1.0, 0.8, 0.2, true)
				var glow := _glow(flames.position + Vector3.UP * 0.2, Color(1.0, 0.5, 0.2), 2.0)
				_running[id] = {"nodes": [flames, glow, _sound(&"crackle", middle, true)]}
		"tv":
			if not _stop(id):
				var arcade := item.id == &"arcade" or item.id == &"gaming_rig"
				_sound(&"arcade" if arcade else &"tv", middle)
				var glow := _glow(middle + front * (item.size.z / 2.0 + 0.3), SCREEN_HUES[0], 1.2)
				var nodes: Array = [glow]
				var tween := create_tween().set_loops()
				for hue in SCREEN_HUES:
					tween.tween_property(glow, ^"light_color", hue, 0.8)
				if item.id == &"tv" or item.id == &"wall_tv":
					var screen := _screen(at, item)
					for hue in SCREEN_HUES:
						tween.parallel().tween_property(screen.material_override, ^"albedo_color",
								hue, 0.8)
					nodes.append(screen)
				_running[id] = {"nodes": nodes, "tween": tween}
		"radio":
			if not _stop(id):
				var music := walk.add_sound(Songs.stream(randi() % Songs.SONGS.size()), top, true)
				var notes := _particles(top, Color(0.45, 0.65, 1.0), 0.035, 10, 1.6, 0.4, 0.3, false)
				_extras.append(music)
				_running[id] = {"nodes": [music, notes], "tween": _pulse(node, 0.03, 0.3)}
		"piano":
			walk.open_modal(PianoMenu.new(), func(menu: PianoMenu) -> void:
					menu.chosen.connect(_play_song.bind(id, node, top)))
		"guitar":
			_sound(&"strum", middle)
			_wobble(node, 0.08, 5)
			_burst(top, Color(0.45, 0.65, 1.0))
		"harp":
			_sound(&"harp", middle)
			_wobble(node, 0.03, 4)
			_burst(top, Color(1.0, 0.85, 0.4))
		"drums":
			_sound(&"drums", middle)
			_hits(node, [0.0, 0.3, 0.6, 0.75, 0.9, 1.2, 1.35, 1.5, 1.75])
		"water":
			if not _stop(id):
				var drops := _particles(middle + Vector3.UP * minf(item.size.y * 0.45, 0.8),
						Color(0.55, 0.78, 1.0), 0.018, 90, 0.5, -0.4, 0.12, false)
				drops.gravity = Vector3(0, -6, 0)
				_running[id] = {"nodes": [drops, _sound(&"water", middle, true)]}
		"flush":
			_sound(&"flush", middle)
			_wobble(node, 0.03, 8)
			_burst(top, Color(0.55, 0.78, 1.0))
		"splash":
			_sound(&"splash", middle)
			var drops := _burst(at.origin + Vector3.UP * (item.size.y * 0.7), Color(0.55, 0.8, 1.0), 60)
			drops.gravity = Vector3(0, -5, 0)
		"cook":
			if not _stop(id):
				var steam := _particles(top, Color(0.95, 0.95, 0.95, 0.5), 0.07, 24, 1.8, 0.35, 0.12,
						false)
				_running[id] = {"nodes": [steam, _sound(&"bubble", middle, true)]}
		"kettle":
			_sound(&"whistle", middle)
			_wobble(node, 0.1, 8)
			_burst(top, Color(0.95, 0.95, 0.95, 0.7))
		"toaster":
			_sound(&"toast", middle)
			var tween := _keep(create_tween())
			tween.tween_interval(0.9)
			tween.tween_callback(func() -> void:
					_bounce(node, 0.25)
					_burst(top, Color(0.85, 0.6, 0.3))
					walk.tell("Toast's up."))
		"microwave":
			_sound(&"machine", middle)
			var glow := _glow(middle + front * 0.4, Color(1.0, 0.85, 0.45), 0.8)
			_shake(node, 3.0)
			var tween := _keep(create_tween())
			tween.tween_interval(3.0)
			tween.tween_callback(glow.queue_free)
		"machine":
			_sound(&"machine", middle)
			_shake(node, 3.0)
		"open":
			_sound(&"door_open", middle)
			_bounce(node, 0.06)
			var glow := _glow(middle + front * (item.size.z / 2.0 + 0.2), Color(1.0, 0.95, 0.8), 1.0)
			var tween := _keep(create_tween())
			tween.tween_property(glow, ^"light_energy", 0.0, 1.6)
			tween.tween_callback(glow.queue_free)
			walk.tell(_found_in(item))
		"sit":
			_sound(&"sit", middle)
			_bounce(node, 0.04)
			walk.sit(Vector2(at.origin.x, at.origin.z), clampf(item.size.y * 0.55, 0.3, 0.75),
					atan2(-front.x, -front.z))
		"sleep":
			_sound(&"lullaby", middle)
			_bounce(node, 0.03)
			walk.sleep()
		"rock":
			_sound(&"creak", middle)
			_wobble(node, 0.18, 6, 0.35)
		"spin":
			_sound(&"spin", middle)
			var rest := _rest(node)
			var tween := _keep(create_tween())
			tween.tween_method(func(turn: float) -> void:
					node.transform.basis = rest.basis.rotated(Vector3.UP, turn), 0.0, TAU * 3.0, 1.6) \
					.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		"squeak":
			_sound(&"squeak", middle)
			_bounce(node, 0.25)
			_burst(top, Color(1.0, 0.6, 0.75))
		"alarm":
			_sound(&"alarm", middle)
			_shake(node, 1.0)
		"clock":
			_sound(&"chime", middle)
			_wobble(node, 0.05, 4)
			walk.tell("It is %s." % Time.get_time_string_from_system().left(5))
		"grill":
			if not _stop(id):
				var smoke := _particles(top, Color(0.6, 0.6, 0.6, 0.5), 0.09, 24, 2.2, 0.4, 0.2, false)
				_running[id] = {"nodes": [smoke, _sound(&"sizzle", middle, true)]}
		"rustle":
			_sound(&"rustle", middle)
			_wobble(node, 0.05, 6)
			var drops := _burst(top, Color(0.55, 0.78, 1.0), 30)
			drops.gravity = Vector3(0, -4, 0)
		"read":
			_sound(&"page", middle)
			walk.tell(QUOTES[randi() % QUOTES.size()])
		"workout":
			_sound(&"effort", middle)
			_hits(node, [0.0, 0.55, 1.1])
			walk.tell("Feel the burn.")
		"cat":
			_sound(&"meow", middle)
			_burst(top, Color(1.0, 0.45, 0.6))
			walk.tell("Purr.")
		"dog":
			_sound(&"woof", middle)
			_burst(top, Color(1.0, 0.45, 0.6))
			_bounce(node, 0.08)
		"stargaze":
			_sound(&"twinkle", middle)
			walk.stargaze()
		"honk":
			_sound(&"honk", middle)
			_bounce(node, 0.06)
		"bell":
			_sound(&"bike", middle)
			_wobble(node, 0.05, 4)
		"admire":
			_sound(&"twinkle", middle)
			_burst(top, Color(1.0, 0.9, 0.5))
			walk.tell(COMPLIMENTS[randi() % COMPLIMENTS.size()])
		"pool":
			walk.open_modal(PoolGame.new(), func(game: PoolGame) -> void:
					game.won.connect(walk.win_pool))
		"mailbox":
			_sound(&"mail", middle)
			_wobble(node, 0.08, 4)
			walk.check_mail(top)


## A spray of bits, for the mailbox and other rewards.
func celebrate(at: Vector3) -> void:
	for color: Color in [Color(1.0, 0.82, 0.25), Color(0.4, 0.75, 1.0), Color(1.0, 0.5, 0.65)]:
		_burst(at, color, 24)


## Stops everything and puts every model and lamp back as it was.
func reset() -> void:
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	for id in _running.keys():
		_stop(id)
	for node in _moved:
		if is_instance_valid(node):
			node.transform = _moved[node]
	_moved.clear()
	for lamp in _lamps:
		if is_instance_valid(lamp):
			lamp.visible = _lamps[lamp]
	_lamps.clear()
	for extra in _extras:
		if is_instance_valid(extra):
			extra.queue_free()
	_extras.clear()


func _play_song(index: int, id: int, node: Node3D, top: Vector3) -> void:
	_stop(id)
	if index < 0:
		return
	var music := walk.add_sound(Songs.stream(index), top, false)
	var notes := _particles(top, Color(0.25, 0.3, 0.45), 0.04, 14, 1.6, 0.4, 0.45, false)
	_extras.append(music)
	_running[id] = {"nodes": [music, notes], "tween": _pulse(node, 0.012, 0.35)}
	# When the tune ends, the notes stop with it.
	music.finished.connect(func() -> void: _stop(id))


# True if something was running on the object and is now off.
func _stop(id: int) -> bool:
	if not _running.has(id):
		return false
	var entry: Dictionary = _running[id]
	_running.erase(id)
	if entry.has("tween"):
		(entry.tween as Tween).kill()
	for thing: Variant in entry.nodes:
		if is_instance_valid(thing):
			(thing as Node).queue_free()
	var node := walk.things.node_of(id)
	if node != null and _moved.has(node):
		node.transform = _moved[node]
	return true


func _found_in(item: ItemDef) -> String:
	if String(item.id).contains("fridge"):
		return ["Cold leftovers. Tempting.", "One lonely pickle.", "Fully stocked. Nice."].pick_random()
	return ["Neatly folded. Suspiciously neat.", "A single odd sock.", "Old photos and a spare key.",
			"Nothing but dust."].pick_random()


func _sound(sound: StringName, at: Vector3, looping := false) -> AudioStreamPlayer3D:
	var player := walk.add_sound(Sfx.stream(sound), at, looping)
	_extras.append(player)
	if not looping:
		player.finished.connect(player.queue_free)
	return player


func _rest(node: Node3D) -> Transform3D:
	if not _moved.has(node):
		_moved[node] = node.transform
	return _moved[node]


func _keep(tween: Tween) -> Tween:
	_tweens.append(tween)
	return tween


## A squash and spring.
func _bounce(node: Node3D, amount: float) -> void:
	var rest := _rest(node)
	var tween := _keep(create_tween())
	tween.tween_method(func(t: float) -> void:
			var s := sin(t * PI * 3.0) * (1.0 - t) * amount
			node.transform = Transform3D(rest.basis.scaled_local(Vector3(1.0 - s, 1.0 + s, 1.0 - s)),
					rest.origin + Vector3.UP * maxf(s, 0.0) * 0.5), 0.0, 1.0, 0.6)


## Tipping back and forth, dying away.
func _wobble(node: Node3D, angle: float, swings: int, seconds_each := 0.18) -> void:
	var rest := _rest(node)
	var tween := _keep(create_tween())
	tween.tween_method(func(t: float) -> void:
			var lean := sin(t * PI * swings) * (1.0 - t) * angle
			node.transform = Transform3D(rest.basis.rotated(rest.basis.x.normalized(), lean),
					rest.origin), 0.0, 1.0, seconds_each * swings)


func _shake(node: Node3D, seconds: float) -> void:
	var rest := _rest(node)
	var tween := _keep(create_tween())
	tween.tween_method(func(t: float) -> void:
			var push := Vector3(sin(t * 190.0), 0.0, cos(t * 150.0)) * 0.012
			node.transform = Transform3D(rest.basis, rest.origin + (push if t < seconds else Vector3.ZERO)),
			0.0, seconds, seconds)


func _hits(node: Node3D, times: Array) -> void:
	var tween := _keep(create_tween())
	var last := 0.0
	for time: float in times:
		if time > last:
			tween.tween_interval(time - last)
		tween.tween_callback(_bounce.bind(node, 0.07))
		last = time


func _pulse(node: Node3D, amount: float, seconds: float) -> Tween:
	var rest := _rest(node)
	var tween := create_tween().set_loops()
	tween.tween_property(node, ^"transform", Transform3D(
			rest.basis.scaled_local(Vector3.ONE * (1.0 + amount)), rest.origin), seconds / 2.0)
	tween.tween_property(node, ^"transform", rest, seconds / 2.0)
	return tween


func _particles(at: Vector3, color: Color, size: float, amount: int, life: float, speed: float,
		spread: float, glowing: bool) -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glowing:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.1))
	var made := CPUParticles3D.new()
	made.mesh = ball
	made.amount = amount
	made.lifetime = life
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	made.emission_sphere_radius = spread
	made.direction = Vector3.UP
	made.spread = 20.0
	made.initial_velocity_min = speed * 0.6
	made.initial_velocity_max = speed
	made.gravity = Vector3.ZERO
	made.scale_amount_curve = shrink
	made.position = at
	add_child(made)
	_extras.append(made)
	return made


func _burst(at: Vector3, color: Color, amount := 18) -> CPUParticles3D:
	var made := _particles(at, color, 0.025, amount, 0.9, 1.2, 0.12, false)
	made.one_shot = true
	made.explosiveness = 1.0
	made.spread = 70.0
	made.gravity = Vector3(0, -2, 0)
	made.finished.connect(made.queue_free)
	return made


func _glow(at: Vector3, color: Color, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 3.0
	lamp.position = at
	add_child(lamp)
	_extras.append(lamp)
	return lamp


func _screen(at: Transform3D, item: ItemDef) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(item.size.x * 0.86, item.size.y * (0.82 if item.id == &"wall_tv" else 0.66))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = SCREEN_HUES[0]
	var screen := MeshInstance3D.new()
	screen.mesh = quad
	screen.material_override = material
	var high := item.size.y * (0.5 if item.id == &"wall_tv" else 0.6)
	screen.transform = at * Transform3D(Basis(), Vector3(0.0, high, item.size.z / 2.0 + 0.008))
	add_child(screen)
	_extras.append(screen)
	return screen


func _note(at: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 12
	label.pixel_size = 0.003
	label.position = at + Vector3.UP * 0.1
	add_child(label)
	_extras.append(label)
	var tween := label.create_tween()
	tween.tween_property(label, ^"position:y", label.position.y + 0.25, 0.7)
	tween.tween_callback(label.queue_free)
