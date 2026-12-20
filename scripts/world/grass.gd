# All the grass: thick clumps over every bit of open ground, a short lawn on the plots you own or
# can buy, long wild grass further out, and flowers through it. Replanted when land changes hands.
class_name Grass
extends Node3D

const SHADER := preload("res://assets/shaders/leaves.gdshader")

## Meters from the middle that get the thick grass, and how far the thin grass carries on.
@export var near_reach: float = 56.0
@export var far_reach: float = 130.0
## Clumps per square meter in each band.
@export var near_density: float = 3.0
@export var far_density: float = 0.45
@export var flower_count: int = 2600
@export var lawn_height: float = 0.075
@export var wild_height: float = 0.3
@export var lawn_colors: Array[Color] = [Color(0.4, 0.51, 0.13), Color(0.54, 0.57, 0.15)]
@export var wild_colors: Array[Color] = [Color(0.52, 0.53, 0.13), Color(0.91, 0.66, 0.2),
		Color(0.77, 0.6, 0.17)]
@export var flower_colors: Array[Color] = [Color(0.96, 0.93, 0.84), Color(0.98, 0.72, 0.18),
		Color(0.66, 0.46, 0.82), Color(0.9, 0.38, 0.24)]
@export var chunk_size: float = 16.0
@export var planting_seed: int = 19


## Plants everything again. `trim` says which spots are kept mown; `layout` which are road or
## neighbours' plots.
func rebuild(lot: LotSettings, layout: WorldLayout, trim: Callable) -> void:
	plant(lot, layout, trim, scatter(lot, layout, trim, true))


## Works out where every clump goes without touching the nodes, so it can be done off the main
## thread. There `parallel` is off, to leave the other cores to the game.
func scatter(lot: LotSettings, layout: WorldLayout, trim: Callable, parallel: bool) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = planting_seed
	var lawn: Array[Array] = []
	for color in lawn_colors:
		lawn.append([])
	var wild: Array[Array] = []
	for color in wild_colors:
		wild.append([])
	var road := layout.corridor(lot).grow(-0.1)
	# First where every clump goes, then how high the ground is under all of them at once.
	var spots := PackedVector2Array()
	var bases: Array[Basis] = []
	var into: Array[Array] = []
	_scatter(random, lot, layout, road, trim, near_reach, 0.0, near_density, 1.0, lawn, wild,
			spots, bases, into)
	_scatter(random, lot, layout, road, trim, far_reach, near_reach, far_density, 2.2, lawn, wild,
			spots, bases, into)
	var high := Terrain.heights(spots, parallel)
	for i in spots.size():
		into[i].append(Transform3D(bases[i], Vector3(spots[i].x, high[i], spots[i].y)))
	return {"random": random, "lawn": lawn, "wild": wild}


## Swaps the old grass for what scatter() worked out. With `spread` on, one kind of clump goes in
## each frame and the old grass stays until all of them are ready.
func plant(lot: LotSettings, layout: WorldLayout, trim: Callable, found: Dictionary,
		spread := false) -> void:
	var old := get_children()
	var fresh := Node3D.new()
	fresh.visible = not spread
	add_child(fresh)
	var random: RandomNumberGenerator = found.random
	var lawn: Array[Array] = found.lawn
	var wild: Array[Array] = found.wild
	var road := layout.corridor(lot).grow(-0.1)
	var short_clump := _clump(random, 1.0, 0.3, 18, 0.028)
	for i in lawn_colors.size():
		_plant(fresh, short_clump, _leafy(lawn_colors[i], 0.008), lawn[i])
		if spread:
			await get_tree().process_frame
	var long_clump := _clump(random, 1.0, 0.34, 16, 0.024)
	for i in wild_colors.size():
		_plant(fresh, long_clump, _leafy(wild_colors[i], 0.05), wild[i])
		if spread:
			await get_tree().process_frame
	_flowers(fresh, random, lot, layout.town(lot), road,
			func(x: float, z: float) -> bool:
				return trim.call(x, z) or layout.in_shop(lot, Vector2(x, z)))
	for child in old:
		child.queue_free()
	fresh.visible = true


