# Someone who walks to and fro along a stretch of pavement, stops when you come close and turns
# their head to look at you.
class_name Townsperson
extends Node3D

const NOTICE := 3.5
const STOP_WITHIN := 1.4
const PAUSE := 2.5
## How wide they are to bump into, in meters.
const RADIUS := 0.22

## The two ends of the walk, on the ground plan.
var ends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var person := Person.new()
## The eyes of the player, on foot or on the bicycle. Not the camera, which may stand behind.
var player := Vector3.INF
var _to := 1
var _wait := 0.0
var _walking := 0.0
var _look := LookAtModifier3D.new()
var _target := Node3D.new()


func _ready() -> void:
	add_child(person)
	person.curl_fingers(0.25)
	person.animate()
	add_child(_target)
	_target.top_level = true
	person.skeleton.add_child(_look)
	_look.bone_name = "head"
	_look.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
	_look.use_angle_limitation = true
	_look.symmetry_limitation = true
	_look.primary_limit_angle = deg_to_rad(140.0)
	_look.secondary_limit_angle = deg_to_rad(60.0)
	_look.duration = 0.35
	_look.target_node = _look.get_path_to(_target)
	_look.influence = 0.0
	_add_hitbox()


## Puts them at the start of their walk.
func set_walk(from: Vector2, to: Vector2) -> void:
	ends = [from, to]
	_to = 1
	position = Vector3(from.x, Terrain.height(from.x, from.y), from.y)
	_face(to - from, 1.0)


func at() -> Vector2:
	return Vector2(position.x, position.z)


func _process(delta: float) -> void:
	var eye := player
	var away := Vector2(eye.x, eye.z) - at()
	var near := away.length() < NOTICE and absf(eye.y - position.y - 1.5) < 2.0
	if near:
		_target.global_position = eye
	_look.influence = move_toward(_look.influence, 1.0 if near else 0.0, delta * 2.5)
	_wait = maxf(_wait - delta, 0.0)
	var held := near and away.length() < STOP_WITHIN
	var going := _wait == 0.0 and not held
	_walking = move_toward(_walking, 1.0 if going else 0.0, delta * 4.0)
	person.walking(_walking)
	if held:
		_face(away, 1.0 - exp(-4.0 * delta))
		return
	if not going:
		return
	var way := ends[_to] - at()
	_face(way, 1.0 - exp(-6.0 * delta))
	var next := at().move_toward(ends[_to], Person.STRIDE_SPEED * _walking * delta)
	position = Vector3(next.x, Terrain.height(next.x, next.y), next.y)
	if next.is_equal_approx(ends[_to]):
		_to = 1 - _to
		_wait = PAUSE


func _face(way: Vector2, share: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), share)


# A capsule about them, for traffic to notice later.
func _add_hitbox() -> void:
	var area := Area3D.new()
	area.name = &"Hitbox"
	area.monitoring = false
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	area.add_child(shape)
	add_child(area)
