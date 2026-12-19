# How tall, wide and big-headed a person is. The model is made in one size only. Any other size
# is worked out here, on a copy of its meshes, so the model itself never changes.
class_name PersonShape
extends Resource

## Meters from floor to the top of the head.
@export_range(1.5, 2.0, 0.01) var height: float = 1.75
## 1 is the base build.
@export_range(0.75, 1.3, 0.01) var width: float = 1.0
@export_range(0.8, 1.3, 0.01) var head_size: float = 1.0

const BASE_HEIGHT := 1.75
# The joints of the change, in the base body (y is up). Height stretches everything below the
# neck and lifts the head; width fades out below the head; the head grows about its pivot.
const NECK_BASE := 1.308
const WIDTH_FADE := Vector2(1.29, 1.375)
const HEAD_PIVOT := 1.356
const HEAD_FADE := Vector2(1.325, 1.384)
# Depth follows width, but less.
const DEPTH_SHARE := 0.7


## Resizes every mesh under the node and keeps it matte. Safe to call again with other values.
func apply(person: Node) -> void:
	var plain := is_equal_approx(height, BASE_HEIGHT) and is_equal_approx(width, 1.0) \
			and is_equal_approx(head_size, 1.0)
	for part: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
		if not part.has_meta(&"base_mesh"):
			part.set_meta(&"base_mesh", part.mesh)
		var base: Mesh = part.get_meta(&"base_mesh")
		for surface in base.get_surface_count():
			var cloth := base.surface_get_material(surface) as StandardMaterial3D
			if cloth:
				cloth.metallic_specular = 0.1
		part.mesh = base if plain else _resized(base)


## Where a point of the base body ends up, so that joints can move with the skin.
func moved(point: Vector3) -> Vector3:
	var out := point
	out.y += (height - BASE_HEIGHT) * minf(point.y, NECK_BASE) / NECK_BASE
	var keep := 1.0 - smoothstep(WIDTH_FADE.x, WIDTH_FADE.y, point.y)
	out.x += (width - 1.0) * point.x * keep
	out.z += (width - 1.0) * point.z * DEPTH_SHARE * keep
	out += (head_size - 1.0) * (point - Vector3(0.0, HEAD_PIVOT, 0.0)) \
			* smoothstep(HEAD_FADE.x, HEAD_FADE.y, point.y)
	return out


func _resized(base: Mesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface in base.get_surface_count():
		var arrays := base.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			points[i] = moved(points[i])
		arrays[Mesh.ARRAY_VERTEX] = points
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(surface, base.surface_get_material(surface))
	return made
