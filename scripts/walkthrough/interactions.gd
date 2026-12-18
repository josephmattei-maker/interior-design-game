# Everything that can be used while walking: what each thing is, what E or a click does to it, the
# movement, particles and sound that go with it, and putting it all back when the walk ends.
class_name WalkInteractions
extends Node3D

## Item id to what it does. Only a few things can be used; lamps count through their light.
const KINDS: Dictionary[String, Array] = {
	"fire": ["fireplace", "fire_pit"],
	"piano": ["grand_piano", "upright_piano"],
	"pool": ["pool_table"],
	"mailbox": ["mailbox"],
}
const VERBS: Dictionary[String, String] = {
	"light": "switch", "fire": "light or put out", "piano": "play", "pool": "play on",
	"mailbox": "check",
}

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
	match kind_of(item):
		"light":
			_sound(&"switch", middle)
			_bounce(node, 0.05)
			for lamp: Light3D in node.find_children("*", "Light3D", true, false):
				if not _lamps.has(lamp):
					_lamps[lamp] = lamp.visible
				lamp.visible = not lamp.visible
				_note(top, "on" if lamp.visible else "off")
		"fire":
			if not _stop(id):
				var flames := _particles(at.origin + Vector3.UP * minf(item.size.y * 0.35, 0.5)
						+ at.basis.z * 0.1, Color(1.0, 0.55, 0.12), 0.045, 40, 1.0, 0.8, 0.2, true)
				var glow := _glow(flames.position + Vector3.UP * 0.2, Color(1.0, 0.5, 0.2), 2.0)
				_running[id] = {"nodes": [flames, glow, _sound(&"fire", middle, true)]}
		"piano":
			walk.open_modal(PianoMenu.new(), func(menu: PianoMenu) -> void:
					menu.chosen.connect(_play_song.bind(id, node, top)))
		"pool":
			walk.open_modal(PoolGame.new(), func(game: PoolGame) -> void:
					game.won.connect(walk.win_pool))
		"mailbox":
			_sound(&"mailbox", middle)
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
