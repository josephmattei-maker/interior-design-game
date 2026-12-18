# Flips a model left to right. The shapes themselves are rebuilt flipped, because a model
# mirrored with a negative scale is lit inside out and comes out dark.
class_name Mirroring
extends RefCounted

# Each mesh to its flipped twin, and back again.
static var _twins: Dictionary[Mesh, Mesh] = {}


## Flips what is inside the node, or puts it back. The node itself is left where it is.
static func apply(node: Node3D, on: bool) -> void:
	if on == node.get_meta(&"mirrored", false):
		return
	node.set_meta(&"mirrored", on)
	_flip_children(node)


static func _flip_children(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D:
			var basis: Basis = child.transform.basis
			var origin: Vector3 = child.transform.origin
			var across := Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
			child.transform = Transform3D(across * basis * across, across * origin)
		if child is MeshInstance3D:
			child.mesh = _twin(child.mesh)
		_flip_children(child)


static func _twin(mesh: Mesh) -> Mesh:
	if _twins.has(mesh):
		return _twins[mesh]
	var made := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			points[i].x = -points[i].x
		arrays[Mesh.ARRAY_VERTEX] = points
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in normals.size():
				normals[i].x = -normals[i].x
			arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] != null:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i in range(0, tangents.size(), 4):
				tangents[i] = -tangents[i]
				tangents[i + 3] = -tangents[i + 3]
			arrays[Mesh.ARRAY_TANGENT] = tangents
		# Flipping turns every triangle's front to the back, so each is wound the other way.
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
				else PackedInt32Array(range(points.size()))
		for i in range(0, order.size() - 2, 3):
			var second := order[i + 1]
			order[i + 1] = order[i + 2]
			order[i + 2] = second
		arrays[Mesh.ARRAY_INDEX] = order
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(surface, mesh.surface_get_material(surface))
	_twins[mesh] = made
	_twins[made] = mesh
	return made
