# Everything that can be used while walking: what each thing is, what E or a click does to it, the
# sound and fire that go with it, and putting it all back when the walk ends.
class_name WalkInteractions
extends Node3D

## Item id to what it does. Only a few things can be used; lamps count through their light.
const KINDS: Dictionary[String, Array] = {
	"fire": ["fireplace", "fire_pit"],
	"music": ["record_player", "speaker"],
	"pool": ["pool_table"],
	"mailbox": ["mailbox"],
}
const VERBS: Dictionary[String, String] = {
	"light": "switch", "fire": "light or put out", "music": "play music on", "pool": "play on",
	"mailbox": "check",
}

@export var reach: float = 2.4

var walk: Walkthrough

# Which record is on at each music player.
var _playing: Dictionary[int, int] = {}

var _kind_of: Dictionary[String, String] = {}
# Object id to the nodes running on it now.
var _running: Dictionary[int, Array] = {}
var _lamps: Dictionary[Light3D, bool] = {}
# Fire models to the looks changed on them: {surface index: what it had before}.
var _dressed: Dictionary[MeshInstance3D, Dictionary] = {}
var _extras: Array[Node] = []
var _fire_lights: Array[OmniLight3D] = []
var _flicker := 0.0


func _init() -> void:
	for kind in KINDS:
		for id: String in KINDS[kind]:
			_kind_of[id] = kind


## What using this item does, or "" for nothing.
func kind_of(item: ItemDef) -> String:
	var kind: String = _kind_of.get(String(item.id), "")
	if kind == "music" and Records.ALL.is_empty():
		return ""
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
	match kind_of(item):
		"light":
			_sound(&"switch", middle)
			for lamp: Light3D in node.find_children("*", "Light3D", true, false):
				if not _lamps.has(lamp):
					_lamps[lamp] = lamp.visible
				lamp.visible = not lamp.visible
		"fire":
			if _stop(id):
				_burning(id, false)
			else:
				_burning(id, true)
				var low := at.origin + Vector3.UP * minf(item.size.y * 0.3, 0.42) + at.basis.z * 0.1
				var wide := minf(item.size.x * 0.18, 0.24)
				var glow := _glow(low + Vector3.UP * 0.35, Color(1.0, 0.5, 0.18), 1.0)
				_fire_lights.append(glow)
				_running[id] = [_flames(low, wide), _embers(low, wide), glow,
						_sound(&"fire", middle, true)]
		"music":
			walk.open_modal(MusicMenu.new(), func(menu: MusicMenu) -> void:
					menu.playing = _playing.get(id, -1)
					menu.chosen.connect(_play_record.bind(id, middle)))
		"pool":
			walk.open_modal(PoolGame.new(), func(game: PoolGame) -> void:
					game.won.connect(walk.win_pool))
		"mailbox":
			walk.check_mail(top)


## Fires start the walk cold: bare logs until they are lit.
func begin() -> void:
	for floor_index in HouseData.MAX_FLOORS:
		for object: PlacedObject in walk.data.get_floor(floor_index).objects.values():
			if kind_of(Catalog.get_item(object.item_id)) == "fire":
				_burning(object.id, false)


## Stops everything and puts every lamp back as it was.
func reset() -> void:
	for id in _running.keys():
		_stop(id)
	for lamp in _lamps:
		if is_instance_valid(lamp):
			lamp.visible = _lamps[lamp]
	_lamps.clear()
	for mesh in _dressed:
		if is_instance_valid(mesh):
			for surface: int in _dressed[mesh]:
				mesh.set_surface_override_material(surface, _dressed[mesh][surface])
	_dressed.clear()
	for extra in _extras:
		if is_instance_valid(extra):
			extra.queue_free()
	_extras.clear()


func _process(delta: float) -> void:
	_flicker -= delta
	if _flicker > 0.0:
		return
	_flicker = 0.07
	for lamp in _fire_lights:
		if is_instance_valid(lamp):
			lamp.light_energy = lerpf(lamp.light_energy, randf_range(0.7, 1.4), 0.6)


