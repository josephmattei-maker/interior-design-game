# The bar along the top of the screen: how the house is looked at. Inside or outside, which
# floor, the time of day, undo and redo, buying land, and the walk and street views.
class_name ViewBar
extends PanelContainer

@export var controller: BuildController
@export var house: HouseView
@export var day: DayCycle
@export var walkthrough: Walkthrough
@export var neighborhood: Neighborhood
@export var land_path: NodePath = ^"../LandBuyer"

var _interior := Button.new()
var _exterior := Button.new()
var _floors: Array[Button] = []


func _ready() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	add_child(row)
	var history := _group(row)
	_button(history, "Undo", "Chip", false).pressed.connect(controller.undo)
	_button(history, "Redo", "Chip", false).pressed.connect(controller.redo)
	_add_views(_group(row))
	_add_floors(_group(row))
	_add_times(_group(row))
	var land := get_node(land_path) as LandBuyer
	_button(_group(row), "Land", "Chip", false).pressed.connect(land.begin)
	var visits := _group(row)
	_button(visits, "Walk", "Chip", false).pressed.connect(walkthrough.start)
	_button(visits, "Street", "Chip", false).pressed.connect(neighborhood.start)


## Switches between the inside and the outside of the house.
func show_exterior(on: bool) -> void:
	(_exterior if on else _interior).button_pressed = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_view", false, true):
		show_exterior(not _exterior.button_pressed)


func _add_views(row: HBoxContainer) -> void:
	var group := ButtonGroup.new()
	for pair: Array in [[_interior, "Inside"], [_exterior, "Outside"]]:
		var button: Button = pair[0]
		button.text = pair[1]
		_style(button, "Segment")
		button.toggle_mode = true
		button.button_group = group
		row.add_child(button)
	_interior.button_pressed = true
	_exterior.toggled.connect(house.set_exterior)


func _add_floors(row: HBoxContainer) -> void:
	var group := ButtonGroup.new()
	for i in HouseData.MAX_FLOORS:
		var button := _button(row, "Floor %d" % (i + 1), "Segment", true)
		button.button_group = group
		button.button_pressed = i == controller.active_floor
		button.pressed.connect(controller.set_floor.bind(i))
		_floors.append(button)
	controller.floor_changed.connect(func(index: int) -> void: _floors[index].button_pressed = true)


func _add_times(row: HBoxContainer) -> void:
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for i in day.times.size():
		var button := _button(row, day.times[i].display_name, "Segment", true)
		button.button_group = group
		button.pressed.connect(day.show_time.bind(i))
		buttons.append(button)
	buttons[day.index].button_pressed = true
	day.time_changed.connect(func(index: int, _time: TimeOfDay) -> void:
			buttons[index].button_pressed = true)


# Buttons of one group sit close together, so the groups read as separate things.
func _group(row: HBoxContainer) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override(&"separation", 4)
	row.add_child(group)
	return group


func _button(parent: Node, text: String, look: String, toggle: bool) -> Button:
	var button := Button.new()
	button.text = text
	_style(button, look)
	button.toggle_mode = toggle
	parent.add_child(button)
	return button


func _style(button: Button, look: String) -> void:
	button.theme_type_variation = look
	button.focus_mode = Control.FOCUS_NONE
