# Shows the objects of a HouseData as 3D models: drops new ones into place, turns moved ones,
# hides wall items along with their wall, lights the lamps and outlines what is selected.
class_name ObjectView
extends Node3D

## Items whose light comes from real fire.
const FIRES: Array[StringName] = [&"fireplace", &"fire_pit", &"candles", &"cake"]
## Render layer of models that give light, so a lamp does not throw shadows of its own shade.
const LAMP_LAYER := 2

## A new object has finished falling into place.
signal object_dropped(item: ItemDef, at: Vector3)

@export var data: HouseData
@export var house: HouseView
## Where things on the roof stand. Without one they stand at the top of the walls.
@export var roof: HouseRoof
## A new object is set down from this far up.
@export var drop_height: float = 0.04
@export var drop_seconds: float = 0.12
@export var turn_seconds: float = 0.12
## Seconds between drops when many things arrive at once, so they ripple in.
@export var ripple_seconds: float = 0.025
## Most lamps that give real light at once, to keep the frame rate up.
@export var light_limit: int = 24
@export var light_range: float = 5.0
## Lamp shadows cost the most, so only the first few lamps cast them.
@export var shadow_limit: int = 4
@export var highlight_color := Color(0.35, 0.65, 1.0, 0.45)

var _nodes: Dictionary[int, Node3D] = {}
var _highlight := StandardMaterial3D.new()
var _selected: Array[int] = []
var _lights := 0
# How much the time of day brightens the lamps.
var _lamp_strength := 1.0
var _fires: Array[OmniLight3D] = []


func _ready() -> void:
	_highlight.albedo_color = highlight_color
	_highlight.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	data.objects_changed.connect(_on_objects_changed)
	house.walls_rebuilt.connect(_update_visibility)
	house.floors_shown.connect(_update_visibility)
	if roof != null:
		roof.rebuilt.connect(_stand_on_roof)
		# After the roof itself has been shown or hidden.
		house.exterior_changed.connect(func(_on: bool) -> void: _update_visibility(), CONNECT_DEFERRED)
	house.heights_changed.connect(func() -> void:
			for floor_index in HouseData.MAX_FLOORS:
				var ids: Array[int] = []
				ids.assign(data.get_floor(floor_index).objects.keys())
				_on_objects_changed(floor_index, ids))


## Where an object's model belongs.
func transform_of(object: PlacedObject, floor_index: int) -> Transform3D:
	var at := Vector3(object.position.x, house.floor_top(floor_index) + object.height,
			object.position.y)
	# Out on the lawn there is no floor to stand on.
	var on_floor := data.get_floor(floor_index).tiles.has(HouseSpace.cell_at(object.position))
	if not on_floor and object.side == 0 and object.parent_id == 0:
		at.y -= house.floor_top(floor_index)
	# Ceiling things hang from the ceiling as it is now, also in houses saved with lower walls.
	var item := Catalog.get_item(object.item_id)
	if item.placement_type == ItemDef.PlacementType.CEILING:
		at.y = house.floor_top(floor_index) + house.wall_height(floor_index) - house.look.cap_height \
				- item.size.y
	elif object.on_roof:
		at.y = _roof_under(object, floor_index) + object.height
	elif object.side == 0:
		at.y += WalkShapes.deck_under(data.get_floor(floor_index).objects, object)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(object.rotation)), at)


# The height of the roof a thing stands on; a prop takes that of the thing under it.
func _roof_under(object: PlacedObject, floor_index: int) -> float:
	var parent: PlacedObject = data.get_floor(floor_index).objects.get(object.parent_id)
	var under := 0.0
	if roof != null:
		under = roof.height_under(object.position if parent == null else parent.position)
	return under if under > 0.0 else house.floor_top(floor_index) + house.wall_height(floor_index)


func _stand_on_roof() -> void:
	for floor_index in HouseData.MAX_FLOORS:
		for object: PlacedObject in data.get_floor(floor_index).objects.values():
			if object.on_roof and _nodes.has(object.id):
				_nodes[object.id].position.y = transform_of(object, floor_index).origin.y


