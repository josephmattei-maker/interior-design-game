# The preview of what a tool is about to do: see-through shapes, and models washed in a colour.
class_name HouseGhost
extends Node3D

@export var lot: LotSettings
@export var look: HouseLook
@export var house: HouseView
@export var things: ObjectView
## Seconds for the preview of a newly picked item to grow in.
@export var grow_seconds: float = 0.15

var _shown: GhostShape
# The turn of the single model shown last, so turning it sweeps round.
var _last_item: StringName
var _last_turn := 0.0


func show_shape(shape: GhostShape) -> void:
	if shape == _shown:
		return
	_shown = shape
	# Everything below is worked out as if downstairs, then lifted to the story in hand.
	position.y = house.floor_base(house.shown_floor)
	for child in get_children():
		child.queue_free()
	if shape == null:
		_last_item = &""
		return
	var color: Color = [look.valid_color, look.invalid_color, look.selected_color][shape.state]
	var material := _material(color)
	for area in shape.areas:
		var size := Vector3(area.size.x * lot.cell_size, look.ghost_floor_height,
				area.size.y * lot.cell_size)
		_add_box(size, _corner(area.position) + size / 2.0, material)
	_add_cells(shape.cells, material)
	_add_walls(shape.walls, material, false)
	# Walls that are already there get a red skin just outside them.
	_add_walls(shape.blocked_walls, _material(look.invalid_color), true)
	for face in shape.faces:
		_add_face(face[0], face[1], material)
	if shape.models.is_empty():
		_last_item = &""
	for model in shape.models:
		_add_model(model[0], model[1], shape.models.size() == 1)
	if not shape.ring.is_empty():
		_add_ring(shape.ring[0], shape.ring[1], shape.ring[2], shape.ring[3])
	if shape.box.has_area():
		var size := Vector3(shape.box.size.x, 0.05, shape.box.size.y)
		var at := shape.box.get_center()
		_add_box(size, Vector3(at.x, house.floor_top(0) + 0.05, at.y), _material(look.selected_color))
	if not shape.label.is_empty():
		var area := shape.areas[0]
		var middle := (Vector2(area.position) + Vector2(area.size) / 2.0) * lot.cell_size \
				- lot.size_m() / 2.0
		_add_label(shape.label, Vector3(middle.x, house.wall_height(house.shown_floor) + 0.5, middle.y))


func _add_model(object: PlacedObject, allowed: bool, alone: bool) -> void:
	var item := Catalog.get_item(object.item_id)
	var node := item.instance(object.position)
	Surfaces.dress(node)
	node.transform = things.transform_of(object, house.shown_floor)
	node.position.y -= position.y
	things.fit_stairs(node, item, house.shown_floor)
	add_child(node)
	var tint := _material(look.valid_color if allowed else look.invalid_color)
	# The wall is not cut until a door or window is down, so its wash shows through the wall.
	if item.placement_type == ItemDef.PlacementType.IN_WALL:
		tint.no_depth_test = true
		tint.render_priority = 1
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = tint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not alone:
		return
	# A new item grows in at the cursor.
	if _last_item != object.item_id:
		node.scale = Vector3.ONE * 0.3
		node.create_tween().tween_property(node, ^"scale", Vector3.ONE, grow_seconds) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var turn := deg_to_rad(object.rotation)
	if _last_item == object.item_id and object.side == 0:
		var from := turn - angle_difference(_last_turn, turn)
		if not is_equal_approx(from, turn):
			node.rotation.y = from
			node.create_tween().tween_property(node, ^"rotation:y", turn, things.turn_seconds)
	_last_item = object.item_id
	_last_turn = turn


## A flat ring on the floor with a handle at the object's angle.
func _add_ring(at: Vector2, height: float, radius: float, angle: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.04
	torus.outer_radius = radius + 0.04
	torus.material = _material(Color(0.3, 0.6, 1.0, 0.9))
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.position = Vector3(at.x, height + 0.06, at.y)
	add_child(ring)
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	ball.material = _material(Color(1.0, 1.0, 1.0, 0.95))
	var handle := MeshInstance3D.new()
	handle.mesh = ball
	var turn := deg_to_rad(angle)
	handle.position = ring.position + Vector3(sin(turn), 0.0, cos(turn)) * radius
	add_child(handle)
	_add_label("%d°" % roundi(angle), ring.position + Vector3(0.0, 1.6, 0.0))


func _add_face(edge: Vector3i, side: int, material: Material) -> void:
	var height := house.height_of(house.shown_floor, edge)
	var along_x := edge.z == WallEdge.Axis.X
	var out := side * (look.wall_thickness / 2.0 + 0.03)
	var size := Vector3(lot.cell_size, height, 0.02) if along_x else Vector3(0.02, height, lot.cell_size)
	var middle := HouseSpace.edge_middle(edge)
	_add_box(size, Vector3(middle.x + (0.0 if along_x else out), height / 2.0,
			middle.y + (out if along_x else 0.0)), material)


func _add_cells(cells: Array[Vector2i], material: Material) -> void:
	if cells.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(lot.cell_size, look.ghost_floor_height, lot.cell_size)
	mesh.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = cells.size()
	for i in cells.size():
		many.set_instance_transform(i, Transform3D(Basis(), _corner(cells[i]) + mesh.size / 2.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_walls(edges: Array[Vector3i], material: Material, existing: bool) -> void:
	var extra := 0.06 if existing else 0.0
	for run in WallEdge.runs(edges):
		var edge: Vector3i = run[0]
		var long: float = run[1] * lot.cell_size + look.wall_thickness + extra
		var height := house.wall_height(house.shown_floor)
		if existing and house.height_of(house.shown_floor, edge) > 0.0:
			height = house.height_of(house.shown_floor, edge)
		height += extra
		var thick := look.wall_thickness + extra
		var along_x := edge.z == WallEdge.Axis.X
		var size := Vector3(long, height, thick) if along_x else Vector3(thick, height, long)
		var middle := Vector3(1.0, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, 1.0)
		var at: Vector3 = _corner(Vector2i(edge.x, edge.y)) + middle * run[1] * lot.cell_size / 2.0
		_add_box(size, at + Vector3(0.0, height / 2.0, 0.0), material)


func _add_label(text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.no_depth_test = true
	label.pixel_size = 0.0004
	label.font_size = 48
	label.outline_size = 14
	label.position = at
	add_child(label)


func _corner(corner: Vector2i) -> Vector3:
	var point := Vector2(corner) * lot.cell_size - lot.size_m() / 2.0
	return Vector3(point.x, 0.0, point.y)


func _add_box(size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = at
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(box)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
