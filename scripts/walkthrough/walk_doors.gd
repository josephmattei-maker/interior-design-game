# The doors of the walkthrough. While you walk, each door of the house is swapped for a frame and a
# moving leaf, so it can swing, slide or roll up. Doors start closed and stay open until closed again.
class_name WalkDoors
extends Node3D

## An opened or closed door moved.
signal door_moved(id: int, open: bool)

enum Motion { SWING, SLIDE, ROLL }

const FOLDER := "res://assets/models/doors/%s.glb"
## Every door that can open. `leaves` lists where each leaf turns (hinge x, from the middle of the
## door) and whether it is the mirror image of the model. The hinge numbers come from
## assets/blender/make_door_parts.py. `frame` is false for gates that are only a leaf.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"door": {"motion": Motion.SWING, "leaves": [[-0.53, false]]},
	&"glass_door": {"motion": Motion.SWING, "leaves": [[-0.54, false]]},
	&"double_door": {"motion": Motion.SWING, "leaves": [[-0.93, false], [0.93, true]]},
	&"french_door": {"motion": Motion.SWING, "leaves": [[-0.93, false], [0.93, true]]},
	&"fence_gate": {"motion": Motion.SWING, "leaves": [[-0.6, false]], "frame": false},
	&"garage_door": {"motion": Motion.ROLL, "leaves": [[0.0, false]]},
	&"sliding_door": {"motion": Motion.SLIDE, "leaves": [[0.0, false]]},
}

@export var data: HouseData
@export var things: ObjectView
@export_group("Motion")
## How far a swinging leaf opens, in degrees.
@export var swing_degrees: float = 100.0
## How far a sliding leaf travels, in meters (it slides sideways over the fixed pane).
@export var slide_meters: float = 1.1
## A rolled up garage door shrinks to this fraction of its height.
@export var roll_fraction: float = 0.08
@export var open_seconds: float = 0.6
@export var close_seconds: float = 0.5

## Doors that are open, by object id. Read by the collision code.
var open: Dictionary[int, bool] = {}

# One entry per door: {root, leaves, motion, height, progress, item, sign, tween, mirrors}.
var _rigs: Dictionary[int, Dictionary] = {}
# The models the editor draws, which are hidden while the door parts stand in for them.
var _hidden: Array[MeshInstance3D] = []
var _scenes: Dictionary[String, PackedScene] = {}
var _player := AudioStreamPlayer3D.new()
var _open_sound := Sfx.stream(&"door_open")
var _shut_sound := Sfx.stream(&"door_close")


func _ready() -> void:
	_player.bus = &"Effects"
	_player.max_distance = 25.0
	add_child(_player)


## True if this object is a door that can open.
func is_door(id: int) -> bool:
	return _rigs.has(id)


## The name of a door for the prompt, such as "garage door".
func name_of(id: int) -> String:
	return Catalog.get_item(_rigs[id].item).display_name.to_lower()


## Swaps every door of the house for moving parts, all closed.
func build() -> void:
	clear()
	for floor_index in HouseData.MAX_FLOORS:
		for object: PlacedObject in data.get_floor(floor_index).objects.values():
			if KINDS.has(object.item_id) and things.node_of(object.id) != null:
				_build_rig(object, floor_index)


## Puts the editor's door models back and forgets every door.
func clear() -> void:
	for mesh in _hidden:
		if is_instance_valid(mesh):
			mesh.visible = true
	_hidden.clear()
	for rig: Dictionary in _rigs.values():
		(rig.root as Node3D).queue_free()
	_rigs.clear()
	open.clear()


## The other half of a paired door, or 0.
func partner(id: int) -> int:
	return _rigs[id].partner if _rigs.has(id) else 0


## Opens a closed door or closes an open one, and its paired door with it. `from` is where the walker stands, so the door
## swings away from them.
func toggle(id: int, from: Vector3) -> void:
	var opening: bool = not open.get(id, false)
	var other := partner(id)
	_swing(id, from, opening)
	if _rigs.has(other):
		_swing(other, from, opening)


