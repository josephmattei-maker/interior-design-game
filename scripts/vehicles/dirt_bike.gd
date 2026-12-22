# The dirt bike: the first motorbike. Light and quick on grass and dirt, fine on the road. It
# leans into turns; its fork, front wheel and handlebar turn and both wheels spin. The rider
# stands their feet on the pegs and holds the grips.
class_name DirtBike
extends Vehicle

const MODEL := preload("res://assets/models/vehicles/dirtbike.glb")

## How much of the lean is drawn. Less from the seat, where the whole view would swing.
var lean_shown := 1.0
var rider := Rider.new()
# How far the handlebar is drawn turned.
var _bars := 0.0
# Grips on the fork, left then right.
var _grips: Array[Node3D] = []

var _lean := 0.0
var _fork: Node3D
var _wheels: Array[Node3D] = []
# The fork turns about the steering axis, which leans back.
var _head_axis := Vector3(0.0, 0.893, -0.451).normalized()
var _fork_rest: Basis

# Where the grips sit on the fork, and where the ankles go above the foot pegs.
const GRIP_AT := Vector3(0.405, 1.11, 0.35)
const PEGS: Array[Vector3] = [Vector3(0.215, 0.46, -0.03), Vector3(-0.215, 0.46, -0.03)]


func _init() -> void:
	id = &"dirtbike"
	label = "dirt bike"
	board_verb = "get on"
	_paint_material = "bike_dirt"
	wheel_radius = 0.33
	half_base = 0.75
	radius = 0.28
	half_size = Vector2(0.45, 1.1)
	eye = Vector3(0.0, 1.62, 0.0)
	chase = 3.1
	chase_height = 1.9
	look_height = 1.05
	top_speed = 11.0
	sprint_speed = 12.5
	back_speed = 1.6
	pedal_pull = 4.4
	brake_pull = 7.0
	hand_brake_pull = 9.0
	coast_drag = 0.35
	# Made for rough ground: little lost on grass.
	grass_speed = 0.92
	grass_grip = 0.92
	grass_drag = 0.6
	road_grip = 6.8
	slow_steer = 0.6
	fast_steer = 0.15


func _ready() -> void:
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	_fork = _model.get_node(^"fork")
	var front := _model.get_node(^"wheel_front") as Node3D
	# The front wheel turns with the fork.
	front.reparent(_fork)
	_fork_rest = _fork.basis
	_wheels = [front, _model.get_node(^"wheel_rear") as Node3D]
	for side: float in [1.0, -1.0]:
		var grip := Node3D.new()
		add_child(grip)
		grip.position = Vector3(GRIP_AT.x * side, GRIP_AT.y, GRIP_AT.z)
		grip.reparent(_fork)
		_grips.append(grip)
	rider.seat_at = Vector3(0.0, 1.0, -0.17)
	add_child(rider)
	rider.visible = false


func park(spot: Vector2, facing: float) -> void:
	super(spot, facing)
	_bars = 0.0
	_lean = 0.0


func home_spot(layout: WorldLayout, lot: LotSettings) -> Vector2:
	return Vector2(5.5, layout.road_middle(lot) - layout.road_width / 2.0 - 0.9)


func set_driven(on: bool, behind: bool) -> void:
	rider.visible = on
	if on:
		rider.show_whole(behind)
	lean_shown = 1.0 if behind or not on else 0.35


func _moved(delta: float, turn: float, rate: float) -> void:
	_bars = lerpf(_bars, turn * 0.42, 1.0 - exp(-7.0 * delta))
	_lean = lerpf(_lean, clampf(atan(speed * rate / 9.8), -0.6, 0.6), 1.0 - exp(-8.0 * delta))


## The parts turn as far as it has rolled.
func pose(ground: float) -> void:
	super(ground)
	rotation.z = _lean * lean_shown
	_fork.basis = Basis(_head_axis, -_bars) * _fork_rest
	var spin := Basis(Vector3.RIGHT, _turned / wheel_radius)
	for wheel in _wheels:
		wheel.basis = spin
	if rider.visible:
		_pose_rider()


func _pose_rider() -> void:
	var grips: Array[Vector3] = []
	for grip in _grips:
		grips.append(to_local(grip.global_position))
	var pegs: Array[Vector3] = [PEGS[0], PEGS[1]]
	rider.pose(grips, (grips[0] - grips[1]).normalized(), pegs)