## The object a ray hits first, or 0. Flat things only count if nothing stands on them.
func pick(floor_index: int, origin: Vector3, direction: Vector3) -> int:
	var best := 0
	var best_distance := INF
	for object: PlacedObject in data.get_floor(floor_index).objects.values():
		if not _nodes.has(object.id) or not _nodes[object.id].visible:
			continue
		var item := Catalog.get_item(object.item_id)
		var into := transform_of(object, floor_index).affine_inverse()
		var start := into * origin
		var size := item.size.max(Vector3(0.12, 0.05, 0.12))
		var box := AABB(Vector3(-size.x / 2.0, 0.0, -size.z / 2.0), size)
		var along := into.basis * direction
		var hit: Variant = box.intersects_ray(start, along)
		if hit == null:
			continue
		# A pergola or a table is mostly air, so the ray has to meet the thing itself.
		if item.placement_type == ItemDef.PlacementType.FLOOR and not item.stairs and not item.flat:
			hit = _meets(item, object, box.grow(0.05), start, along)
			if hit == null:
				continue
		var distance := start.distance_to(hit) + (100.0 if item.flat else 0.0)
		if distance < best_distance:
			best = object.id
			best_distance = distance
	return best


# Where a ray, in model space, first enters a filled part of the model, or null.
func _meets(item: ItemDef, object: PlacedObject, box: AABB, start: Vector3,
		along: Vector3) -> Variant:
	var field := WalkShapes.of(item)
	var point: Vector3 = start if box.has_point(start) else box.intersects_ray(start, along)
	var step := along.normalized() * WalkShapes.CELL / 2.0
	while box.has_point(point + step):
		point += step
		var x := -point.x if object.mirrored else point.x
		if point.y >= 0.0 and field.at(Vector2(x, point.z)) & (1 << WalkShapes.slice(point.y)) != 0:
			return point
	return null


## The colour an object has before it is dyed, for the eyedropper.
func base_color(id: int) -> Color:
	return Tinting.base_color(_nodes[id]) if _nodes.has(id) else Color.WHITE


## Lamps shine harder in the dark.
func set_lamp_strength(strength: float) -> void:
	_lamp_strength = strength
	for node: Node3D in _nodes.values():
		for lamp: OmniLight3D in node.find_children("*", "OmniLight3D", true, false):
			lamp.light_energy = float(lamp.get_meta(&"energy")) * strength


## Lamps with a flame burning in them waver.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for lamp in _fires:
		var phase := now * 11.0 + lamp.position.y * 7.0 + lamp.get_instance_id() % 97
		lamp.light_energy = float(lamp.get_meta(&"energy")) * _lamp_strength \
				* (1.0 + 0.11 * sin(phase) * sin(phase * 0.37) + 0.06 * sin(phase * 2.3))


func node_of(id: int) -> Node3D:
	return _nodes.get(id)


func highlight(ids: Array[int]) -> void:
	for id in _selected:
		if _nodes.has(id) and not ids.has(id):
			_overlay(_nodes[id], null)
	_selected = ids.duplicate()
	for id in _selected:
		if _nodes.has(id):
			_overlay(_nodes[id], _highlight)


func _overlay(node: Node, material: Material) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = material


func _on_objects_changed(floor_index: int, ids: Array[int]) -> void:
	var objects := data.get_floor(floor_index).objects
	var delay := 0.0
	for id in ids:
		if not objects.has(id):
			if _nodes.has(id):
				_remove(id)
			continue
		var object := objects[id]
		var target := transform_of(object, floor_index)
		if _nodes.has(id):
			var node := _nodes[id]
			node.position = target.origin
			fit_stairs(node, Catalog.get_item(object.item_id), floor_index)
			if node.get_meta(&"tint") != object.tint:
				Tinting.apply(node, object.tint)
				node.set_meta(&"tint", object.tint)
			var turn := angle_difference(node.rotation.y, deg_to_rad(object.rotation))
			create_tween().tween_property(node, ^"rotation:y", node.rotation.y + turn, turn_seconds)
		else:
			_add(object, floor_index, target, delay)
			delay += ripple_seconds
	# A deck that came, went or moved lifts or drops whatever stands where it is.
	for id: int in objects:
		if _nodes.has(id) and not ids.has(id):
			_nodes[id].position.y = transform_of(objects[id], floor_index).origin.y
	_update_flips(floor_index)
	_update_visibility()


