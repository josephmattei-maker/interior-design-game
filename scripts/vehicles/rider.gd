# The person on a bicycle or at the wheel of a car. The model is skinned to a skeleton and posed
# here every frame: the body leans from the saddle or sits back in the seat, and two-bone inverse
# kinematics puts the hands on the grips or the steering wheel and the feet on the pedals or
# floor wherever they have turned to.
class_name Rider
extends Node3D

## Where the hips sit, on the bicycle's own axes (it faces +z).
const SEAT := Vector3(0.0, 1.02, -0.29)
const FIRST_PERSON_SHIFT := Vector3(0.0, -0.14, -0.08)
# The middle of the curled fingers, from the wrist: along the hand, and out from the palm.
const GRIP_ALONG := 0.08
const GRIP_OUT := 0.025

var skeleton: Skeleton3D
## Where the hips sit on a bike; a taller or longer seat moves it.
var seat_at := SEAT
## Wrist to bar, left over after the last pose: how far each hand is off its grip, in meters.
var hand_miss := Vector2.ZERO
## The same for the ankles and their pedals.
var foot_miss := Vector2.ZERO
var _person := Person.new()
var _whole := true


func _ready() -> void:
	add_child(_person)
	skeleton = _person.skeleton
	_person.curl_fingers(1.0)
	_add_hitbox()


## From the saddle only your arms are drawn, though all of you still casts a shadow. The
## shoulders also drop and draw back there, or they would fill the view.
func show_whole(whole: bool) -> void:
	_whole = whole
	var cast := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if whole \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_person.meshes["body"].cast_shadow = cast


## grips and pedals are [left, right] points on the bicycle's axes; bar is the way the
## handlebar runs, toward the left.
func pose(grips: Array[Vector3], bar: Vector3, pedals: Array[Vector3]) -> void:
	_bend("hips", 0.4, seat_at if _whole else seat_at + FIRST_PERSON_SHIFT)
	_bend("spine", 0.65)
	_bend("chest", 0.85)
	_bend("upper_chest", 0.9)
	_bend("neck", 0.35)
	_bend("head", 0.1)
	var forward := bar.cross(Vector3.UP).normalized()
	for i in 2:
		var side := "L" if i == 0 else "R"
		var s := 1.0 if i == 0 else -1.0
		# The hand lies over the bar, knuckles forward and a little down, palm underneath.
		var along := (forward * 0.9 + Vector3.DOWN * 0.45).normalized()
		var palm := (Vector3.DOWN * 0.9 - forward * 0.45).normalized()
		hand_miss[i] = _place_hand(side, s, grips[i], along, palm, Vector3(0.7 * s, -0.6, -0.4))
		# The ankle rides above and behind the pedal, the ball of the foot on it.
		foot_miss[i] = _place_foot(side, s, pedals[i] + Vector3(0.0, 0.09, -0.08))


## Sitting back in a seat. hips is where they sit, hands are the points on the steering wheel
## to hold with the direction the fingers point and the way the palm faces there, and ankles
## are where the feet rest. All [left, right], on the vehicle's axes.
func seat(hips: Vector3, hands: Array[Vector3], along: Array[Vector3], palm: Array[Vector3],
		ankles: Array[Vector3]) -> void:
	_bend("hips", 0.0, hips if _whole else hips + FIRST_PERSON_SHIFT)
	_bend("spine", -0.08)
	_bend("chest", -0.1)
	_bend("upper_chest", -0.1)
	_bend("neck", 0.05)
	_bend("head", 0.0)
	for i in 2:
		var side := "L" if i == 0 else "R"
		var s := 1.0 if i == 0 else -1.0
		hand_miss[i] = _place_hand(side, s, hands[i], along[i], palm[i], Vector3(0.5 * s, -0.8, -0.3))
		foot_miss[i] = _place_foot(side, s, ankles[i])


# Puts a hand so that its grip is at the point, fingers along and palm facing as given. Returns how
# far it is off.
func _place_hand(side: String, s: float, grip: Vector3, along: Vector3, palm: Vector3,
		pole: Vector3) -> float:
	var wrist := grip - along * GRIP_ALONG - palm * GRIP_OUT
	_reach("upper_arm_" + side, "forearm_" + side, "hand_" + side, wrist, pole)
	var hand := skeleton.find_bone("hand_" + side)
	var rest := skeleton.get_bone_global_rest(hand)
	var turn := _frame(along, palm) * _frame(Vector3(s, 0.0, 0.0), Vector3.DOWN).inverse()
	var placed := Transform3D(turn * rest.basis, skeleton.get_bone_global_pose(hand).origin)
	skeleton.set_bone_global_pose(hand, placed)
	return (placed.origin + along * GRIP_ALONG + palm * GRIP_OUT).distance_to(grip)


# Puts a foot flat with its ankle at the point. Returns how far it is off.
func _place_foot(side: String, s: float, ankle: Vector3) -> float:
	_reach("thigh_" + side, "shin_" + side, "foot_" + side, ankle, Vector3(0.12 * s, 0.3, 1.0))
	var foot := skeleton.find_bone("foot_" + side)
	var flat := Transform3D(skeleton.get_bone_global_rest(foot).basis,
			skeleton.get_bone_global_pose(foot).origin)
	skeleton.set_bone_global_pose(foot, flat)
	return flat.origin.distance_to(ankle)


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
	# Only there while someone is on the vehicle.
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
