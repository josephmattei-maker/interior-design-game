# Models the trees, bushes and rocks of the countryside in code: tall ragged pines, pale birches,
# round broadleaf trees and faceted rocks, each with its colours painted in.
class_name Flora
extends RefCounted

const SHADER := preload("res://assets/shaders/painted_foliage.gdshader")

const BARK := Color(0.3, 0.19, 0.13)
const PINE_DEEP := Color(0.07, 0.2, 0.16)
const PINE_TIP := Color(0.3, 0.46, 0.16)
const BIRCH_BARK := Color(0.86, 0.82, 0.72)
const BIRCH_DEEP := Color(0.7, 0.42, 0.06)
const BIRCH_TIP := Color(1.0, 0.77, 0.18)
const LEAF_DEEP := Color(0.13, 0.27, 0.11)
const LEAF_TIP := Color(0.48, 0.58, 0.14)
const AUTUMN_DEEP := Color(0.5, 0.17, 0.05)
const AUTUMN_TIP := Color(0.93, 0.48, 0.1)
const ROCK_TOP := Color(0.72, 0.53, 0.34)
const ROCK_SIDE := Color(0.22, 0.28, 0.29)

static var _material: ShaderMaterial


## The one material every plant and rock shares.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## A pine about `height` tall. Fewer tiers and boughs make the plain kind for far away.
static func pine(random: RandomNumberGenerator, height: float, tiers: int,
		boughs: int) -> ArrayMesh:
	var tool := _begin()
	_trunk(tool, height * 0.028, height * 0.86, 6 if tiers > 6 else 3, BARK)
	var foot := height * 0.2
	for tier in tiers:
		var up := float(tier) / tiers
		var y := foot + (height - foot) * up
		var reach := height * 0.23 * (1.0 - up * 0.86) * random.randf_range(0.85, 1.15)
		var turn := random.randf() * TAU
		for i in boughs:
			var angle := turn + TAU * i / boughs + random.randf_range(-0.2, 0.2)
			var out := Vector3(cos(angle), 0.0, sin(angle))
			var side := Vector3(-out.z, 0.0, out.x)
			var long := reach * random.randf_range(0.75, 1.2)
			var inner := Vector3(0.0, y + height / tiers * 1.15, 0.0)
			var tip := out * long + Vector3(0.0, y - long * 0.22, 0.0)
			var left := out * long * 0.55 + side * long * 0.42 + Vector3(0.0, y - long * 0.2, 0.0)
			var right := out * long * 0.55 - side * long * 0.42 + Vector3(0.0, y - long * 0.2, 0.0)
			var normal := (out * 0.6 + Vector3.UP).normalized()
			var shade := random.randf_range(0.0, 0.3)
			var deep := PINE_DEEP.lerp(PINE_TIP, shade * 0.5)
			var bright := PINE_DEEP.lerp(PINE_TIP, 0.55 + up * 0.25 + shade)
			_corner(tool, inner, normal, deep, 0.1)
			_corner(tool, left, normal, deep, 0.6)
			_corner(tool, tip, normal, bright, 1.0)
			_corner(tool, inner, normal, deep, 0.1)
			_corner(tool, tip, normal, bright, 1.0)
			_corner(tool, right, normal, deep, 0.6)
	var peak := Vector3(0.0, height, 0.0)
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0), 0.0, sin(TAU * i / 3.0)) * height * 0.035
		_corner(tool, peak, out.normalized(), PINE_TIP, 0.8)
		_corner(tool, out + Vector3(0.0, height * 0.88, 0.0), out.normalized(), PINE_DEEP, 0.5)
		_corner(tool, out.rotated(Vector3.UP, 2.0) + Vector3(0.0, height * 0.88, 0.0),
				out.normalized(), PINE_DEEP, 0.5)
	return tool.commit()


## A slim pale birch with a crown of yellow leaves.
static func birch(random: RandomNumberGenerator, height: float, leaves: int) -> ArrayMesh:
	var tool := _begin()
	_trunk(tool, height * 0.022, height * 0.75, 6, BIRCH_BARK)
	for i in 7:
		var y := height * random.randf_range(0.08, 0.5)
		_trunk(tool, height * 0.0235 * (1.0 - y / height * 0.9), 0.07, 6, BARK.darkened(0.5), y)
	for clump in 6:
		var up := 0.5 + clump * 0.09
		var middle := Vector3(random.randf_range(-1.0, 1.0) * height * 0.06, height * up,
				random.randf_range(-1.0, 1.0) * height * 0.06)
		_cluster(tool, random, middle, height * (0.15 - clump * 0.012), leaves / 6, 0.17,
				BIRCH_DEEP, BIRCH_TIP)
	return tool.commit()


