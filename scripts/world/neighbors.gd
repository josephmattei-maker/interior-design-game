# The houses along the road: every client house you have finished stands on a plot of its own,
# with its garden, so the street fills up as you work.
class_name Neighbors
extends Node3D

var _built := ""


## Builds the street's houses again, if they are not the ones already standing.
func build(entries: Array[Dictionary], lot: LotSettings, layout: WorldLayout,
		look: HouseLook) -> void:
	var wanted := var_to_str(entries)
	if wanted == _built:
		return
	_built = wanted
	for child in get_children():
		child.queue_free()
	for index in mini(entries.size(), layout.places.size()):
		var house := NeighborHouse.new()
		add_child(house)
		if not house.build(entries[index].text, lot, look):
			house.queue_free()
			continue
		var plot := layout.plot(lot, index)
		var middle := plot.get_center()
		house.place(Vector3(middle.x, 0.0, middle.y), layout.facing(index), layout.largest_house)
		var yard := Yard.new()
		add_child(yard)
		yard.build(layout, lot, index, house)


## Puts the houses and their gardens in the way of a walker.
func add_solids(world: WalkWorld) -> void:
	for child in get_children():
		if child is NeighborHouse and not child.is_queued_for_deletion():
			child.add_solids(world)
		elif child is Yard and not child.is_queued_for_deletion():
			for prop in child.get_children():
				if prop.has_meta(Yard.ITEM):
					var node := prop as Node3D
					world.add_outdoor_prop(Catalog.get_item(node.get_meta(Yard.ITEM)),
							Vector2(node.global_position.x, node.global_position.z),
							-node.global_rotation.y, node.global_basis.get_scale().x)
