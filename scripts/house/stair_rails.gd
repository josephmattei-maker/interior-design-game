# The railing round a stairwell on the upper story: posts and two rails along every side of the
# hole, except the side people step off the stairs on.
class_name StairRails
extends RefCounted

const POST := 0.045
const HEIGHT := 0.95
const RAIL := 0.05
## A straight run gets a post every this many cells.
const POST_EVERY := 3


## A node holding the railing for a story, or null if the story has no stairwell. floor_top is
## the height of the floor the railing stands on.
static func build(data: HouseData, lot: LotSettings, floor_index: int, floor_top: float,
		material: Material) -> Node3D:
	var openings := Stairs.openings(data, floor_index)
	if openings.is_empty():
		return null
	var open_cells := Stairs.holes(data, floor_index)
	# How many rail pieces meet at each corner, and along which axes.
	var meets: Dictionary[Vector2i, Array] = {}
	# Each rail piece: the corner it starts at and whether it runs along x.
	var pieces: Array[Array] = []
	for opening in openings:
		for cell: Vector2i in opening.cells:
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if open_cells.has(cell + side) or side == opening.exit:
					continue
				# The corners of this side of the cell, as grid corners.
				var from := cell + (Vector2i.RIGHT if side == Vector2i.RIGHT else Vector2i.ZERO) \
						+ (Vector2i.DOWN if side == Vector2i.DOWN else Vector2i.ZERO)
				var along_x := side.y != 0
				var to := from + (Vector2i.RIGHT if along_x else Vector2i.DOWN)
				pieces.append([from, along_x])
				for corner: Vector2i in [from, to]:
					if not meets.has(corner):
						meets[corner] = []
					meets[corner].append(along_x)
	if pieces.is_empty():
		return null
	# A post stands where the railing turns or ends, and every few cells along a straight run.
	var posts: Array[Vector2i] = []
	for corner in meets:
		var axes: Array = meets[corner]
		var straight: bool = axes.size() == 2 and axes[0] == axes[1]
		if not straight or (corner.x + corner.y) % POST_EVERY == 0:
			posts.append(corner)
	var root := Node3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(POST, HEIGHT, POST)
	var rail_x := BoxMesh.new()
	rail_x.size = Vector3(lot.cell_size, RAIL, RAIL)
	var rail_z := BoxMesh.new()
	rail_z.size = Vector3(RAIL, RAIL, lot.cell_size)
	_add(root, post_mesh, material, posts.map(func(corner: Vector2i) -> Transform3D:
			return Transform3D(Basis(), _at(corner, 0.0, floor_top + HEIGHT / 2.0, 0.0, lot))))
	for height_share in [1.0, 0.5]:
		var heights: float = HEIGHT * height_share - RAIL / 2.0
		_add(root, rail_x, material, pieces.filter(func(p: Array) -> bool: return p[1]).map(
				func(p: Array) -> Transform3D:
					return Transform3D(Basis(), _at(p[0], 0.5, floor_top + heights, 0.0, lot))))
		_add(root, rail_z, material, pieces.filter(func(p: Array) -> bool: return not p[1]).map(
				func(p: Array) -> Transform3D:
					return Transform3D(Basis(), _at(p[0], 0.0, floor_top + heights, 0.5, lot))))
	return root


# The world point of a grid corner, plus a fraction of a cell along x and z.
static func _at(corner: Vector2i, along_x: float, y: float, along_z: float, lot: LotSettings) -> Vector3:
	var point := (Vector2(corner) + Vector2(along_x, along_z)) * lot.cell_size - lot.size_m() / 2.0
	return Vector3(point.x, y, point.y)


static func _add(root: Node3D, mesh: Mesh, material: Material, transforms: Array) -> void:
	if transforms.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = transforms.size()
	for i in transforms.size():
		many.set_instance_transform(i, transforms[i])
	var part := MultiMeshInstance3D.new()
	part.multimesh = many
	part.material_override = material
	root.add_child(part)
