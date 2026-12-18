# Music and effects volume sliders.
class_name SoundPage
extends VBoxContainer

## A volume changed. bus is "Music" or "Effects".
signal volume_changed(bus: String, value: float)
## The reset button was pressed.
signal reset_requested

var _sliders: Dictionary[String, HSlider] = {}


func build(music: float, effects: float) -> void:
	add_theme_constant_override(&"separation", 14)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override(&"separation", 14)
	card.add_child(inside)
	var top := HBoxContainer.new()
	inside.add_child(top)
	var heading := Label.new()
	heading.text = "Volume"
	heading.theme_type_variation = &"Heading"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	var reset := Button.new()
	reset.text = "Reset"
	reset.theme_type_variation = &"Chip"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(reset_requested.emit)
	top.add_child(reset)
	for entry: Array in [["Music", "Music", music], ["Sound effects", "Effects", effects]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 16)
		inside.add_child(line)
		var label := Label.new()
		label.text = entry[0]
		label.theme_type_variation = &"Body"
		label.custom_minimum_size.x = 250
		line.add_child(label)
		var slider := HSlider.new()
		# The wheel scrolls the page, never the value under the pointer.
		slider.scrollable = false
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = entry[2]
		slider.focus_mode = Control.FOCUS_NONE
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(slider)
		var shown := Label.new()
		shown.text = "%d%%" % roundi(slider.value * 100.0)
		shown.theme_type_variation = &"Caption"
		shown.custom_minimum_size.x = 56
		shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(shown)
		var bus: String = entry[1]
		_sliders[bus] = slider
		slider.value_changed.connect(func(value: float) -> void:
				shown.text = "%d%%" % roundi(value * 100.0)
				volume_changed.emit(bus, value))


## Shows these volumes, for example after a reset.
func show_volumes(music: float, effects: float) -> void:
	_sliders["Music"].value = music
	_sliders["Effects"].value = effects
