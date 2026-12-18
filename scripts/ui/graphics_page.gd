# One page of graphics options, built from the GraphicsOptions list: groups in cards, and for each
# option a name, a note and a row of choices, a switch or a slider.
class_name GraphicsPage
extends ScrollContainer

## A person changed an option.
signal changed(key: String, value: Variant)
signal preset_chosen(name: String)
## A reset button was pressed: the option keys it covers.
signal reset_asked(keys: Array)

const LABEL_WIDTH := 250.0

# For every option, a function that shows a new value without announcing it.
var _showing: Dictionary[String, Callable] = {}
var _preset_buttons: Array[Button] = []
var _custom := Label.new()


## Builds the controls for one page. with_presets adds the preset row on top.
func build(page: String, values: Dictionary, with_presets: bool) -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 12)
	add_child(column)
	var page_keys: Array = []
	column.add_child(_reset_row("Reset this page", page_keys))
	if with_presets:
		_preset_card(column)
	var card: VBoxContainer
	var group := ""
	var group_keys: Array = []
	for option in GraphicsOptions.all():
		if option.page != page:
			continue
		if option.group != group:
			group = option.group
			group_keys = []
			card = _card(column, group, group_keys)
		group_keys.append(option.key)
		page_keys.append(option.key)
		_row(card, option, values[option.key])
	refresh(values)


## Shows these values, for example after a preset.
func refresh(values: Dictionary) -> void:
	for key in _showing:
		_showing[key].call(values[key])
	for button in _preset_buttons:
		button.set_pressed_no_signal(button.text == values.preset)
	_custom.visible = values.preset == "Custom"


## A card with a heading. With keys, the heading has a button that resets those options; the
## list is filled in by the caller as the rows are added.
func _card(parent: Control, title: String, keys: Array = []) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	parent.add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override(&"separation", 10)
	card.add_child(inside)
	var top := HBoxContainer.new()
	inside.add_child(top)
	var heading := Label.new()
	heading.text = title
	heading.theme_type_variation = &"Heading"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	if title != "Quality preset":
		top.add_child(_reset_button("Reset", keys))
	return inside


func _reset_row(text: String, keys: Array) -> Control:
	var row := HBoxContainer.new()
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	row.add_child(_reset_button(text, keys))
	return row


func _reset_button(text: String, keys: Array) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"Chip"
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: reset_asked.emit(keys))
	return button


func _preset_card(column: Control) -> void:
	var inside := _card(column, "Quality preset")
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	inside.add_child(row)
	var group := ButtonGroup.new()
	for name in GraphicsOptions.PRESETS:
		var button := Button.new()
		button.text = name
		button.theme_type_variation = &"Segment"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(preset_chosen.emit.bind(name))
		row.add_child(button)
		_preset_buttons.append(button)
	_custom.text = "Custom: you changed something after choosing a preset."
	_custom.theme_type_variation = &"Caption"
	inside.add_child(_custom)
	var note := Label.new()
	note.text = "Low suits older graphics cards. Epic turns on everything and wants a strong one."
	note.theme_type_variation = &"Caption"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inside.add_child(note)


func _row(parent: Control, option: Dictionary, value: Variant) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	parent.add_child(row)
	var names := VBoxContainer.new()
	names.custom_minimum_size.x = LABEL_WIDTH
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(names)
	var label := Label.new()
	label.text = option.label
	label.theme_type_variation = &"Body"
	names.add_child(label)
	if option.tip != "":
		var tip := Label.new()
		tip.text = option.tip
		tip.theme_type_variation = &"Caption"
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size.x = LABEL_WIDTH
		names.add_child(tip)
	var control: Control
	match option.kind:
		"choice":
			control = _choice(option)
		"toggle":
			control = _toggle(option)
		_:
			control = _slider(option)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)


func _choice(option: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 6)
	row.add_theme_constant_override(&"v_separation", 6)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for i in option.choices.size():
		var button := Button.new()
		button.text = option.choices[i]
		button.theme_type_variation = &"Segment"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(changed.emit.bind(option.key, i))
		row.add_child(button)
		buttons.append(button)
	_showing[option.key] = func(value: int) -> void: buttons[value].set_pressed_no_signal(true)
	return row


func _toggle(option: Dictionary) -> Control:
	var box := CheckBox.new()
	box.text = "On"
	box.focus_mode = Control.FOCUS_NONE
	box.toggled.connect(func(on: bool) -> void:
			box.text = "On" if on else "Off"
			changed.emit(option.key, on))
	_showing[option.key] = func(value: bool) -> void:
			box.set_pressed_no_signal(value)
			box.text = "On" if value else "Off"
	return box


func _slider(option: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var slider := HSlider.new()
	# The wheel scrolls the page, never the value under the pointer.
	slider.scrollable = false
	slider.min_value = option.min
	slider.max_value = option.max
	slider.step = option.step
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown := Label.new()
	shown.theme_type_variation = &"Caption"
	shown.custom_minimum_size.x = 84
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(shown)
	slider.value_changed.connect(func(value: float) -> void:
			shown.text = _slider_text(option, value)
			changed.emit(option.key, value))
	_showing[option.key] = func(value: float) -> void:
			slider.set_value_no_signal(value)
			shown.text = _slider_text(option, value)
	return row


func _slider_text(option: Dictionary, value: float) -> String:
	if option.zero != "" and is_zero_approx(value):
		return option.zero
	var scaled: float = value * option.show
	var unit: float = option.step * option.show
	var decimals := 0 if unit >= 1.0 else (1 if unit >= 0.1 else 2)
	return String.num(scaled, decimals) + option.unit
