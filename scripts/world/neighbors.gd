# The houses along the road: every client house you have finished stands on a plot of its own,
# with its garden. The other plots hold neighbours' houses until you fill them.
class_name Neighbors
extends Node3D

var _built := "none"


# The house standing on each place.
var _houses: Dictionary[int, Node3D] = {}


## Builds the street's houses again, if they are not the ones already standing. The empty place is
## left bare, being built on; home is your own house, shown while you are at a client's.
func build(entries: Array[Dictionary], lot: LotSettings, layout: WorldLayout,
		look: HouseLook, empty := -1, home := "") -> void:
	var texts: Dictionary[int, String] = {}
	for entry in entries:
		texts[entry.place] = entry.text
	var wanted := var_to_str([texts, empty, home])
	if wanted == _built:
		return
	_built = wanted
	for child in get_children():
		child.queue_free()
	_houses.clear()
	if not home.is_empty():
		var own := NeighborHouse.new()
		add_child(own)
		if own.build(home, lot, look):
			own.stand_home()
		else:
			own.queue_free()
	for index in layout.places.size():
		if index == empty or not texts.has(index):
			continue
		var house := NeighborHouse.new()
		add_child(house)
		if not house.build(texts[index], lot, look):
			house.queue_free()
			continue
		_houses[index] = house
		var plot := layout.plot(lot, index)
		var middle := plot.get_center()
		house.place(Vector3(middle.x, 0.0, middle.y), layout.facing(index), layout.largest_house)
		var yard := Yard.new()
		add_child(yard)
		yard.build(layout, lot, index, house)
	for index in layout.places.size():
		if index == empty or _houses.has(index):
			continue
		var made := StreetHome.new()
		add_child(made)
		var middle := layout.plot(lot, index).get_center()
		made.position = Vector3(middle.x, 0.0, middle.y)
		var toward := layout.facing(index)
		made.rotation.y = atan2(toward.x, toward.y)
		made.build(index, layout.plot_depth / 2.0)
		_houses[index] = made


## [the foot of the front door, the way out of it on the ground plan], or empty.
func door_of(place: int) -> Array:
	var house: Node3D = _houses.get(place)
	if house is StreetHome:
		var out: Vector3 = house.global_basis.z.normalized()
		return [house.to_global(house.door_at), Vector2(out.x, out.z)]
	if house is NeighborHouse:
		var at: Vector3 = house.door()
		var away: Vector3 = house.transform.basis * Vector3(house.front().x, 0.0, house.front().y)
		return [to_global(at), Vector2(away.x, away.z).normalized()]
	return []


func open_door(place: int, open: bool) -> void:
	var house: Node3D = _houses.get(place)
	if house is StreetHome:
		house.open_door(open)
	elif house is NeighborHouse:
		var door := door_of(place)
		var out: Vector2 = door[1]
		house.open_door(open, door[0] + Vector3(out.x, 1.0, out.y))


## Lights the neighbours' windows at sunset and night.
func _on_time_changed(_index: int, time: TimeOfDay) -> void:
	StreetHome.set_window_light(clampf(time.lamp_strength - 1.0, 0.0, 1.0))


## Puts the houses and their gardens in the way of a walker.
func add_solids(world: WalkWorld) -> void:
	for child in get_children():
		if child is StreetHome and not child.is_queued_for_deletion():
			child.add_solids(world)
		elif child is NeighborHouse and not child.is_queued_for_deletion():
			child.add_solids(world)
		elif child is Yard and not child.is_queued_for_deletion():
			for prop in child.get_children():
				if prop.has_meta(Yard.ITEM):
					var node := prop as Node3D
					world.add_outdoor_prop(Catalog.get_item(node.get_meta(Yard.ITEM)),
							Vector2(node.global_position.x, node.global_position.z),
							-node.global_rotation.y, node.global_basis.get_scale().x)
