# Runs the current building tool: passes it the mouse and keys, shows its preview and saves its
# edits.
class_name BuildController
extends Node

## The tool was put away with Esc or right click.
signal tool_cleared
## The line of help for what is in hand.
signal hint_changed(text: String)
## A building tool was picked up or put away.
signal building_changed(on: bool)
## An item was picked up from the house with the eyedropper.
signal item_picked(id: StringName)
signal snapping_changed(on: bool)
## Escape was pressed with nothing to put away.
signal menu_asked
## An edit reached land the player does not own.
signal land_refused
## Another story is being worked on.
signal floor_changed(index: int)

@export var data: HouseData
@export var lot: LotSettings
@export var grid: GridService
@export var ghost: HouseGhost
@export var house: HouseView
@export var things: ObjectView
@export var roof: HouseRoof
@export var camera_rig: CameraRig
## How many edits can be undone.
@export var history_limit: int = 200
## A right button that moves less than this many pixels is a click (cancel), not a camera drag.
@export var click_slop_pixels: float = 6.0

var history: HouseHistory
## The land that may be built on. Set by the client mode; null allows everywhere.
var plots: Plots:
	set(value):
		plots = value
		if history != null:
			history.plots = value
var snapping := true
## How much one click of a floor covering or wall finish paints.
var paint_scope := PaintTool.Scope.AREA
## The story being worked on, 0 downstairs.
var active_floor := 0
## The colour tool, kept so the colour in hand survives picking something else up.
var colour := ColorTool.new()
## The side panel, so dragging an item back onto it cancels.
var panel: Control
var _placer := Placer.new()
var _tool: BuildTool
## In hand whenever no building tool is.
var _select := SelectTool.new()
var _right_press := Vector2.INF
var _hint := ""
# True while an item is being dragged out of the panel.
var _dragging_out := false
# The box drawn on screen while Shift-dragging.
var _box := Panel.new()


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.35, 0.65, 1.0, 0.18)
	style.border_color = Color(0.35, 0.65, 1.0, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	_box.add_theme_stylebox_override(&"panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	layer.add_child(_box)
	HouseSpace.setup(lot)
	history = HouseHistory.new(data, history_limit)
	history.plots = plots
	history.refused.connect(land_refused.emit)
	history.refused.connect(_cue_refused)
	_placer.data = data
	_placer.view = house
	_placer.roof = roof
	_select.focus_changed.connect(camera_rig.set_focus_target)
	use_tool(null)


## Switches tool. null goes back to selecting.
func use_tool(tool: BuildTool) -> void:
	if _tool != null:
		_tool.cancel()
	if tool != null:
		# The selection is put away when something else is picked up.
		_select.data = data
		_select.objects = things
		_select.clear()
	_tool = _select if tool == null else tool
	_tool.data = data
	_tool.floor_index = active_floor
	_tool.lot = lot
	_tool.grid = grid
	_tool.view = house
	_tool.objects = things
	_tool.placer = _placer
	_tool.plots = plots
	_dragging_out = false
	building_changed.emit(_tool != _select)
	ghost.show_shape(null)


## Puts the tool away and deselects everything, for example before a walk through the house.
func put_tools_away() -> void:
	_select.clear()
	use_tool(null)


## Picks up whatever tool an item is used with.
func choose(item: ItemDef) -> void:
	use_tool(_tool_for(item))


## Takes up the colour tool with this colour; a clear one gives objects their own colours back.
func use_colour(color: Color) -> void:
	colour.tint = color
	if _tool != colour:
		use_tool(colour)


## Puts the colour tool away, if it is the one in hand.
func stop_colouring() -> void:
	if _tool == colour:
		use_tool(null)


## The next click on an object takes its colour for the colour tool.
func start_sampling() -> void:
	if _tool != colour:
		use_tool(colour)
	colour.sampling = true


func choose_eraser(fine := false) -> void:
	var tool := WallTool.new()
	tool.eraser = true
	tool.fine = fine
	use_tool(tool)


## An item is being dragged out of the panel: letting go over the house places it.
func drag_out(item: ItemDef) -> void:
	choose(item)
	_dragging_out = true


func set_snapping(on: bool) -> void:
	if on != snapping:
		snapping = on
		snapping_changed.emit(on)


## Changes the roof shape, covering and chimney, as an edit that can be undone. Picking a covering
## for the whole roof also paints over its painted squares.
func set_roof(options: PackedStringArray, recover := false) -> void:
	var edit := HouseEdit.new(active_floor)
	edit.set_roof(data, options)
	if recover:
		edit.set_roof_paint(data, {})
	history.commit(edit)


## Takes up a covering to paint onto single squares of the roof.
func paint_roof(covering: StringName) -> void:
	var tool := RoofPaintTool.new()
	tool.roof = roof
	tool.covering = covering
	use_tool(tool)


func set_paint_scope(scope: PaintTool.Scope) -> void:
	paint_scope = scope
	if _tool is PaintTool:
		(_tool as PaintTool).scope = scope


## Sets how tall the walls of one story are, as an edit that can be undone.
func set_wall_height(floor_index: int, meters: float) -> void:
	var heights := data.wall_heights.duplicate()
	heights[floor_index] = meters
	var edit := HouseEdit.new(active_floor)
	edit.set_wall_heights(data, heights)
	history.commit(edit)


## Moves to another story, putting away whatever is in hand.
func set_floor(index: int) -> void:
	index = clampi(index, 0, HouseData.MAX_FLOORS - 1)
	if index == active_floor:
		return
	use_tool(null)
	_select.data = data
	_select.objects = things
	_select.clear()
	tool_cleared.emit()
	active_floor = index
	_placer.floor_index = index
	_select.floor_index = index
	house.show_floor(index)
	floor_changed.emit(index)


## Swaps the whole lot for another house, or an empty one. Undo does not cross over.
func swap_house(text: String) -> void:
	set_floor(0)
	use_tool(null)
	tool_cleared.emit()
	var edit := HouseFile.to_edit(data, text if not text.is_empty() else HouseFile.EMPTY)
	if edit != null:
		edit.apply(data)
	history.clear()


func undo() -> void:
	history.undo()


func redo() -> void:
	history.redo()


func _process(_delta: float) -> void:
	_placer.plots = plots
	_placer.snapping = snapping and not Input.is_action_pressed(&"free_place")
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d()
	var mouse := viewport.get_mouse_position()
	_tool.pointer = mouse
	var box := _select.drag_box() if _tool == _select else Rect2()
	_box.visible = box.has_area()
	_box.position = box.position
	_box.size = box.size
	# While dragging out, the pointer still belongs to the panel tile, so look at where it is.
	var on_ui := _over_panel() if _dragging_out else viewport.gui_get_hovered_control() != null
	var point: Variant = null if on_ui else GridService.screen_to_ground(camera, mouse,
			house.floor_base(active_floor))
	# Pointing at a far wall can mean ground past the plot; take the foot of the wall instead.
	if not on_ui and (point == null or (plots != null and not plots.has_point(Vector2(point.x, point.z)))):
		_placer.floor_index = active_floor
		point = _placer.floor_point(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	# A wall on the edge of your land can be seen from outside, with ground that is not yours
	# behind it. Pointing at it still counts.
	if not on_ui and point != null and plots != null and not plots.has_point(Vector2(point.x, point.z)):
		point = _on_own_wall(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse), point)
	# The roof is in front of whatever ground is behind it.
	_tool.on_roof = false
	if not on_ui and roof.visible and _tool.wants_roof():
		var hit := roof.pick(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
		if not hit.is_empty():
			point = hit.point
			_tool.on_roof = true
	# Ground that is not owned is out of reach: the tool sees no pointer there.
	if point != null and plots != null and not plots.has_point(Vector2(point.x, point.z)):
		point = null
	if point == null:
		_tool.leave()
	else:
		_tool.aim(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
		_tool.move(point, Input.is_action_pressed(&"keep_wall"))
	ghost.show_shape(_tool.preview())
	house.set_wall_grid(_tool.wants_wall_grid())
	house.set_building(_tool.wants_floor_grid() and (_tool != _select or not _select.selected.is_empty()))
	if _tool.hint() != _hint:
		_hint = _tool.hint()
		hint_changed.emit(_hint)


# The foot of the wall under the pointer, just on your side of it, or `otherwise`.
func _on_own_wall(origin: Vector3, direction: Vector3, otherwise: Vector3) -> Vector3:
	var face := house.pick_face(active_floor, origin, direction)
	if face.is_empty():
		return otherwise
	var edge: Vector3i = face.edge
	var line := HouseSpace.corner(Vector2i(edge.x, edge.y))
	for side: float in [-0.05, 0.05]:
		var at := Vector2(face.point.x, line.y + side) if edge.z == WallEdge.Axis.X \
				else Vector2(line.x + side, face.point.z)
		if plots.has_point(at):
			return Vector3(at.x, otherwise.y, at.y)
	return otherwise


func _input(event: InputEvent) -> void:
	# Releases are read here, so a drag that ends over the UI still finishes.
	if not event.is_action_released(&"select_place"):
		return
	if _dragging_out:
		_dragging_out = false
		if _over_panel():
			return
		_tool.press()
	var edit := _tool.release()
	# A click or drag that laid nothing down was on a spot the item cannot go.
	if _tool is PlaceTool and edit != null and edit.is_empty():
		_cue_refused()
	elif edit != null and edit.places_objects() and (_tool is PlaceTool or _tool == _select) \
			and (plots == null or not edit.leaves(plots)):
		get_tree().call_group(&"ui_sounds", &"put_down")
	history.commit(edit)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_right_click(event as InputEventMouseButton)
	elif event.is_action_pressed(&"undo", true, true):
		undo()
	elif event.is_action_pressed(&"redo", true, true):
		redo()
	elif event is InputEventKey and event.is_action_pressed(&"cancel"):
		# The second Escape, with empty hands, asks for the menu.
		var idle := _tool == _select and _select.selected.is_empty()
		_cancel()
		if idle:
			menu_asked.emit()
	elif event.is_action_pressed(&"delete_selected"):
		history.commit(_tool.delete())
	elif event.is_action_pressed(&"rotate_left", false, true):
		history.commit(_tool.turn(-1))
	elif event.is_action_pressed(&"rotate_right", false, true):
		history.commit(_tool.turn(1))
	elif event.is_action_pressed(&"mirror", false, true):
		history.commit(_tool.mirror())
	elif event.is_action_pressed(&"raise_item", false, true) and _tool == _select:
		history.commit(_select.raise(Placer.PROP_STEP))
	elif event.is_action_pressed(&"lower_item", false, true) and _tool == _select:
		history.commit(_select.raise(-Placer.PROP_STEP))
	elif event.is_action_pressed(&"rotation_wheel", false, true) and _tool == _select:
		_select.toggle_wheel()
	elif event.is_action_pressed(&"duplicate", false, true):
		_duplicate()
	elif event.is_action_pressed(&"eyedropper", false, true):
		_eyedrop()
	elif event.is_action_pressed(&"toggle_snap", false, true):
		set_snapping(not snapping)
	elif event.is_action_pressed(&"floor_up"):
		set_floor(active_floor + 1)
	elif event.is_action_pressed(&"floor_down"):
		set_floor(active_floor - 1)
	elif event.is_action_pressed(&"select_place"):
		history.commit(_tool.press())


func _right_click(event: InputEventMouseButton) -> void:
	if event.pressed:
		_right_press = event.position
	elif _right_press.distance_to(event.position) <= click_slop_pixels:
		_cancel()


func _cancel() -> void:
	if not _tool.cancel():
		use_tool(null)
		tool_cleared.emit()


func _over_panel() -> bool:
	return panel != null and panel.get_global_rect().has_point(panel.get_global_mouse_position())


func _tool_for(item: ItemDef) -> BuildTool:
	match item.placement_type:
		ItemDef.PlacementType.ROOM:
			if item.footprint == Vector2i.ZERO:
				var custom := CustomRoomTool.new()
				custom.kind = item as RoomItemDef
				return custom
			var room := RoomTool.new()
			room.size = item.footprint / lot.cells_per_tile()
			return room
		ItemDef.PlacementType.WALL_PIECE:
			var wall := WallTool.new()
			wall.kind = item.id
			return wall
		ItemDef.PlacementType.STYLE_FLOOR, ItemDef.PlacementType.STYLE_WALL:
			var paint := PaintTool.new()
			paint.style = item as StyleItemDef
			paint.scope = paint_scope
			return paint
	var place := PlaceTool.new()
	place.item = item
	return place


## Ctrl+D: starts placing a copy of the first selected object.
func _duplicate() -> void:
	if _tool != _select or _select.selected.is_empty():
		return
	var object := data.get_floor(active_floor).objects[_select.selected[0]]
	_pick_up(Catalog.get_item(object.item_id), object.rotation, object.mirrored)


## I: picks up the object, floor covering, wall finish or wall piece under the mouse.
func _eyedrop() -> void:
	if _tool == colour:
		colour.sampling = true
		colour.press()
		return
	var camera := get_viewport().get_camera_3d()
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	var id := things.pick(active_floor, origin, direction)
	if id != 0:
		var object := data.get_floor(active_floor).objects[id]
		_pick_up(Catalog.get_item(object.item_id), object.rotation, object.mirrored)
		return
	var face := house.pick_face(active_floor, origin, direction)
	if not face.is_empty():
		var wall := data.get_floor(active_floor).walls[face.edge]
		var painted := wall.style_low if face.side < 0 else wall.style_high
		var found := painted if not painted.is_empty() else wall.kind
		if not found.is_empty():
			_pick_up(Catalog.get_item(found), 0.0)
		return
	var point: Variant = GridService.screen_to_ground(camera, mouse,
			house.floor_base(active_floor))
	if point == null:
		return
	var tile: HouseTile = data.get_floor(active_floor).tiles.get(grid.world_to_cell(point))
	if tile != null and not tile.floor_style.is_empty():
		_pick_up(Catalog.get_item(tile.floor_style), 0.0)


func _pick_up(item: ItemDef, rotation: float, mirrored := false) -> void:
	choose(item)
	if _tool is PlaceTool:
		(_tool as PlaceTool).rotation = rotation
		(_tool as PlaceTool).mirrored = mirrored
	item_picked.emit(item.id)


func _cue_refused() -> void:
	get_tree().call_group(&"ui_sounds", &"refuse")
