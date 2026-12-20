# The mountain bike: the first way to get about town. It stands where you left it, and while you
# ride it this works out its speed, turning, lean and what it runs into. The walk's collision
# does the bumping, since two wheels do not balance on a VehicleBody3D.
class_name Bicycle
extends Node3D

const MODEL := preload("res://assets/models/vehicles/bicycle.glb")
## How far the axles are in front of and behind the middle.
const HALF_BASE := 0.535
const WHEEL_RADIUS := 0.33
## How wide each end is for bumping into things.
const RADIUS := 0.22

## Meters a second on tarmac, pedalling and sprinting.
@export var top_speed: float = 7.5
@export var sprint_speed: float = 9.2
@export var back_speed: float = 1.2
## Metres a second, each second.
@export var pedal_pull: float = 2.8
@export var brake_pull: float = 5.0
@export var hand_brake_pull: float = 7.5
@export var coast_drag: float = 0.5
## Off the road: how much of the top speed is left, and of the pull, grip and roll.
@export var grass_speed: float = 0.75
@export var grass_grip: float = 0.65
@export var grass_drag: float = 1.2
## Sideways pull the tyres hold on tarmac, in m/s squared.
@export var road_grip: float = 6.5
## The most the handlebar turns, slow and fast, in radians.
@export var slow_steer: float = 0.6
@export var fast_steer: float = 0.12

## Where its middle is on the ground (x and z), and the way it points: the same angle as a walker.
var at := Vector2.ZERO
var yaw := 0.0
## Positive is forward.
var speed := 0.0
## How much of the lean is drawn. Less from the saddle, where the whole view would swing.
var lean_shown := 1.0
var rider := Rider.new()
## How much tuning adds: to speed and pull, and to braking. 1 is as sold.
var engine := 1.0
var braking := 1.0
# How far the handlebar is drawn turned: a clear turn at any speed, more than it takes to steer.
var _bars := 0.0
# Grips on the fork, left then right.
var _grips: Array[Node3D] = []

var _steer := 0.0
var _lean := 0.0
var _turned := 0.0
var _model := MODEL.instantiate() as Node3D
var _fork: Node3D
var _wheels: Array[Node3D] = []
var _crank: Node3D
# Each pedal and where it sits from the crank's axle; they stay level as they go round.
var _pedals: Array[Array] = []
# The handlebar turns about the head tube, which leans back.
var _head_axis := Vector3(0.0, 0.14, -0.045).normalized()
var _fork_rest: Basis


func _ready() -> void:
	add_child(_model)
	_fork = _model.get_node(^"fork")
	var front := _model.get_node(^"wheel_front") as Node3D
	# The front wheel turns with the fork.
	front.reparent(_fork)
	_fork_rest = _fork.basis
	_wheels = [front, _model.get_node(^"wheel_rear") as Node3D]
	_crank = _model.get_node(^"crank")
	for name: String in ["pedal_right", "pedal_left"]:
		var pedal := _model.get_node(name) as Node3D
		_pedals.append([pedal, pedal.position - _crank.position])
	for side: float in [1.0, -1.0]:
		var grip := Node3D.new()
		add_child(grip)
		grip.position = Vector3(0.285 * side, 1.082, 0.357)
		grip.reparent(_fork)
		_grips.append(grip)
	add_child(rider)
	rider.visible = false


## Colours the frame.
func paint(colour: Color) -> void:
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if material != null and material.resource_name == "bike_red":
				var own := material.duplicate() as StandardMaterial3D
				own.albedo_color = colour
				part.set_surface_override_material(surface, own)


## The way it points, on the ground.
func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


## Stands it somewhere, still and upright.
func park(spot: Vector2, facing: float) -> void:
	at = spot
	yaw = facing
	speed = 0.0
	_steer = 0.0
	_bars = 0.0
	_lean = 0.0


## One step of riding. throttle is 1 to pedal and -1 to brake or walk it back, turn is -1 (left)
## to 1 (right). open holds the doors that are open.
func ride(delta: float, throttle: float, turn: float, sprint: bool, hand_brake: bool,
		on_grass: bool, world: WalkWorld, data: HouseData, open: Dictionary[int, bool]) -> void:
	_change_speed(delta, throttle, sprint, hand_brake, on_grass)
	var limit := lerpf(slow_steer, fast_steer, clampf(absf(speed) / top_speed, 0.0, 1.0))
	_steer = lerpf(_steer, turn * limit, 1.0 - exp(-6.0 * delta))
	_bars = lerpf(_bars, turn * 0.42, 1.0 - exp(-7.0 * delta))
	var was_yaw := yaw
	var was_at := at
	var rate := speed * tan(_steer) / (HALF_BASE * 2.0)
	# No more than the tyres hold: faster or on grass it runs wide.
	var grip := road_grip * (grass_grip if on_grass else 1.0)
	if hand_brake:
		grip *= 1.5
	var most := grip / maxf(absf(speed), 0.5)
	rate = clampf(rate, -most, most)
	yaw = fposmod(yaw - rate * delta, TAU)
	# In short hops, so nothing thin is passed through.
	var travel := speed * delta
	var hops := maxi(ceili(absf(travel) / 0.12), 1)
	for i in hops:
		if not _hop(travel / hops, world, data, open):
			# Ran into something: stopped, or nearly. A turn it could not make is not made.
			speed *= 0.2
			if at == was_at:
				yaw = was_yaw
			break
	_lean = lerpf(_lean, clampf(atan(speed * rate / 9.8), -0.55, 0.55), 1.0 - exp(-8.0 * delta))
	_turned += travel


