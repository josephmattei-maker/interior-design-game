# How tall, wide and big-headed a person is. It only sets blend shapes on an instance of the
# model, so the model itself never changes. The numbers match assets/blender/person_shape.py.
class_name PersonShape
extends Resource

## Meters from floor to the top of the head.
@export_range(1.5, 2.0, 0.01) var height: float = 1.75
## 1 is the base build.
@export_range(0.75, 1.3, 0.01) var width: float = 1.0
@export_range(0.8, 1.3, 0.01) var head_size: float = 1.0

const BASE_HEIGHT := 1.75
# What a blend value of 1 adds.
const TALLER := 0.25
const WIDER := 0.25
const BIGGER_HEAD := 0.25
# The same rule for single points, such as skeleton joints (the game's axes: y is up).
const NECK_BASE := 1.308
const WIDTH_FADE := Vector2(1.29, 1.375)
const HEAD_PIVOT := 1.356
const HEAD_FADE := Vector2(1.325, 1.384)
const DEPTH_SHARE := 0.7


## The blend value for each shape name.
func blends() -> Dictionary[StringName, float]:
	return {&"height": (height - BASE_HEIGHT) / TALLER, &"width": (width - 1.0) / WIDER,
			&"head_size": (head_size - 1.0) / BIGGER_HEAD}


## Sets every mesh under the node, and keeps it matte. Safe to call again with other values.
func apply(person: Node) -> void:
	var values := blends()
	for part: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var cloth := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if cloth:
				cloth.metallic_specular = 0.1
		for shape: StringName in values:
			var index := part.find_blend_shape_by_name(shape)
			if index >= 0:
				part.set_blend_shape_value(index, values[shape])


## Where a point of the base body ends up, so that joints can move with the skin.
func moved(point: Vector3) -> Vector3:
	var values := blends()
	var out := point
	out.y += values[&"height"] * TALLER * minf(point.y, NECK_BASE) / NECK_BASE
	var keep := 1.0 - smoothstep(WIDTH_FADE.x, WIDTH_FADE.y, point.y)
	out.x += values[&"width"] * point.x * WIDER * keep
	out.z += values[&"width"] * point.z * WIDER * DEPTH_SHARE * keep
	out += values[&"head_size"] * (point - Vector3(0.0, HEAD_PIVOT, 0.0)) * BIGGER_HEAD \
			* smoothstep(HEAD_FADE.x, HEAD_FADE.y, point.y)
	return out
