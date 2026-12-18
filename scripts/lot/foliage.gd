# Builds leafy meshes out of many small cards, for tree crowns, bushes and grass tufts.
class_name Foliage
extends RefCounted


## Adds a MultiMesh for each square of ground that holds some of the places. One MultiMesh for the
## whole garden is always drawn in full, but small ones are skipped when out of view.
static func plant(parent: Node, mesh: Mesh, material: Material, places: Array, chunk: float,
		shadows := true) -> void:
	var squares: Dictionary[Vector2i, Array] = {}
	for place: Transform3D in places:
		var square := Vector2i((Vector2(place.origin.x, place.origin.z) / chunk).floor())
		if not squares.has(square):
			squares[square] = []
		squares[square].append(place)
	for square in squares:
		var here := squares[square]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = here.size()
		for i in here.size():
			many.set_instance_transform(i, here[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = material
		# Leaves sway a little past where they stand.
		node.extra_cull_margin = 0.5
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)


## A ball of leaves. Leaves deeper inside are darker, which gives it depth.
static func ball(random: RandomNumberGenerator, radius: float, count: int, leaf: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var out := _direction(random)
		var depth := random.randf_range(0.55, 1.0)
		var shade := lerpf(0.45, 1.25, (depth - 0.55) / 0.45) * random.randf_range(0.85, 1.15)
		var across := _direction(random).cross(out).normalized() * leaf
		var along := out.cross(across).normalized() * leaf * 1.5
		var middle := out * radius * depth
		# The normal points out from the ball, so it shades like one soft shape.
		for point: Vector3 in [-across, along, across, across, -along, -across]:
			tool.set_color(Color(shade, shade, shade))
			tool.set_normal((out + Vector3.UP * 0.4).normalized())
			tool.add_vertex(middle + point)
	return tool.commit()


## A few thin blades fanning out from one spot.
static func tuft(random: RandomNumberGenerator, height: float, count: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var base := Vector3(random.randf_range(-0.12, 0.12), 0.0, random.randf_range(-0.12, 0.12))
		var tip := base + Vector3(random.randf_range(-0.06, 0.06),
				height * random.randf_range(0.6, 1.0), random.randf_range(-0.06, 0.06))
		var side := Vector3(random.randf_range(-1.0, 1.0), 0.0, random.randf_range(-1.0, 1.0)) \
				.normalized() * 0.018
		for point: Vector3 in [base - side, tip, base + side]:
			var shade := 1.35 if point == tip else 0.8
			tool.set_color(Color(shade, shade, shade))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
	return tool.commit()


static func _direction(random: RandomNumberGenerator) -> Vector3:
	var height := random.randf_range(-1.0, 1.0)
	var turn := random.randf_range(0.0, TAU)
	var flat := sqrt(1.0 - height * height)
	return Vector3(cos(turn) * flat, height, sin(turn) * flat)
