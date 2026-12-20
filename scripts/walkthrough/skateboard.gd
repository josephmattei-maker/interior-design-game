# The skateboard of a walk: X hops on and off. It is built here from a few shapes, sits under your
# feet, leans as you steer and spins its wheels as you roll.
class_name Skateboard
extends Node3D

## How much higher you stand on it, in meters.
const DECK_HEIGHT := 0.11
const WHEEL_RADIUS := 0.033
## The most the deck leans into a turn, in radians.
const LEAN := 0.16
## How far ahead of your eyes the middle of the board is, so you can see it.
const AHEAD := 0.22

var riding := false
## How much tuning adds: to speed, and to how quickly it stops. 1 is as sold.
var engine := 1.0
var braking := 1.0

var _tilt := Node3D.new()
var _wheels: Array[MeshInstance3D] = []
var _lean := 0.0
var _paint: StandardMaterial3D


## Colours the stripe under the deck and along it.
func paint(colour: Color) -> void:
	_paint.albedo_color = colour


func _ready() -> void:
	visible = false
	add_child(_tilt)
	var grip := _material(Color(0.09, 0.09, 0.1), 0.95)
	var wood := _material(Color(0.72, 0.47, 0.24), 0.55)
	var paint := _material(Color(0.83, 0.3, 0.19), 0.45)
	_paint = paint
	var metal := _material(Color(0.6, 0.62, 0.66), 0.35)
	var tyre := _material(Color(0.93, 0.87, 0.72), 0.5)
	_box(Vector3(0.21, 0.012, 0.56), Vector3(0.0, 0.092, 0.0), wood)
	_box(Vector3(0.196, 0.004, 0.55), Vector3(0.0, 0.1, 0.0), grip)
	_box(Vector3(0.06, 0.005, 0.56), Vector3(0.0, 0.0855, 0.0), paint)
	for end in [-1.0, 1.0]:
		# The kicked up nose and tail, ending round.
		var kick := Node3D.new()
		kick.position = Vector3(0.0, 0.092, 0.28 * end)
		kick.rotation.x = -0.32 * end
		_tilt.add_child(kick)
		_box(Vector3(0.21, 0.012, 0.1), Vector3(0.0, 0.0, 0.05 * end), wood, kick)
		var tip := CylinderMesh.new()
		tip.top_radius = 0.105
		tip.bottom_radius = 0.105
		tip.height = 0.012
		_add(tip, Vector3(0.0, 0.0, 0.1 * end), paint, kick)
		_box(Vector3(0.11, 0.028, 0.05), Vector3(0.0, 0.07, 0.22 * end), metal)
		for side in [-1.0, 1.0]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = WHEEL_RADIUS
			wheel.bottom_radius = WHEEL_RADIUS
			wheel.height = 0.036
			wheel.radial_segments = 14
			var made := _add(wheel, Vector3(0.082 * side, WHEEL_RADIUS, 0.22 * end), tyre)
			made.rotation.z = PI / 2.0
			_wheels.append(made)


func toggle() -> void:
	riding = not riding
	visible = riding
	get_tree().call_group(&"ui_sounds", &"put_down")


## Off the board, as when a walk starts or ends.
func stow() -> void:
	riding = false
	visible = false


## Spins the wheels and leans into the turn. `steer` is -1 (left) to 1 (right).
func roll(speed: float, steer: float, airborne: bool, delta: float) -> void:
	for wheel in _wheels:
		wheel.rotate_object_local(Vector3.UP, speed / WHEEL_RADIUS * delta)
	var want := 0.0 if airborne else -steer * LEAN * clampf(speed / 3.0, 0.0, 1.0)
	_lean = lerpf(_lean, want, 1.0 - exp(-7.0 * delta))
	_tilt.rotation.z = _lean


## Puts the board under the walker's feet, facing the way they look.
func place(feet: Vector3, yaw: float) -> void:
	position = feet + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -AHEAD)
	rotation.y = yaw


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(size: Vector3, at: Vector3, material: Material, parent: Node3D = null) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, at, material, parent)


func _add(mesh: Mesh, at: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	(parent if parent != null else _tilt).add_child(node)
	return node
