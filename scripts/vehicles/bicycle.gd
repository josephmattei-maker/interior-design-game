# The mountain bike: the first way to get about town. It leans into turns, and its rider, cranks
# and handlebar move with it.
class_name Bicycle
extends Vehicle

const MODEL := preload("res://assets/models/vehicles/bicycle.glb")

## How much of the lean is drawn. Less from the saddle, where the whole view would swing.
var lean_shown := 1.0
var rider := Rider.new()
# How far the handlebar is drawn turned: a clear turn at any speed, more than it takes to steer.
var _bars := 0.0
# Grips on the fork, left then right.
var _grips: Array[Node3D] = []

var _lean := 0.0
var _fork: Node3D
var _wheels: Array[Node3D] = []
var _crank: Node3D
# Each pedal and where it sits from the crank's axle; they stay level as they go round.
var _pedals: Array[Array] = []
# The handlebar turns about the head tube, which leans back.
var _head_axis := Vector3(0.0, 0.14, -0.045).normalized()
var _fork_rest: Basis


func _init() -> void:
	id = &"bicycle"
	label = "bicycle"
	board_verb = "get on"
	_paint_material = "bike_red"


func _ready() -> void:
	_model = MODEL.instantiate() as Node3D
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


## Stands it somewhere, still and upright.
func park(spot: Vector2, facing: float) -> void:
	super(spot, facing)
	_bars = 0.0
	_lean = 0.0


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(3.0, layout.road_middle(lot) - layout.road_width / 2.0 - 0.9)


func set_driven(on: bool, behind: bool) -> void:
	rider.visible = on
	if on:
		rider.show_whole(behind)
	lean_shown = 1.0 if behind or not on else 0.35


func _moved(delta: float, turn: float, rate: float) -> void:
	_bars = lerpf(_bars, turn * 0.42, 1.0 - exp(-7.0 * delta))
	_lean = lerpf(_lean, clampf(atan(speed * rate / 9.8), -0.55, 0.55), 1.0 - exp(-8.0 * delta))


## The parts turn as far as it has rolled.
func pose(ground: float) -> void:
	super(ground)
	rotation.z = _lean * lean_shown
	_fork.basis = Basis(_head_axis, -_bars) * _fork_rest
	var spin := Basis(Vector3.RIGHT, _turned / wheel_radius)
	for wheel in _wheels:
		wheel.basis = spin
	# The cranks turn about half as fast as the wheels.
	var pedalling := Basis(Vector3.RIGHT, _turned / wheel_radius * 0.45)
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