func _burning(id: int, lit: bool) -> void:
	var node := walk.things.node_of(id)
	if node == null:
		return
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var made := mesh.mesh.surface_get_material(surface)
			if made == null or not made.resource_name in ["flame", "ember"]:
				continue
			if not _dressed.has(mesh):
				_dressed[mesh] = {}
			if not _dressed[mesh].has(surface):
				_dressed[mesh][surface] = mesh.get_surface_override_material(surface)
			var shown := StandardMaterial3D.new()
			if made.resource_name == "flame":
				shown.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				shown.albedo_color = Color(0, 0, 0, 0)
			else:
				shown.albedo_color = Color(0.09, 0.07, 0.06)
				shown.roughness = 1.0
				shown.emission_enabled = lit
				shown.emission = Color(1.0, 0.25, 0.03)
				shown.emission_energy_multiplier = 1.6
			mesh.set_surface_override_material(surface, shown)


# One record at a time in the whole house; -1 takes it off.
func _play_record(index: int, id: int, at: Vector3) -> void:
	for other in _playing.keys():
		_stop(other)
	if index < 0:
		return
	var music := walk.add_sound(Records.stream(index), at, true)
	music.bus = &"Music"
	music.unit_size = 9.0
	_extras.append(music)
	_running[id] = [music]
	_playing[id] = index
	get_tree().call_group(&"soundscape", &"hush", true)


# True if something was running on the object and is now off.
func _stop(id: int) -> bool:
	if not _running.has(id):
		return false
	for thing: Variant in _running[id]:
		if is_instance_valid(thing):
			(thing as Node).queue_free()
	_running.erase(id)
	if _playing.erase(id) and _playing.is_empty() and is_inside_tree():
		get_tree().call_group(&"soundscape", &"hush", false)
	return true


func _sound(sound: StringName, at: Vector3, looping := false) -> AudioStreamPlayer3D:
	var player := walk.add_sound(Sfx.stream(sound), at, looping)
	player.volume_db = Sfx.VOLUME_DB[sound]
	_extras.append(player)
	if not looping:
		player.finished.connect(player.queue_free)
	return player


# Tongues of flame: soft glowing sheets that rise, narrow and turn from yellow to red.
func _flames(at: Vector3, wide: float) -> CPUParticles3D:
	var made := _fire_bits(at, Vector2(0.1, 0.27), 110, 0.75, wide)
	made.gravity = Vector3(0, 0.9, 0)
	made.initial_velocity_min = 0.1
	made.initial_velocity_max = 0.35
	made.spread = 12.0
	made.scale_amount_min = 0.6
	made.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.7))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.15))
	made.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.75, 0.2, 0.0), Color(1.0, 0.68, 0.14, 0.9),
			Color(0.95, 0.3, 0.02, 0.7), Color(0.45, 0.06, 0.0, 0.0)])
	made.color_ramp = fade
	return made


# A few sparks drifting up.
func _embers(at: Vector3, wide: float) -> CPUParticles3D:
	var made := _fire_bits(at, Vector2(0.012, 0.012), 9, 1.4, wide)
	made.gravity = Vector3(0, 0.15, 0)
	made.initial_velocity_min = 0.2
	made.initial_velocity_max = 0.6
	made.spread = 25.0
	made.randomness = 1.0
	made.color = Color(1.0, 0.6, 0.2)
	return made


func _fire_bits(at: Vector3, size: Vector2, amount: int, life: float,
		wide: float) -> CPUParticles3D:
	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 1.0])
	soft.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var dot := GradientTexture2D.new()
	dot.gradient = soft
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = dot
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = material
	var made := CPUParticles3D.new()
	made.mesh = sheet
	made.amount = amount
	made.lifetime = life
	made.preprocess = life
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.emission_box_extents = Vector3(wide, 0.01, 0.05)
	made.direction = Vector3.UP
	made.position = at
	add_child(made)
	_extras.append(made)
	return made


func _glow(at: Vector3, color: Color, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 3.5
	lamp.position = at
	add_child(lamp)
	_extras.append(lamp)
	return lamp
