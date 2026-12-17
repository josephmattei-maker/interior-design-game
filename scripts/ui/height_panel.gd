# Wall height sliders, one for each story, shown under the wall pieces in the Walls tab.
class_name HeightPanel
extends VBoxContainer

## The player moved a slider: which story and how tall, in meters.
signal chosen(floor_index: int, meters: float)

@export var lowest: float = 2.2
@export var highest: float = 6.0
@export var step: float = 0.1

var _sliders: Array[HSlider] = []
var _shown: Array[Label] = []


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	var title := Label.new()
	title.text = "Wall height"
	title.theme_type_variation = &"Heading"
	add_child(title)
	var note := Label.new()
	note.text = "Taller walls lift everything above them. Floor-to-ceiling windows suit 3 m or more."
	note.theme_type_variation = &"Caption"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)
	for floor_index in HouseData.MAX_FLOORS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		add_child(row)
		var label := Label.new()
		label.text = "Floor %d" % (floor_index + 1)
		label.theme_type_variation = &"Body"
		label.custom_minimum_size.x = 56
		row.add_child(label)
		var slider := HSlider.new()
		slider.min_value = lowest
		slider.max_value = highest
		slider.step = step
		slider.focus_mode = Control.FOCUS_NONE
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(slider)
		var shown := Label.new()
		shown.theme_type_variation = &"Caption"
		shown.custom_minimum_size.x = 44
		shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(shown)
		# Released, not while dragging, so one drag is one step of undo.
		slider.drag_ended.connect(func(changed: bool) -> void:
				if changed:
					chosen.emit(floor_index, slider.value))
		slider.value_changed.connect(func(value: float) -> void:
				shown.text = "%.1f m" % value)
		_sliders.append(slider)
		_shown.append(shown)


## Shows the heights the house has now. 0 in the list means the standard height.
func show_heights(heights: PackedFloat32Array, standard: float) -> void:
	for i in _sliders.size():
		var meters := heights[i] if heights[i] > 0.0 else standard
		_sliders[i].set_value_no_signal(meters)
		_shown[i].text = "%.1f m" % meters
