# The person on a bicycle. The model is skinned to a skeleton and posed here every frame: the
# body leans from the saddle, and two-bone inverse kinematics puts the hands on the grips and
# the feet on the pedals wherever the handlebar and cranks have turned to.
class_name Rider
extends Node3D

const MODEL := preload("res://assets/models/people/rider.glb")
const SHADER := preload("res://assets/shaders/painted_person.gdshader")
## Where the hips sit, on the bicycle's own axes (it faces +z).
const SEAT := Vector3(0.0, 1.02, -0.29)
const FIRST_PERSON_SHIFT := Vector3(0.0, -0.14, -0.08)
# The middle of the curled fingers, from the wrist: along the hand, and out from the palm.
const GRIP_ALONG := 0.075
const GRIP_OUT := 0.032

var skeleton: Skeleton3D
## Wrist to bar, left over after the last pose: how far each hand is off its grip, in meters.
var hand_miss := Vector2.ZERO
## The same for the ankles and their pedals.
var foot_miss := Vector2.ZERO
var _meshes: Dictionary[String, MeshInstance3D] = {}
var _material := ShaderMaterial.new()
var _whole := true


func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_material.shader = SHADER
	_material.set_shader_parameter(&"albedo_map", load("res://assets/textures/rider_albedo.png"))
	_material.set_shader_parameter(&"normal_map", load("res://assets/textures/rider_normal.png"))
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _material
		# Posed limbs reach outside the standing shape.
		part.extra_cull_margin = 1.0
		_meshes[String(part.name)] = part
	_add_hitbox()


## From the saddle only your arms are drawn, though all of you still casts a shadow. The
## shoulders also drop and draw back there, or they would fill the view.
func show_whole(whole: bool) -> void:
	_whole = whole
	var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if whole \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_meshes["body"].cast_shadow = cast
	_meshes["face"].cast_shadow = cast


## grips and pedals are [left, right] points on the bicycle's axes; bar is the way the
## handlebar runs, toward the left.
func pose(grips: Array[Vector3], bar: Vector3, pedals: Array[Vector3]) -> void:
	_bend("hips", 0.35, SEAT if _whole else SEAT + FIRST_PERSON_SHIFT)
	_bend("spine", 0.55)
	_bend("chest", 0.68)
	_bend("neck", 0.3)
	_bend("head", 0.05)
	var forward := bar.cross(Vector3.UP).normalized()
	for i in 2:
		var side := "L" if i == 0 else "R"
		var s := 1.0 if i == 0 else -1.0
		# The hand lies over the bar, knuckles forward and a little down, palm underneath.
		var along := (forward * 0.9 + Vector3.DOWN * 0.45).normalized()
		var palm := (Vector3.DOWN * 0.9 - forward * 0.45).normalized()
		var wrist := grips[i] - along * GRIP_ALONG - palm * GRIP_OUT
		_reach("upper_arm_" + side, "forearm_" + side, "hand_" + side, wrist,
				Vector3(0.7 * s, -0.6, -0.4))
		var hand := skeleton.find_bone("hand_" + side)
		var rest := skeleton.get_bone_global_rest(hand)
		var rest_along := Vector3(sin(deg_to_rad(40.0)) * s, -cos(deg_to_rad(40.0)), 0.0)
		var rest_palm := Vector3(-cos(deg_to_rad(40.0)) * s, -sin(deg_to_rad(40.0)), 0.0)
		var turn := _frame(along, palm) * _frame(rest_along, rest_palm).inverse()
		var placed := Transform3D(turn * rest.basis, skeleton.get_bone_global_pose(hand).origin)
		skeleton.set_bone_global_pose(hand, placed)
		hand_miss[i] = (placed.origin + along * GRIP_ALONG + palm * GRIP_OUT).distance_to(grips[i])
		# The ankle rides above and behind the pedal, the ball of the foot on it.
		var ankle := pedals[i] + Vector3(0.0, 0.09, -0.08)
		_reach("thigh_" + side, "shin_" + side, "foot_" + side, ankle, Vector3(0.12 * s, 0.3, 1.0))
		var foot := skeleton.find_bone("foot_" + side)
		var flat := Transform3D(skeleton.get_bone_global_rest(foot).basis,
				skeleton.get_bone_global_pose(foot).origin)
		skeleton.set_bone_global_pose(foot, flat)
		foot_miss[i] = flat.origin.distance_to(ankle)


# Turns a bone of the back forward by an angle from upright, where its parent has carried it.
func _bend(bone_name: String, angle: float, origin := Vector3.INF) -> void:
	var bone := skeleton.find_bone(bone_name)
	var parent := skeleton.get_bone_parent(bone)
	if origin == Vector3.INF:
		origin = (skeleton.get_bone_global_pose(parent) * skeleton.get_bone_rest(bone)).origin
	var basis := Basis(Vector3.RIGHT, angle) * skeleton.get_bone_global_rest(bone).basis
	skeleton.set_bone_global_pose(bone, Transform3D(basis, origin))


# Two-bone inverse kinematics: puts the end bone on the target, the middle joint bent toward
# the pole. If the target is out of reach the limb points at it, nearly straight.
func _reach(upper_name: String, lower_name: String, end_name: String, target: Vector3,
		pole: Vector3) -> void:
	var upper := skeleton.find_bone(upper_name)
	var lower := skeleton.find_bone(lower_name)
	var end := skeleton.find_bone(end_name)
	var upper_rest := skeleton.get_bone_global_rest(upper)
	var lower_rest := skeleton.get_bone_global_rest(lower)
	var end_rest := skeleton.get_bone_global_rest(end)
	var a := upper_rest.origin.distance_to(lower_rest.origin)
	var b := lower_rest.origin.distance_to(end_rest.origin)
	var root := (skeleton.get_bone_global_pose(skeleton.get_bone_parent(upper))
			* skeleton.get_bone_rest(upper)).origin
	var to := target - root
	var far := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.001)
	var direction := to.normalized()
	var out := (pole - direction * pole.dot(direction)).normalized()
	var open := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var middle := root + (direction * cos(open) + out * sin(open)) * a
	var tip := root + direction * far
	# The limb keeps its roll by turning the plane it bends in along with it.
	var normal := direction.cross(out).normalized()
	for part: Array in [[upper, root, middle - root, upper_rest, lower_rest.origin - upper_rest.origin],
			[lower, middle, tip - middle, lower_rest, end_rest.origin - lower_rest.origin]]:
		var rest: Transform3D = part[3]
		var rest_way: Vector3 = (part[4] as Vector3).normalized()
		# At rest the elbows bend forward-up and the knees backward.
		var rest_normal := rest_way.cross(Vector3.FORWARD if upper_name.begins_with("upper") else Vector3.BACK).normalized()
		var turn := _frame((part[2] as Vector3).normalized(), normal) * _frame(rest_way, rest_normal).inverse()
		skeleton.set_bone_global_pose(part[0], Transform3D(turn * rest.basis, part[1]))


# Axes with x along the first and y as close to the second as a right angle allows.
static func _frame(x: Vector3, y: Vector3) -> Basis:
	var across := x.cross(y).normalized()
	return Basis(x, across.cross(x).normalized(), across)


# A capsule about the rider, for people and traffic to notice later.
func _add_hitbox() -> void:
	var area := Area3D.new()
	area.name = &"Hitbox"
	area.monitoring = false
	# Only there while someone is on the bicycle.
	area.monitorable = false
	visibility_changed.connect(func() -> void: area.monitorable = visible)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.5
	shape.shape = capsule
	shape.position = Vector3(0.0, 1.05, -0.05)
	area.add_child(shape)
	add_child(area)
