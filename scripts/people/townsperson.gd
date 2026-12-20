# The body of a townsperson: shows the one it is given to, steers round other bodies, stops when
# you come close and turns their head to look at you. Bodies are reused, so there are only as
# many as can be seen.
class_name Townsperson
extends Node3D

const NOTICE := 3.5
const STOP_WITHIN := 1.4
## How wide they are to bump into, in meters.
const RADIUS := 0.22
## Nearer than this they move every frame and cast a shadow; farther, ten times a second.
const CLOSE := 30.0
const FAR_STEP := 0.1

## Whom this body shows, or null while it is spare.
var resident: Resident
var person := Person.new()
## The eyes of the player, on foot or on the bicycle. Not the camera, which may stand behind.
var player := Vector3.INF
var _agent := NavigationAgent3D.new()
var _safe := Vector2.ZERO
var _walking := 0.0
var _unmoved := 0.0
var _close := true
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
	_agent.radius = 0.3
	_agent.neighbor_distance = 4.0
	_agent.max_neighbors = 5
	_agent.max_speed = Person.STRIDE_SPEED
	_agent.avoidance_enabled = true
	_agent.velocity_computed.connect(func(velocity: Vector3) -> void:
			_safe = Vector2(velocity.x, velocity.z))
	add_child(_agent)
	_add_hitbox()


## Shows someone, or nobody.
func take(who: Resident) -> void:
	resident = who
	visible = who != null
	_agent.avoidance_enabled = visible
	process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	if who == null:
		return
	position = Vector3(who.at.x, Terrain.height(who.at.x, who.at.y), who.at.y)
	_safe = Vector2.ZERO
	_look.influence = 0.0
	_face(who.ahead() - who.at, 1.0)


func at() -> Vector2:
	return Vector2(position.x, position.z)


## One step of being this person, `seconds` long.
func live(delta: float, seen_from: Vector3) -> void:
	var close := seen_from.distance_to(position) < CLOSE
	if close != _close:
		_close = close
		person.cheap(not close)
	_unmoved += delta
	if not close and _unmoved < FAR_STEP:
		return
	delta = _unmoved
	_unmoved = 0.0

	var away := Vector2(player.x, player.z) - at()
	var near := away.length() < NOTICE and absf(player.y - position.y - 1.5) < 2.0
	if near:
		_target.global_position = player
	_look.influence = move_toward(_look.influence, 1.0 if near else 0.0, delta * 2.5)
	var held := near and away.length() < STOP_WITHIN
	resident.pause = maxf(resident.pause - delta, 0.0)
	var way := resident.ahead() - resident.at
	var going := not held and not resident.frozen and resident.pause == 0.0 and not resident.arrived()
	_walking = move_toward(_walking, 1.0 if going else 0.0, delta * 4.0)
	person.walking(_walking, delta)
	var wish := way.normalized() * Person.STRIDE_SPEED * _walking if going else Vector2.ZERO
	_agent.velocity = Vector3(wish.x, 0.0, wish.y)
	if held:
		_face(away, 1.0 - exp(-4.0 * delta))
		return
	if not going:
		return
	# The server's answer lags a frame; until there is one, walk as wished.
	var moving := _safe if _safe.length() > 0.05 else wish
	var next := resident.at + moving * delta
	position = Vector3(next.x, Terrain.height(next.x, next.y), next.y)
	resident.at = next
	_face(moving, 1.0 - exp(-6.0 * delta))
	# Near enough to the point ahead, or past it, is there.
	var left := resident.ahead() - resident.at
	if left.length() < 0.5 or left.dot(way) <= 0.0:
		resident.step += 1


func _face(way: Vector2, share: float) -> void:
	if way.length_squared() > 0.0001:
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
