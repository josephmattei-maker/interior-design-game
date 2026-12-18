# The true height of each model, square by square, so a walker can stand on a sofa seat but still
# bumps into its back. Measured from the model's triangles once per item and kept.
class_name WalkShapes
extends RefCounted

## Width of one measured square, in meters.
const CELL := 0.08


class Field extends RefCounted:
	## Model space position of the first square's corner.
	var origin := Vector2.ZERO
	var wide := 0
	var deep := 0
	## Highest point in each square above the model's floor; 0 where there is nothing.
	var heights := PackedFloat32Array()


static var _fields: Dictionary[StringName, Field] = {}


static func of(item: ItemDef) -> Field:
	if not _fields.has(item.id):
		_fields[item.id] = _measure(item)
	return _fields[item.id]


static func _measure(item: ItemDef) -> Field:
	var model := item.scene.instantiate() as Node3D
	var triangles := PackedVector3Array()
	_collect(model, Transform3D.IDENTITY, triangles)
	model.free()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for point in triangles:
		low = low.min(Vector2(point.x, point.z))
		high = high.max(Vector2(point.x, point.z))
	var field := Field.new()
	if triangles.is_empty():
		return field
	field.origin = low
	field.wide = maxi(1, ceili((high.x - low.x) / CELL))
	field.deep = maxi(1, ceili((high.y - low.y) / CELL))
	field.heights.resize(field.wide * field.deep)
	for i in range(0, triangles.size(), 3):
		_raise(field, triangles[i], triangles[i + 1], triangles[i + 2])
	return field


static func _collect(node: Node, to_model: Transform3D, into: PackedVector3Array) -> void:
	if node is Node3D and node.get_parent() != null:
		to_model = to_model * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		for point in (node as MeshInstance3D).mesh.get_faces():
			into.append(to_model * point)
	for child in node.get_children():
		_collect(child, to_model, into)


# Lifts every square this triangle covers to the triangle's height there.
static func _raise(field: Field, a: Vector3, b: Vector3, c: Vector3) -> void:
	var flat_a := (Vector2(a.x, a.z) - field.origin) / CELL
	var flat_b := (Vector2(b.x, b.z) - field.origin) / CELL
	var flat_c := (Vector2(c.x, c.z) - field.origin) / CELL
	for corner: Array in [[flat_a, a.y], [flat_b, b.y], [flat_c, c.y]]:
		_mark(field, int(corner[0].x), int(corner[0].y), corner[1])
	var area := (flat_b - flat_a).cross(flat_c - flat_a)
	if absf(area) < 0.001:
		return
	var from := flat_a.min(flat_b).min(flat_c).floor()
	var to := flat_a.max(flat_b).max(flat_c).floor()
	for x in range(int(from.x), int(to.x) + 1):
		for y in range(int(from.y), int(to.y) + 1):
			var middle := Vector2(x + 0.5, y + 0.5)
			var u := (middle - flat_a).cross(flat_c - flat_a) / area
			var v := (flat_b - flat_a).cross(middle - flat_a) / area
			if u >= 0.0 and v >= 0.0 and u + v <= 1.0:
				_mark(field, x, y, a.y + (b.y - a.y) * u + (c.y - a.y) * v)


static func _mark(field: Field, x: int, y: int, height: float) -> void:
	x = clampi(x, 0, field.wide - 1)
	y = clampi(y, 0, field.deep - 1)
	var at := y * field.wide + x
	field.heights[at] = maxf(field.heights[at], height)