## A broad tree: a short thick trunk and heaped clumps of leaves.
static func broadleaf(random: RandomNumberGenerator, height: float, leaves: int,
		autumn := false) -> ArrayMesh:
	var tool := _begin()
	_trunk(tool, height * 0.045, height * 0.55, 7, BARK)
	var deep := AUTUMN_DEEP if autumn else LEAF_DEEP
	var bright := AUTUMN_TIP if autumn else LEAF_TIP
	var size := leaf_size(leaves)
	_cluster(tool, random, Vector3(0.0, height * 0.66, 0.0), height * 0.27, leaves * 2 / 5, size,
			deep, bright)
	for i in 4:
		var angle := TAU * i / 4.0 + random.randf()
		var middle := Vector3(cos(angle) * height * 0.21,
				height * random.randf_range(0.52, 0.8), sin(angle) * height * 0.21)
		_cluster(tool, random, middle, height * 0.17, leaves * 3 / 20, size, deep, bright)
	return tool.commit()


## Bigger leaves when there are fewer of them, so a plain tree is just as full.
static func leaf_size(leaves: int) -> float:
	return clampf(8.0 / sqrt(float(leaves)), 0.18, 0.7)


static func bush(random: RandomNumberGenerator, radius: float, autumn := false) -> ArrayMesh:
	var tool := _begin()
	_cluster(tool, random, Vector3(0.0, radius * 0.6, 0.0), radius, 220, 0.11,
			AUTUMN_DEEP if autumn else LEAF_DEEP, AUTUMN_TIP if autumn else LEAF_TIP)
	return tool.commit()


## A rock of flat facets about one meter in every direction, warm on top and cool on the sides.
static func rock(random: RandomNumberGenerator) -> ArrayMesh:
	var tool := _begin()
	var rings := 4
	var around := 7
	var points: Array[Vector3] = []
	for ring in rings + 1:
		var lift := -PI / 2.0 + PI * ring / rings
		for i in around:
			var angle := TAU * (i + ring * 0.5) / around
			var push := random.randf_range(0.65, 1.25) if ring > 0 and ring < rings else 1.0
			points.append(Vector3(cos(angle) * cos(lift), sin(lift) * 0.75,
					sin(angle) * cos(lift)) * push)
	for ring in rings:
		for i in around:
			var a := ring * around + i
			var b := ring * around + (i + 1) % around
			for face: Array in [[a, b, a + around], [b, b + around, a + around]]:
				var one := points[face[0]]
				var two := points[face[1]]
				var three := points[face[2]]
				var normal := (three - one).cross(two - one).normalized()
				if normal.length_squared() < 0.5:
					continue
				var color := ROCK_SIDE.lerp(ROCK_TOP, smoothstep(0.15, 0.7, normal.y))
				color = color.lightened(random.randf() * 0.07)
				for point: Vector3 in [one, two, three]:
					_corner(tool, point, normal, color, 0.0)
	return tool.commit()


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func _corner(tool: SurfaceTool, at: Vector3, normal: Vector3, color: Color,
		sway: float) -> void:
	var linear := color.srgb_to_linear()
	linear.a = sway
	tool.set_color(linear)
	tool.set_normal(normal)
	tool.add_vertex(at)


# A tapering post from `from` upwards.
static func _trunk(tool: SurfaceTool, radius: float, height: float, sides: int, color: Color,
		from := -0.2) -> void:
	for i in sides:
		var one := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
		var two := Vector3(cos(TAU * (i + 1) / sides), 0.0, sin(TAU * (i + 1) / sides))
		var low := Vector3(0.0, from, 0.0)
		var high := Vector3(0.0, from + height, 0.0)
		var thin := 1.0 if height < 0.5 else 0.45
		for corner: Array in [[one, low, 1.0], [two, low, 1.0], [two, high, thin],
				[one, low, 1.0], [two, high, thin], [one, high, thin]]:
			_corner(tool, corner[1] + corner[0] * radius * corner[2], corner[0], color, 0.0)


# A ball of leaf cards, darker low and inside, brighter towards the sunlit top.
static func _cluster(tool: SurfaceTool, random: RandomNumberGenerator, middle: Vector3,
		radius: float, count: int, leaf: float, deep: Color, bright: Color) -> void:
	for i in count:
		var lift := random.randf_range(-1.0, 1.0)
		var turn := random.randf() * TAU
		var out := Vector3(cos(turn) * sqrt(1.0 - lift * lift), lift,
				sin(turn) * sqrt(1.0 - lift * lift))
		var depth := random.randf_range(0.6, 1.0)
		var across := out.cross(Vector3.UP).normalized() * leaf
		if across.length_squared() < 0.001:
			across = Vector3.RIGHT * leaf
		var along := out.cross(across).normalized() * leaf * 1.4
		var at := middle + out * radius * depth
		var light := clampf(lift * 0.5 + 0.5 + (depth - 0.8), 0.0, 1.0)
		var color := deep.lerp(bright, light * random.randf_range(0.8, 1.15))
		var normal := (out + Vector3.UP * 0.5).normalized()
		for point: Vector3 in [-across, along, across, across, -along, -across]:
			_corner(tool, at + point, normal, color, 0.7)
