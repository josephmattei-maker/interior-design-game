# The command box: F4 opens a grey bar at the top of the screen, while building or walking.
# Type a command and press Enter; F4 or Escape closes it.
class_name CommandConsole
extends CanvasLayer

const THEME: Theme = preload("res://data/ui_theme.tres")
const HELP := "playerspeed <times>   ·   fly on | off   ·   cash +<amount> | -<amount>   ·   starterhome"
const SPEED_RANGE := Vector2(0.1, 20.0)

## True while the box is open, so walking holds still and leaves the keys to it.
static var is_open := false

@export var client_path: NodePath = ^"../ClientMode"

var _box := PanelContainer.new()
var _line := LineEdit.new()
var _answer := Label.new()
var _mouse := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	# Over the panels and the walking view.
	layer = 15
	_box.theme = THEME
	var grey := StyleBoxFlat.new()
	grey.bg_color = Color(0.2, 0.2, 0.22, 0.94)
	grey.set_content_margin_all(12)
	_box.add_theme_stylebox_override(&"panel", grey)
	_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_box.visible = false
	add_child(_box)
	var column := VBoxContainer.new()
	_box.add_child(column)
	_line.placeholder_text = "Type a command"
	_line.keep_editing_on_text_submit = true
	_line.text_submitted.connect(_run)
	column.add_child(_line)
	_answer.add_theme_color_override(&"font_color", Color.WHITE)
	column.add_child(_answer)


func _exit_tree() -> void:
	is_open = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_console") \
			or (is_open and event is InputEventKey and event.is_action_pressed(&"cancel")):
		_show(not is_open)
		get_viewport().set_input_as_handled()


func _show(on: bool) -> void:
	is_open = on
	_box.visible = on
	if on:
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_line.clear()
		_answer.text = HELP
		_line.grab_focus()
	else:
		_line.release_focus()
		Input.mouse_mode = _mouse


func _run(text: String) -> void:
	_line.clear()
	var words := text.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return
	var value := words[1] if words.size() > 1 else ""
	match words[0]:
		"playerspeed":
			if not value.is_valid_float():
				_answer.text = "Give a number, such as playerspeed 2. 1 is normal."
				return
			Walkthrough.speed_scale = clampf(value.to_float(), SPEED_RANGE.x, SPEED_RANGE.y)
			_answer.text = "Walking speed is now %s times normal." % Walkthrough.speed_scale
		"fly":
			if value != "on" and value != "off":
				_answer.text = "Say fly on or fly off."
				return
			Walkthrough.flying = value == "on"
			_answer.text = "Flying is on: Space goes up, Ctrl or C goes down, walls do not stop you." \
					if Walkthrough.flying else "Flying is off."
		"cash":
			var amount := "".join(words.slice(1)).replace("$", "").replace(",", "")
			if not amount.is_valid_int():
				_answer.text = "Say cash +500 or cash -500."
				return
			var client := get_node(client_path) as ClientMode
			client.adjust_money(amount.to_int())
			_answer.text = "You now have %s." % MoneyText.of(client.money())
		"starterhome":
			var client := get_node(client_path) as ClientMode
			if client.brief != null:
				_answer.text = "Finish or leave the job first."
				return
			if not StarterHome.is_bare(client.data):
				(client.get_node(^"../UI/SavesPanel") as SavesPanel).keep_recovered(
						HouseFile.to_text(client.data))
			client.controller.swap_house("")
			var house := client.get_node(^"../House") as HouseView
			client.controller.history.commit(
					StarterHome.edit(client.data, house.lot, house.look), true)
			_answer.text = "The starter home is up. Your house is kept in My houses."
		_:
			_answer.text = "Unknown command.   " + HELP