func _change_speed(delta: float, throttle: float, sprint: bool, hand_brake: bool,
		on_grass: bool) -> void:
	var share := grass_speed if on_grass else 1.0
	var top := (sprint_speed if sprint else top_speed) * share * engine
	var brakes := brake_pull * (0.8 if on_grass else 1.0) * braking
	if hand_brake:
		speed = move_toward(speed, 0.0, hand_brake_pull * (0.8 if on_grass else 1.0) * braking * delta)
	elif throttle > 0.0:
		if speed < -0.05:
			speed = move_toward(speed, 0.0, brakes * delta)
		elif speed <= top:
			speed = move_toward(speed, top, pedal_pull * engine * (0.8 if on_grass else 1.0) * throttle * delta)
		else:
			# Rolled off the road faster than grass allows.
			speed = move_toward(speed, top, 2.0 * delta)
	elif throttle < 0.0:
		if speed > 0.2:
			speed = move_toward(speed, 0.0, brakes * -throttle * delta)
		else:
			speed = move_toward(speed, -back_speed, 2.0 * delta)
	else:
		speed = move_toward(speed, 0.0, (grass_drag if on_grass else coast_drag) * delta)


# Moves a short way. False if something was in the way, having slid along it as far as it could.
func _hop(distance: float, world: WalkWorld, data: HouseData, open: Dictionary[int, bool]) -> bool:
	var ahead := forward()
	var middle := at + ahead * distance
	# Each end is pushed out of walls by itself, which swings the bike along them.
	var front := middle + ahead * HALF_BASE
	var back := middle - ahead * HALF_BASE
	var new_front := world.push_out(front, RADIUS, 0, open, true)
	var new_back := world.push_out(back, RADIUS, 0, open, true)
	var clear := new_front.distance_to(front) < 0.01 and new_back.distance_to(back) < 0.01
	var line := new_front - new_back
	if line.length() < 0.2:
		return false
	var target := (new_front + new_back) / 2.0
	var ground: float = world.stand(target, 0, null)["y"]
	for end: Vector2 in [new_front, new_back]:
		# Never into the house, nor through furniture, nor off the edge of town.
		if data.get_floor(0).tiles.has(HouseSpace.cell_at(end)) or not world.has_floor(end, 0):
			return false
		var was := at + ahead * (HALF_BASE if end == new_front else -HALF_BASE)
		if world.in_the_way(end, RADIUS, 0, ground + 0.15, ground + 1.3) \
				> world.in_the_way(was, RADIUS, 0, ground + 0.15, ground + 1.3):
			return false
	var moved := target.distance_to(at)
	at = target
	yaw = atan2(-line.x, -line.y)
	return clear or moved > absf(distance) * 0.6


## Draws it on ground at this height. The parts turn as far as it has rolled.
func pose(ground: float) -> void:
	position = Vector3(at.x, ground, at.y)
	# The model faces +z.
	rotation = Vector3(0.0, yaw + PI, _lean * lean_shown)
	_fork.basis = Basis(_head_axis, -_bars) * _fork_rest
	var spin := Basis(Vector3.RIGHT, _turned / WHEEL_RADIUS)
	for wheel in _wheels:
		wheel.basis = spin
	# The cranks turn about half as fast as the wheels.
	var pedalling := Basis(Vector3.RIGHT, _turned / WHEEL_RADIUS * 0.45)
	_crank.basis = pedalling
	for pair in _pedals:
		(pair[0] as Node3D).position = _crank.position + pedalling * (pair[1] as Vector3)
	if rider.visible:
		_pose_rider()


func _pose_rider() -> void:
	var grips: Array[Vector3] = []
	for grip in _grips:
		grips.append(to_local(grip.global_position))
	var pedals: Array[Vector3] = []
	# The right pedal is listed first; the rider wants left then right.
	for i: int in [1, 0]:
		var at_pedal := (_pedals[i][0] as Node3D).position
		pedals.append(Vector3(0.125 if i == 1 else -0.125, at_pedal.y, at_pedal.z))
	rider.pose(grips, (grips[0] - grips[1]).normalized(), pedals)