func _swing(id: int, from: Vector3, opening: bool) -> void:
	var rig := _rigs[id]
	if opening:
		var local: Vector3 = (rig.root as Node3D).to_local(from)
		rig.sign = 1.0 if local.z > 0.0 else -1.0
	open[id] = opening
	_player.global_position = (rig.root as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
	_player.stream = _open_sound if opening else _shut_sound
	_player.volume_db = Sfx.VOLUME_DB[&"door_open" if opening else &"door_close"]
	_player.play()
	if rig.tween != null:
		(rig.tween as Tween).kill()
	var tween := create_tween()
	rig.tween = tween
	tween.tween_method(_set_progress.bind(id), rig.progress, 1.0 if opening else 0.0,
			open_seconds if opening else close_seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	door_moved.emit(id, opening)


func _build_rig(object: PlacedObject, floor_index: int) -> void:
	var kind: Dictionary = KINDS[object.item_id]
	var item := Catalog.get_item(object.item_id)
	var original := things.node_of(object.id)
	var root := Node3D.new()
	add_child(root)
	root.global_transform = original.global_transform
	var objects := data.get_floor(floor_index).objects
	var other: int = DoorPairs.of(objects).get(object.id, 0)
	var flipped := object.mirrored
	# A paired leaf is longer, since it reaches across where the jamb was.
	var long := 1.0
	if other != 0:
		flipped = DoorPairs.mirrored(object, objects[other])
		var jamb := DoorPairs.JAMBS[object.item_id]
		long = (item.size.x - jamb) / (item.size.x - jamb * 2.0)
	if kind.get("frame", true):
		var frame := _part("%s_frame" % object.item_id)
		if other != 0:
			DoorPairs.shape(frame, object.item_id, true)
		Mirroring.apply(frame, flipped)
		root.add_child(frame)
	var leaves: Array[Node3D] = []
	var mirrors: Array[bool] = []
	for leaf_data: Array in kind.leaves:
		var leaf := _part("%s_leaf" % object.item_id)
		leaf.position.x = -leaf_data[0] if flipped else leaf_data[0]
		mirrors.append(leaf_data[1] != flipped)
		leaf.scale.x = long
		if object.tint.a > 0.0:
			Tinting.apply(leaf, object.tint)
		Mirroring.apply(leaf, mirrors.back())
		root.add_child(leaf)
		leaves.append(leaf)
	for mesh: MeshInstance3D in original.find_children("*", "MeshInstance3D", true, false):
		if mesh.visible:
			mesh.visible = false
			_hidden.append(mesh)
	_rigs[object.id] = {"root": root, "leaves": leaves, "motion": kind.motion,
			"height": item.size.y, "progress": 0.0, "item": object.item_id, "sign": 1.0, "tween": null,
			"mirrors": mirrors, "partner": other}


func _part(file: String) -> Node3D:
	var path := FOLDER % file
	if not _scenes.has(path):
		_scenes[path] = load(path)
	var part: Node3D = _scenes[path].instantiate()
	Surfaces.dress(part)
	return part


func _set_progress(progress: float, id: int) -> void:
	if not _rigs.has(id):
		return
	var rig := _rigs[id]
	rig.progress = progress
	var leaves: Array = rig.leaves
	for i in leaves.size():
		var leaf: Node3D = leaves[i]
		match rig.motion:
			Motion.SWING:
				# A mirrored leaf is hinged on the other side, so it turns the other way.
				var turn := -1.0 if rig.mirrors[i] else 1.0
				leaf.rotation.y = deg_to_rad(swing_degrees) * progress * rig.sign * turn
			Motion.SLIDE:
				leaf.position.x = slide_meters * progress * (1.0 if rig.mirrors[i] else -1.0)
			Motion.ROLL:
				# Rolls up into the top of the opening, so the bottom edge rises.
				var squash := lerpf(1.0, roll_fraction, progress)
				leaf.scale.y = squash
				leaf.position.y = rig.height * (1.0 - squash)
