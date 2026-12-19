# What happens to objects because of other changes: wall items go with their wall and props go
# with the furniture they stand on.
class_name ObjectRules
extends RefCounted


## Adds the knock-on removals and moves to an edit.
static func follow(data: HouseData, edit: HouseEdit) -> void:
	if edit == null:
		return
	var gone := {}
	for edge in edit.removed_walls():
		gone[edge] = true
	var objects := edit.objects_after(data)
	for id in objects:
		if objects[id].side != 0 and gone.has(objects[id].edge):
			edit.set_object(data, id, null)
	var before := data.get_floor(edit.floor_index).objects
	objects = edit.objects_after(data)
	for id in objects:
		var prop: PlacedObject = objects[id]
		if prop.parent_id == 0:
			continue
		var parent: PlacedObject = objects.get(prop.parent_id)
		var old: PlacedObject = before.get(prop.parent_id)
		if parent == null:
			edit.set_object(data, id, null)
		elif old != null and parent != old and prop == before.get(id):
			# The furniture moved or turned, so the prop rides along.
			var turn := deg_to_rad(old.rotation - parent.rotation)
			var moved := prop.copy()
			moved.position = parent.position + (prop.position - old.position).rotated(turn)
			moved.rotation = prop.rotation + parent.rotation - old.rotation
			moved.on_roof = parent.on_roof
			edit.set_object(data, id, moved)