# One clump on every cell of a jittered grid, so no bare spots are left by chance.
func _scatter(random: RandomNumberGenerator, lot: LotSettings, layout: WorldLayout, road: Rect2,
		trim: Callable, reach: float, inner: float, density: float, size: float,
		lawn: Array[Array], wild: Array[Array], spots: PackedVector2Array, bases: Array[Basis],
		into: Array[Array]) -> void:
	var step := 1.0 / sqrt(density)
	var count := int(2.0 * reach / step)
	for ix in count:
		for iz in count:
			var x := -reach + (ix + random.randf()) * step
			var z := -reach + (iz + random.randf()) * step
			if maxf(absf(x), absf(z)) < inner or road.has_point(Vector2(x, z)) \
					or layout.town(lot).paved(x, z) or layout.in_shop(lot, Vector2(x, z)):
				continue
			var mown: bool = trim.call(x, z)
			# The neighbours keep their grass cut too.
			if not mown and layout.taken(lot, x, z):
				mown = true
			var tall := (lawn_height if mown else wild_height) * random.randf_range(0.75, 1.3)
			# Wild grass grows in drifts, which reads better than noise.
			var drift := sin(x * 0.21 + sin(z * 0.13) * 2.0) + sin(z * 0.17 + x * 0.05)
			var basis := Basis(Vector3.UP, random.randf() * TAU) * Basis.from_scale(
					Vector3(size, tall, size))
			spots.append(Vector2(x, z))
			bases.append(basis)
			if mown:
				into.append(lawn[0 if drift > 0.2 else 1])
			else:
				into.append(wild[1 if drift > 0.7 else (2 if drift > -0.2 else 0)])


func _flowers(into: Node3D, random: RandomNumberGenerator, lot: LotSettings, town: TownPlan,
		road: Rect2, trim: Callable) -> void:
	var head := Foliage.ball(random, 0.07, 9, 0.032)
	for color in flower_colors:
		var places: Array = []
		for patch in floori(float(flower_count) / flower_colors.size() / 9.0):
			var middle := Vector2(random.randf_range(-55.0, 55.0), random.randf_range(-55.0, 55.0))
			for i in 9:
				var at := middle + Vector2.from_angle(random.randf() * TAU) * random.randf() * 1.6
				if road.has_point(at) or town.paved(at.x, at.y) or trim.call(at.x, at.y):
					continue
				var scale := random.randf_range(0.6, 1.1)
				places.append(Transform3D(Basis.from_scale(Vector3.ONE * scale),
						Terrain.on_ground(at.x, at.y) + Vector3(0.0, 0.24 * scale, 0.0)))
		var petals := StandardMaterial3D.new()
		petals.albedo_color = color
		petals.roughness = 0.9
		petals.cull_mode = BaseMaterial3D.CULL_DISABLED
		_plant(into, head, petals, places)


# Blades of height 1 fanning out over a small circle; each clump is stretched to the height wanted.
func _clump(random: RandomNumberGenerator, height: float, spread: float, count: int,
		width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var at := Vector2.from_angle(random.randf() * TAU) * sqrt(random.randf()) * spread
		var base := Vector3(at.x, -0.05, at.y)
		var tip := base + Vector3(random.randf_range(-0.09, 0.09),
				height * random.randf_range(0.55, 1.0), random.randf_range(-0.09, 0.09))
		var side := Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, random.randf() * TAU) * width
		for point: Vector3 in [base - side, tip, base + side]:
			var shade := 1.3 if point == tip else 0.78
			tool.set_color(Color(shade, shade, shade))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
	return tool.commit()


func _leafy(color: Color, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"leaf_color", color)
	material.set_shader_parameter(&"sway", sway)
	return material


func _plant(into: Node3D, mesh: Mesh, material: Material, places: Array) -> void:
	Foliage.plant(into, mesh, material, places, chunk_size, false)
