# Stands the town's buildings on their lots: each model is drawn many times over in squares of
# ground, with a plain box in its place far off, and boxes that hide what is behind them.
class_name Town
extends Node3D

## Squares of ground the buildings are drawn in, in meters.
@export var chunk_size: float = 64.0
## Past this distance from a square's middle, its buildings become plain boxes.
@export var detail_reach: float = 360.0
## How far off shop signs are drawn.
@export var sign_reach: float = 70.0

var _plan: TownPlan
var _models: Dictionary[Vector2i, BuildingKit.Model] = {}
var _trees: Array[Vector2] = []


func build(plan: TownPlan) -> void:
	for child in get_children():
		child.queue_free()
	_plan = plan
	_trees.clear()
	var kit := BuildingKit.new()
	# Which lots share a square and a model.
	var groups: Dictionary[Array, Array] = {}
	var squares: Dictionary[Vector2i, Array] = {}
	for lot in plan.lots:
		var which := Vector2i(lot.kind, lot.model)
		if not _models.has(which):
			_models[which] = kit.make(lot.kind, lot.model, lot.size)
		var square := Vector2i((lot.centre / chunk_size).floor())
		var key: Array = [square, which]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(lot)
		if not squares.has(square):
			squares[square] = []
		squares[square].append(lot)
	for key: Array in groups:
		var model := _models[key[1] as Vector2i]
		var origin := _middle(key[0])
		var places: Array[Transform3D] = []
		for lot: TownPlan.Lot in groups[key]:
			places.append(_place(lot, origin))
		_many(model.body, Flora.material(), places, origin, detail_reach, false)
		_many(model.panes, StreetHome.glass(), places, origin, detail_reach, false)
	for square in squares:
		_stand_ins(_middle(square), squares[square])
	for lot in plan.lots:
		_extras(lot)
	_plant()


## Puts the buildings and street trees in the way of a walker.
func add_solids(world: WalkWorld) -> void:
	for lot in _plan.lots:
		for solid: Rect2 in _models[Vector2i(lot.kind, lot.model)].solids:
			var box := WalkWorld.Box.new()
			box.centre = lot.centre + solid.get_center().rotated(-lot.yaw)
			box.half = solid.size / 2.0
			box.turn = -lot.yaw
			world.add_box(box)
	for at in _trees:
		world.add_post(at, 0.28)


func _middle(square: Vector2i) -> Vector3:
	return Vector3(square.x + 0.5, 0.0, square.y + 0.5) * chunk_size


func _place(lot: TownPlan.Lot, origin: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, lot.yaw),
			Vector3(lot.centre.x, 0.0, lot.centre.y) - origin)


# far is false for the detailed models, shown near, and true for the stand-ins, shown far off.
func _many(mesh: Mesh, material: Material, places: Array[Transform3D], origin: Vector3,
		change: float, far: bool, colors: Array[Color] = []) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		if many.use_colors:
			many.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.position = origin
	# Distance is measured to the middle of this box, so it must be the same for both kinds.
	var half := chunk_size / 2.0 + 20.0
	node.custom_aabb = AABB(Vector3(-half, 0.0, -half), Vector3(half * 2.0, 36.0, half * 2.0))
	if far:
		node.visibility_range_begin = change
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		node.visibility_range_end = change
	add_child(node)


func _stand_ins(origin: Vector3, lots: Array) -> void:
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	for lot: TownPlan.Lot in lots:
		var model := _models[Vector2i(lot.kind, lot.model)]
		places.append(_place(lot, origin)
				* Transform3D(Basis.from_scale(model.block), model.block_at))
		colors.append(model.color)
	_many(box, material, places, origin, detail_reach, true, colors)


func _extras(lot: TownPlan.Lot) -> void:
	var model := _models[Vector2i(lot.kind, lot.model)]
	var place := _place(lot, Vector3.ZERO)
	# A little inside the walls, so a building never hides itself.
	var occluder := BoxOccluder3D.new()
	occluder.size = model.block * 0.92
	var hider := OccluderInstance3D.new()
	hider.occluder = occluder
	hider.transform = place * Transform3D(Basis.IDENTITY, model.block_at)
	add_child(hider)
	for lettering: Array in model.signs:
		var label := Label3D.new()
		label.text = lettering[0]
		label.font_size = 64
		label.pixel_size = lettering[2] / 64.0
		label.modulate = BuildingKit.TRIM
		label.outline_size = 0
		label.shaded = true
		label.double_sided = false
		label.visibility_range_end = sign_reach
		label.transform = place * Transform3D(Basis.IDENTITY, lettering[1])
		add_child(label)


# Trees at the back of the house lots and along the edges of town.
func _plant() -> void:
	var grove := Grove.new()
	var random := RandomNumberGenerator.new()
	random.seed = 61
	for lot in _plan.lots:
		if lot.kind != TownPlan.Kind.HOUSE:
			continue
		for side: float in [-1.0, 1.0]:
			if random.randf() > 0.6:
				continue
			var at := lot.centre + Vector2(side * (lot.size.x / 2.0 - 1.5),
					-lot.size.y / 2.0 + random.randf_range(0.5, 4.0)).rotated(-lot.yaw)
			if _plan.paved(at.x, at.y, 1.0):
				continue
			_tree(grove, random, at)
	# Scattered about the open ground between.
	for i in 1400:
		var area: Rect2 = TownPlan.FLATS[i % TownPlan.FLATS.size()]
		var at := area.position + Vector2(random.randf(), random.randf()) * area.size
		if not _plan.taken(at.x, at.y, 2.0) and not _kept(at):
			_tree(grove, random, at)
	grove.grow(self, chunk_size)


func _kept(at: Vector2) -> bool:
	for rect in _plan.keep:
		if rect.grow(2.0).has_point(at):
			return true
	return false


func _tree(grove: Grove, random: RandomNumberGenerator, at: Vector2) -> void:
	_trees.append(at)
	var roll := random.randf()
	var kind := Grove.Kind.PINE if roll < 0.45 else (Grove.Kind.TALL_PINE if roll < 0.65 \
			else (Grove.Kind.OAK if roll < 0.85 else (Grove.Kind.BIRCH if roll < 0.95 \
			else Grove.Kind.AUTUMN)))
	grove.plant(kind, random, Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(
			Vector3.ONE * random.randf_range(0.7, 1.05)), Terrain.on_ground(at.x, at.y)))
