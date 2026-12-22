# Anything you ride or drive about town. It stands where you left it, and while you are in it this
# works out its speed, turning and what it runs into. The walk's collision does the bumping.
class_name Vehicle
extends Node3D

## Meters a second on tarmac, going normally and with Shift held.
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
## The most the front wheel turns, slow and fast, in radians.
@export var slow_steer: float = 0.6
@export var fast_steer: float = 0.12

## The name the shops and the save file know it by.
var id: StringName
## What the prompt and messages call it, and how you board it.
var label := ""
var board_verb := ""
## Its wheels' radius, how far the axles are from the middle, and how wide it is for bumping.
var wheel_radius := 0.33
var half_base := 0.535
var radius := 0.22
## Half its width and length, for getting on and off.
var half_size := Vector2(0.35, 0.9)
## The eyes of whoever is in it, on its own axes (it faces +z).
var eye := Vector3(0.0, 1.6, -0.2)
## From behind: how far, how high, and the height looked at.
var chase := 2.6
var chase_height := 1.7
var look_height := 1.0
## Where its middle is on the ground (x and z), and the way it points: the same angle as a walker.
var at := Vector2.ZERO
var yaw := 0.0
## Positive is forward.
var speed := 0.0
## True while the brake pedal or hand brake is held, for brake lamps.
var braking_lamps := false
## True after dusk and before dawn, when the lamps are wanted. The walk sets it.
var dark := false
## How much tuning adds: to speed and pull, and to braking. 1 is as sold.
var engine := 1.0
var braking := 1.0

var _steer := 0.0
var _turned := 0.0
var _model: Node3D
# The name of the material that takes paint.
var _paint_material := ""


## The way it points, on the ground.
func forward() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


## Stands it somewhere, still and upright.
func park(spot: Vector2, facing: float) -> void:
	at = spot
	yaw = facing
	speed = 0.0
	_steer = 0.0


## Whether it takes up ground that others must go round while it is parked.
func is_solid() -> bool:
	return false


## Where it first stands, and where the garage brings it.
func home_spot(_layout: WorldLayout, _lot: LotSettings) -> Vector2:
	return Vector2.ZERO


## Points along its middle, as distances forward, that must stay clear of things.
func bumpers() -> PackedFloat32Array:
	return PackedFloat32Array([half_base, -half_base])


## Someone got in or out. behind is true when they are seen from outside.
func set_driven(_on: bool, _behind: bool) -> void:
	pass


## Colours the paintwork.
func paint(colour: Color) -> void:
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if material != null and material.resource_name == _paint_material:
				var own := material.duplicate() as StandardMaterial3D
				own.albedo_color = colour
				part.set_surface_override_material(surface, own)


## One step of riding. throttle is 1 to go and -1 to brake or back up, turn is -1 (left) to 1
## (right). open holds the doors that are open.
func ride(delta: float, throttle: float, turn: float, sprint: bool, hand_brake: bool,
		on_grass: bool, world: WalkWorld, data: HouseData, open: Dictionary[int, bool]) -> void:
	_change_speed(delta, throttle, sprint, hand_brake, on_grass)
	var limit := lerpf(slow_steer, fast_steer, clampf(absf(speed) / top_speed, 0.0, 1.0))
	_steer = lerpf(_steer, turn * limit, 1.0 - exp(-6.0 * delta))
	var was_yaw := yaw
	var was_at := at
	var rate := speed * tan(_steer) / (half_base * 2.0)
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
	_turned += travel
	_moved(delta, turn, rate)


# For what a kind of vehicle does with each step, such as leaning.
func _moved(_delta: float, _turn: float, _rate: float) -> void:
	pass


func _change_speed(delta: float, throttle: float, sprint: bool, hand_brake: bool,
		on_grass: bool) -> void:
	braking_lamps = hand_brake or (throttle < 0.0 and speed > 0.2)
	var share := grass_speed if on_grass else 1.0
	var top := (sprint_speed if sprint else top_speed) * share * engine
	var hold := (0.8 if on_grass else 1.0)
	var brakes := brake_pull * hold * braking
	if hand_brake:
		speed = move_toward(speed, 0.0, hand_brake_pull * hold * braking * delta)
	elif throttle > 0.0:
		if speed < -0.05:
			speed = move_toward(speed, 0.0, brakes * delta)
		elif speed <= top:
			speed = move_toward(speed, top, pedal_pull * engine * hold * throttle * delta)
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
	var along := bumpers()
	# Each point is pushed out of walls by itself, which swings the vehicle along them.
	var pushed: Array[Vector2] = []
	var clear := true
	for offset in along:
		var point := middle + ahead * offset
		var out := world.push_out(point, radius, 0, open, true)
		if out.distance_to(point) >= 0.01:
			clear = false
		pushed.append(out)
	var line := pushed[0] - pushed[1]
	if line.length() < 0.2:
		return false
	var target := (pushed[0] + pushed[1]) / 2.0
	# A push on the middle counts only as far as the ends did not already take it.
	if along.size() > 2:
		var shove := pushed[2] - (middle + ahead * along[2])
		if not shove.is_zero_approx():
			var way := shove.normalized()
			target += way * maxf(shove.length() - (target - middle).dot(way), 0.0)
	var ground: float = world.stand(target, 0, null)["y"]
	for i in along.size():
		var end := pushed[i]
		# Never into the house, nor through furniture, nor off the edge of town.
		if data.get_floor(0).tiles.has(HouseSpace.cell_at(end)) or not world.has_floor(end, 0):
			return false
		var was := at + ahead * along[i]
		if world.in_the_way(end, radius, 0, ground + 0.15, ground + 1.3) \
				> world.in_the_way(was, radius, 0, ground + 0.15, ground + 1.3):
			return false
	var moved := target.distance_to(at)
	at = target
	yaw = atan2(-line.x, -line.y)
	return clear or moved > absf(distance) * 0.6


## Draws it on ground at this height.
func pose(ground: float) -> void:
	position = Vector3(at.x, ground, at.y)
	# The models face +z.
	rotation = Vector3(0.0, yaw + PI, 0.0)
