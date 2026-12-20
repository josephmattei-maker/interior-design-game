# A person: Joseph's white model on its skeleton. Poses are turns about the person's own axes
# (x to their left, y up, z ahead), so they read the same for every bone. Standing and walking
# are clips made here and blended by an AnimationTree; riding is posed by Rider.
class_name Person
extends Node3D

const MODEL := preload("res://assets/models/people/person.glb")
## Meters a second the walking clip covers.
const STRIDE_SPEED := 1.15
const CYCLE := 1.15

var skeleton: Skeleton3D
var meshes: Dictionary[String, MeshInstance3D] = {}
var _tree := AnimationTree.new()


func _init(shape: PersonShape = null) -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		# Posed limbs reach outside the standing shape.
		part.extra_cull_margin = 1.0
		meshes[String(part.name)] = part
	(shape if shape else PersonShape.new()).apply(model)


## The pose rotation that turns a bone by `turn`, given about the person's axes, from where its
## parent carries it.
func turned(bone: int, turn: Basis) -> Quaternion:
	var rest := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
	return (skeleton.get_bone_rest(bone).basis.orthonormalized()
			* (rest.inverse() * turn * rest)).get_rotation_quaternion()


## Closes both hands round a bar, or opens them. 0 is flat and 1 is a full grip.
func curl_fingers(grip: float) -> void:
	for side: String in ["L", "R"]:
		var s := 1.0 if side == "L" else -1.0
		for finger: String in ["index", "middle", "ring", "little"]:
			for joint: String in ["bot", "mid", "top"]:
				var bone := skeleton.find_bone("%s_finger_%s_%s" % [finger, joint, side])
				skeleton.set_bone_pose_rotation(bone, turned(bone, Basis(Vector3.BACK, -s * 0.9 * grip)))


## Plays idle and walk; walking(0) stands and walking(1) walks.
func animate() -> void:
	var player := AnimationPlayer.new()
	skeleton.get_parent().get_parent().add_child(player)
	var library := AnimationLibrary.new()
	library.add_animation(&"idle", _clip(false))
	library.add_animation(&"walk", _clip(true))
	player.add_animation_library(&"", library)
	var root := AnimationNodeBlendTree.new()
	for clip: String in ["idle", "walk"]:
		var node := AnimationNodeAnimation.new()
		node.animation = clip
		root.add_node(clip, node)
	root.add_node(&"walking", AnimationNodeBlend2.new())
	root.connect_node(&"walking", 0, &"idle")
	root.connect_node(&"walking", 1, &"walk")
	root.connect_node(&"output", 0, &"walking")
	_tree.tree_root = root
	player.get_parent().add_child(_tree)
	_tree.anim_player = _tree.get_path_to(player)


func walking(amount: float, seconds := 0.0) -> void:
	_tree.set(&"parameters/walking/blend_amount", amount)
	if _tree.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		_tree.advance(seconds)


## For someone far off: no shadow, and the clip only moves on when walking() is called.
func cheap(on: bool) -> void:
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on \
			else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for part: MeshInstance3D in meshes.values():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# Arms down from the T the model is made in, then whatever the clip does.
func _clip(walk: bool) -> Animation:
	var clip := Animation.new()
	clip.length = CYCLE if walk else 3.2
	clip.loop_mode = Animation.LOOP_LINEAR
	var steps := 16
	var model := skeleton.get_parent().get_parent()
	var tracks: Dictionary[int, int] = {}
	for i in steps + 1:
		var time := clip.length * i / steps
		var turn := TAU * i / steps
		var breath := sin(turn)
		var turns := {"chest": Basis(Vector3.RIGHT, 0.012 * breath)}
		for side: String in ["L", "R"]:
			var s := 1.0 if side == "L" else -1.0
			var step := sin(turn) * s if walk else 0.0
			# The knee bends while its leg swings forward.
			var lift := maxf(cos(turn) * s, 0.0) if walk else 0.0
			turns["upper_arm_" + side] = Basis(Vector3.RIGHT, 0.42 * step) \
					* Basis(Vector3.BACK, -s * (1.38 + 0.01 * breath))
			turns["forearm_" + side] = Basis(Vector3.UP, -s * (0.15 + (0.25 * maxf(-step, 0.0))))
			turns["thigh_" + side] = Basis(Vector3.RIGHT, -0.46 * step)
			turns["shin_" + side] = Basis(Vector3.RIGHT, 0.9 * lift + (0.08 if walk else 0.0))
			turns["foot_" + side] = Basis(Vector3.RIGHT, -0.2 * lift + 0.2 * step)
		for bone_name: String in turns:
			var bone := skeleton.find_bone(bone_name)
			if not tracks.has(bone):
				tracks[bone] = clip.add_track(Animation.TYPE_ROTATION_3D)
				clip.track_set_path(tracks[bone],
						"%s:%s" % [model.get_path_to(skeleton), bone_name])
			clip.rotation_track_insert_key(tracks[bone], time, turned(bone, turns[bone_name]))
	return clip
