# What someone walking the neighborhood bumps into: the walls of each house, garden things, cars,
# trees and lamp posts, inside the edge of the plots. It stands in for WalkWorld, so the walker
# moves outdoors the same way it does indoors. Everything is on the ground, in street coordinates.
class_name StreetWorld
extends WalkWorld

## Things lower than this are walked over.
const SOLID_HEIGHT := 0.6
## Only the trunk of a tree is solid.
const TRUNK := 0.25

## The ground that can be walked on.
var area := Rect2()


func _init() -> void:
	super(null, null, null)


## Nothing to read from a house: the boxes are added by add_tree, add_box and add_prop.
func rebuild() -> void:
	for floor_index in HouseData.MAX_FLOORS:
		_boxes.append([])


## The ground is flat, so there are no stairs and only one story.
func stand(position: Vector2, _floor_index: int, _ramp: Ramp) -> Dictionary:
	return {"floor": 0, "y": 0.0, "ramp": null}


func has_floor(position: Vector2, _floor_index: int) -> bool:
	return area.has_point(position)


func add_box(box: Box) -> void:
	_boxes[0].append(box)


## Adds every catalog model under this node, which Yard.prop has tagged with its item.
func add_tree(root: Node, origin: Vector3) -> void:
	for child in root.get_children():
		if child is Node3D and child.has_meta(Yard.ITEM):
			var prop := child as Node3D
			var at := prop.global_position - origin
			add_prop(Catalog.get_item(prop.get_meta(Yard.ITEM)), Vector2(at.x, at.z),
					-prop.global_rotation.y, prop.global_basis.get_scale().x)
		else:
			add_tree(child, origin)


## One thing standing on the ground. turn is in radians on the ground plan.
func add_prop(item: ItemDef, at: Vector2, turn: float, size: float) -> void:
	if item == null or item.flat or item.size.y * size < SOLID_HEIGHT:
		return
	if item.id == &"gazebo":
		var object := PlacedObject.new()
		object.position = at
		object.rotation = -rad_to_deg(turn)
		_add_gazebo(0, object, size)
		return
	var box := Box.new()
	box.centre = at
	box.turn = turn
	box.half = Vector2.ONE * TRUNK * size if String(item.id).contains("tree") \
			else Vector2(item.size.x, item.size.z) * size / 2.0
	add_box(box)


func add_post(at: Vector2, radius: float) -> void:
	var box := Box.new()
	box.centre = at
	box.half = Vector2.ONE * radius
	add_box(box)
