# The Roof tab: pick a roof shape, a covering and a chimney. A covering goes on the whole roof, or
# is taken in hand to paint small squares with. Changes go to the house as edits.
class_name RoofPanel
extends VBoxContainer

## The player picked something: [shape, covering, chimney] as ids. recover is true when a covering
## was picked for the whole roof.
signal chosen(options: PackedStringArray, recover: bool)
## A covering was picked to paint squares with.
signal brush(covering: StringName)

var _options := PackedStringArray(["hip", "terracotta", "brick", "100"])
var _squares := false
var _height := HSlider.new()
var _height_label := Label.new()
# One group of buttons per option, keyed by id.
var _buttons: Array[Dictionary] = []


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	var note := Label.new()
	note.text = "The roof shows in exterior view."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)
	_add_scope()
	_add_group("Shape", HouseRoof.SHAPES.keys(), func(id: StringName) -> String: return HouseRoof.SHAPES[id], 0, false)
	_add_group("Covering", HouseRoof.MATERIALS.keys(),
			func(id: StringName) -> String: return HouseRoof.MATERIALS[id].name, 1, true)
	_add_group("Chimney", HouseChimneys.STYLES.keys(),
			func(id: StringName) -> String: return HouseChimneys.STYLES[id].name, 2, false)
	var title := Label.new()
	title.text = "Roof height"
	title.theme_type_variation = &"Caption"
	add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	_height.min_value = 50
	_height.max_value = 200
	_height.step = 5
	_height.value = float(_options[3])
	_height.focus_mode = Control.FOCUS_NONE
	_height.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_height.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_height.value_changed.connect(func(value: float) -> void: _height_label.text = "%d%%" % value)
	# Let go to change the roof, so one drag is one step of undo.
	_height.drag_ended.connect(func(changed: bool) -> void:
			if changed:
				_options[3] = str(int(_height.value))
				chosen.emit(_options.duplicate(), false))
	row.add_child(_height)
	_height_label.text = "%d%%" % _height.value
	_height_label.custom_minimum_size.x = 48
	_height_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_height_label)


## Shows the options the house has now, after an undo or a load.
func show_options(options: PackedStringArray) -> void:
	_options = options.duplicate()
	_height.set_value_no_signal(float(_options[3]))
	_height_label.text = "%d%%" % _height.value
	for i in _buttons.size():
		# While painting squares, the covering shown is the one in hand.
		if i == 1 and _squares:
			continue
		for id: StringName in _buttons[i]:
			_buttons[i][id].set_pressed_no_signal(String(id) == _options[i])


func _add_group(title: String, ids: Array, name_of: Callable, slot: int, swatches: bool) -> void:
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"Caption"
	add_child(label)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 6)
	flow.add_theme_constant_override(&"v_separation", 6)
	add_child(flow)
	var group := ButtonGroup.new()
	var made: Dictionary = {}
	for id: StringName in ids:
		var button := Button.new()
		button.theme_type_variation = &"Chip"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.text = name_of.call(id)
		button.button_pressed = String(id) == _options[slot]
		if swatches:
			button.custom_minimum_size = Vector2(0, 32)
			button.icon = _swatch(HouseRoof.MATERIALS[id].clay)
		button.pressed.connect(_pick.bind(slot, id))
		flow.add_child(button)
		made[id] = button
	_buttons.append(made)


func _add_scope() -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 6)
	add_child(flow)
	var group := ButtonGroup.new()
	for squares: bool in [false, true]:
		var button := Button.new()
		button.theme_type_variation = &"Chip"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.text = "Small squares" if squares else "Whole roof"
		button.button_pressed = squares == _squares
		button.pressed.connect(func() -> void: _squares = squares)
		flow.add_child(button)


func _pick(slot: int, id: StringName) -> void:
	if slot == 1 and _squares:
		brush.emit(id)
		return
	_options[slot] = String(id)
	chosen.emit(_options.duplicate(), slot == 1)


func _swatch(color: Color) -> Texture2D:
	var image := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)
