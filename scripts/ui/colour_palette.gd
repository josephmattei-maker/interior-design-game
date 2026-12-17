# The Colours tab: swatches, a picker for any colour, the eyedropper and a reset. Choosing one
# tells the build controller to colour objects with it.
class_name ColourPalette
extends VBoxContainer

## A colour (or, with alpha 0, the original look) is now in hand.
signal chosen(color: Color)
## The eyedropper button was pressed.
signal sampling_asked

const SWATCHES: Array[Color] = [
	Color("f4f1ea"), Color("d9d4c7"), Color("9b9a96"), Color("5c5e63"), Color("2a2b30"), Color("0f1012"),
	Color("e5b7a8"), Color("d96a5b"), Color("b02e2e"), Color("7a1f2b"), Color("e98a4c"), Color("c9651d"),
	Color("f3d36b"), Color("e0a82e"), Color("c8d27a"), Color("8cb369"), Color("4f8a4b"), Color("27553a"),
	Color("a5d6cf"), Color("4fa7a1"), Color("1f6f78"), Color("9cc4e4"), Color("4a86c5"), Color("233f7a"),
	Color("c7b2de"), Color("8566b3"), Color("523a80"), Color("e9b6cf"), Color("d0638f"), Color("8f2f5d"),
	Color("d8b78e"), Color("a57a4d"), Color("744c2b"), Color("4a2e1b"),
]
const COLUMNS := 6

var color := Color.WHITE

var _group := ButtonGroup.new()
var _picker := ColorPickerButton.new()
var _buttons: Array[Button] = []
var _reset := Button.new()
var _eyedropper := Button.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	var note := Label.new()
	note.text = "Pick a colour, then click objects. Drag across several."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	add_child(grid)
	for swatch in SWATCHES:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = _group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(38, 38)
		button.tooltip_text = "#" + swatch.to_html(false)
		_paint(button, swatch)
		button.pressed.connect(_choose.bind(swatch))
		grid.add_child(button)
		_buttons.append(button)
	_picker.text = "Any colour…"
	_picker.edit_alpha = false
	_picker.focus_mode = Control.FOCUS_NONE
	_picker.custom_minimum_size.y = 36
	_picker.color_changed.connect(func(picked: Color) -> void: _choose(picked, true))
	add_child(_picker)
	var row := HBoxContainer.new()
	add_child(row)
	_eyedropper.text = "Eyedropper (I)"
	_eyedropper.focus_mode = Control.FOCUS_NONE
	_eyedropper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyedropper.pressed.connect(sampling_asked.emit)
	row.add_child(_eyedropper)
	_reset.text = "Original colour"
	_reset.toggle_mode = true
	_reset.button_group = _group
	_reset.focus_mode = Control.FOCUS_NONE
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset.pressed.connect(_choose.bind(Color(0.0, 0.0, 0.0, 0.0)))
	row.add_child(_reset)
	_buttons[0].button_pressed = true


## Shows a colour that came from the eyedropper.
func show_color(picked: Color) -> void:
	color = picked
	_picker.color = picked
	for i in SWATCHES.size():
		_buttons[i].button_pressed = SWATCHES[i].is_equal_approx(picked)
	if _group.get_pressed_button() == null:
		# Not one of the swatches, so the picker button stands for it.
		_picker.color = picked


func _choose(picked: Color, from_picker := false) -> void:
	color = picked
	if from_picker:
		for button in _buttons:
			button.button_pressed = false
		_reset.button_pressed = false
	chosen.emit(picked)


func _paint(button: Button, swatch: Color) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = swatch
		box.set_corner_radius_all(8)
		var is_chosen := state in [&"pressed", &"hover_pressed"]
		box.set_border_width_all(3 if is_chosen else 1)
		box.border_color = Color(0.1, 0.45, 0.95) if is_chosen \
				else swatch.darkened(0.25)
		if state == &"hover":
			box.bg_color = swatch.lightened(0.08)
		button.add_theme_stylebox_override(state, box)
