# Dyes the main material of a model: the cloth of a sofa, the enamel of a fridge. Parts made of
# anything else (legs, handles, glass) keep their own look.
class_name Tinting
extends RefCounted

# Which material is the main one, by model file. Worked out once, from the surface areas.
static var _main: Dictionary[String, StringName] = {}
static var _made: Dictionary[String, Material] = {}


## Gives the model the colour, or puts its own colours back if the tint is clear (alpha 0).
static func apply(model: Node3D, tint: Color) -> void:
	var main := main_material(model)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var plain := part.mesh.surface_get_material(i) as StandardMaterial3D
			if plain == null or StringName(plain.resource_name) != main:
				continue
			part.set_surface_override_material(i, _dyed(plain, tint) if tint.a > 0.0 else null)
	if tint.a == 0.0:
		Surfaces.dress(model)


## The colour a model has before anyone dyes it, for the eyedropper.
static func base_color(model: Node3D) -> Color:
	var main := main_material(model)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var plain := part.mesh.surface_get_material(i) as StandardMaterial3D
			if plain != null and StringName(plain.resource_name) == main:
				return plain.albedo_color
	return Color.WHITE


## The name of the material with the most surface, leaving out glass, water and lights.
static func main_material(model: Node3D) -> StringName:
	var path := model.scene_file_path
	if _main.has(path):
		return _main[path]
	var areas: Dictionary[StringName, float] = {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var plain := part.mesh.surface_get_material(i) as StandardMaterial3D
			if plain == null or plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
					or plain.emission_enabled or Surfaces.MOVING.has(StringName(plain.resource_name)):
				continue
			var key := StringName(plain.resource_name)
			areas[key] = areas.get(key, 0.0) + _area(part.mesh, i)
	var best: StringName = &""
	var most := -1.0
	for key in areas:
		if areas[key] > most:
			best = key
			most = areas[key]
	_main[path] = best
	return best


static func _dyed(plain: StandardMaterial3D, tint: Color) -> Material:
	var key := "%s|%s" % [plain.resource_name, tint.to_html()]
	if not _made.has(key):
		var base := Surfaces.look_of(plain) as StandardMaterial3D
		var dyed := (base if base != null else plain).duplicate() as StandardMaterial3D
		dyed.albedo_color = tint
		_made[key] = dyed
	return _made[key]


static func _area(mesh: Mesh, surface: int) -> float:
	var arrays := mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
			else PackedInt32Array()
	var total := 0.0
	var count := order.size() if not order.is_empty() else points.size()
	for i in range(0, count - 2, 3):
		var a := points[order[i] if not order.is_empty() else i]
		var b := points[order[i + 1] if not order.is_empty() else i + 1]
		var c := points[order[i + 2] if not order.is_empty() else i + 2]
		total += (b - a).cross(c - a).length() * 0.5
	return total
