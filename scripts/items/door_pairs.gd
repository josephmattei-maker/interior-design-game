# Two single doors side by side act as one double door: the handles meet in the middle and the
# jambs between them go. Worked out from where the doors stand, so moving or deleting one puts
# the other back.
class_name DoorPairs
extends RefCounted

## Doors that pair up, with the width of each one's frame jamb.
const JAMBS: Dictionary[StringName, float] = {&"door": 0.07, &"glass_door": 0.06}
## Jambs are deeper than anything on a leaf, which is how the two are told apart.
const LEAF_DEPTH := 0.085

static var _shaped: Dictionary[Mesh, Mesh] = {}


## The paired doors of a story: id to the partner's id.
static func of(objects: Dictionary[int, PlacedObject]) -> Dictionary[int, int]:
	var doors: Array[PlacedObject] = []
	for object: PlacedObject in objects.values():
		if JAMBS.has(object.item_id):
			doors.append(object)
	# Along the wall, so a row of three pairs the first two.
	doors.sort_custom(func(a: PlacedObject, b: PlacedObject) -> bool:
			return a.edge.x + a.edge.y < b.edge.x + b.edge.y)
	var pairs: Dictionary[int, int] = {}
	for first in doors:
		if pairs.has(first.id):
			continue
		var next := first.edge + WallEdge.step(first.edge) * Catalog.get_item(first.item_id).footprint.x
		for second in doors:
			if second.item_id == first.item_id and second.edge == next and not pairs.has(second.id) \
					and is_equal_approx(second.height, first.height):
				pairs[first.id] = second.id
				pairs[second.id] = first.id
				break
	return pairs


## Whether a paired door has to be mirrored to put its handle on the partner's side.
static func mirrored(object: PlacedObject, partner: PlacedObject) -> bool:
	var turn := deg_to_rad(object.rotation)
	return Vector2(cos(turn), -sin(turn)).dot(partner.position - object.position) < 0.0


## Gives a door model (or its frame) the paired shape, or its own shape back.
static func shape(model: Node3D, item_id: StringName, paired: bool) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.has_meta(&"whole"):
			if not paired:
				continue
			part.set_meta(&"whole", part.mesh)
		var whole: Mesh = part.get_meta(&"whole")
		part.mesh = _half(whole, item_id) if paired else whole


# The model without its +x jamb, with the +x half of the leaf stretched to meet the partner.
static func _half(whole: Mesh, item_id: StringName) -> Mesh:
	if _shaped.has(whole):
		return _shaped[whole]
	var size := Catalog.get_item(item_id).size
	var half := size.x / 2.0
	var inner := half - JAMBS[item_id]
	var under_lintel := size.y - JAMBS[item_id] + 0.001
	var made := ArrayMesh.new()
	for surface in whole.get_surface_count():
		var arrays := whole.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, order.size() - 2, 3):
			var jamb := true
			var deep := false
			for k in 3:
				var at := points[order[i + k]]
				jamb = jamb and at.x >= inner - 0.015
				deep = deep or absf(at.z) > LEAF_DEPTH
			if not (jamb and deep):
				for k in 3:
					kept.append(order[i + k])
		# A surface must keep something, or the materials after it would move up a place.
		if kept.is_empty():
			kept = PackedInt32Array([0, 0, 0])
		for i in points.size():
			var at := points[i]
			if at.x > 0.0 and at.x <= inner + 0.008 and at.y <= under_lintel:
				points[i].x = at.x * half / inner
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_INDEX] = kept
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(surface, whole.surface_get_material(surface))
	_shaped[whole] = made
	return made