## Mirrors what is flipped, and gives doors that stand side by side their paired shape.
func _update_flips(floor_index: int) -> void:
	var objects := data.get_floor(floor_index).objects
	var pairs := DoorPairs.of(objects)
	for object: PlacedObject in objects.values():
		if not _nodes.has(object.id):
			continue
		var node := _nodes[object.id]
		var flipped := object.mirrored
		var paired := pairs.has(object.id)
		if paired:
			flipped = DoorPairs.mirrored(object, objects[pairs[object.id]])
		if DoorPairs.JAMBS.has(object.item_id):
			# The paired shape is cut from the unflipped model.
			Mirroring.apply(node, false)
			DoorPairs.shape(node, object.item_id, paired)
		Mirroring.apply(node, flipped)


## Stretches stairs to the height of the story they climb, so they meet the floor above even when
## the walls are made taller or lower.
func fit_stairs(node: Node3D, item: ItemDef, floor_index: int) -> void:
	if not item.stairs:
		return
	var want := (house.wall_height(floor_index) + house.look.floor_thickness) / Stairs.MODEL_RISE
	var had: float = node.get_meta(&"fit", 1.0)
	if is_equal_approx(want, had):
		return
	var change := Basis.from_scale(Vector3(1.0, want / had, 1.0))
	for child in node.get_children():
		if child is Node3D:
			child.transform = Transform3D(change, Vector3.ZERO) * (child as Node3D).transform
	node.set_meta(&"fit", want)


func _add(object: PlacedObject, floor_index: int, target: Transform3D, delay: float) -> void:
	var item := Catalog.get_item(object.item_id)
	var node := item.instance(object.position)
	Surfaces.dress(node)
	if object.tint.a > 0.0:
		Tinting.apply(node, object.tint)
	node.set_meta(&"tint", object.tint)
	node.transform = target
	node.set_meta(&"floor", floor_index)
	fit_stairs(node, item, floor_index)
	add_child(node)
	_nodes[object.id] = node
	if item.light_energy > 0.0 and _lights < light_limit:
		var lamp := OmniLight3D.new()
		lamp.light_color = item.light_color
		lamp.light_energy = item.light_energy * _lamp_strength
		lamp.set_meta(&"energy", item.light_energy)
		lamp.omni_range = light_range
		# Dim lamps do not use up a place among the lamps with shadows.
		lamp.shadow_enabled = item.light_energy >= 1.5 and _shadowed() < shadow_limit
		lamp.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
		# The model itself blocks none of it, or the shade cuts the light into two hard beams.
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = 1 << (LAMP_LAYER - 1)
		lamp.shadow_caster_mask = ~(1 << (LAMP_LAYER - 1))
		lamp.position = item.light_offset
		node.add_child(lamp)
		_lights += 1
		if FIRES.has(item.id):
			_fires.append(lamp)
	# Set down gently. The data was in place from the start.
	node.position.y += drop_height
	# A waiting object is not shown until its turn comes.
	node.visible = delay == 0.0
	var tween := node.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(node.show)
	tween.tween_property(node, ^"position:y", target.origin.y, drop_seconds) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(object_dropped.emit.bind(item, target.origin))


func _shadowed() -> int:
	var count := 0
	for node: Node3D in _nodes.values():
		for lamp: OmniLight3D in node.find_children("*", "OmniLight3D", true, false):
			count += int(lamp.shadow_enabled)
	return count


func _remove(id: int) -> void:
	var node := _nodes[id]
	for lamp: OmniLight3D in node.find_children("*", "OmniLight3D", true, false):
		_lights -= 1
		_fires.erase(lamp)
	_nodes.erase(id)
	node.queue_free()


## Things hide with their story, and wall items with a wall that is cut below them.
func _update_visibility() -> void:
	for id in _nodes:
		var node := _nodes[id]
		var floor_index: int = node.get_meta(&"floor")
		var object: PlacedObject = data.get_floor(floor_index).objects.get(id)
		if object == null:
			continue
		if object.side == 0 or not house.is_floor_shown(floor_index):
			node.visible = house.is_floor_shown(floor_index) \
					and (not object.on_roof or roof == null or roof.visible)
			continue
		var item := Catalog.get_item(object.item_id)
		# Doors and windows stay, whatever the wall around them is cut to.
		node.visible = item.placement_type == ItemDef.PlacementType.IN_WALL \
				or house.height_of(floor_index, object.edge) >= item.mount_height + item.size.y - 0.01
