# The graphics presets you save yourself, and the button that puts every graphics option back.
class_name PresetsPage
extends VBoxContainer

signal save_requested(preset_name: String)
signal load_requested(preset_name: String)
signal delete_requested(preset_name: String)
signal reset_requested

const NAME_LIMIT := 24

var _name := LineEdit.new()
var _list := VBoxContainer.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 12)
	var saving := _card("Save these settings")
	_note(saving, "Keeps every graphics option as it is now. Using a name again replaces that preset.")
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	saving.add_child(line)
	_name.placeholder_text = "Name your preset"
	_name.max_length = NAME_LIMIT
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_submitted.connect(func(_text: String) -> void: _save())
	line.add_child(_name)
	var save := _button(line, "Save preset", _save)
	save.theme_type_variation = &"Primary"

	var saved := _card("Your presets")
	_list.add_theme_constant_override(&"separation", 8)
	saved.add_child(_list)
	var reset := _card("Start over")
	_note(reset, "Puts every graphics option back to its first value. Your saved presets stay.")
	var back := _button(reset, "Reset all graphics", func() -> void:
			reset_requested.emit()
			Toast.say("Graphics are back to their first values."))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func show_presets(names: PackedStringArray) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if names.is_empty():
		_note(_list, "Nothing saved yet.")
	for preset_name in names:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		_list.add_child(row)
		var label := Label.new()
		label.text = preset_name
		label.theme_type_variation = &"Body"
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		_button(row, "Use", func() -> void:
				load_requested.emit(preset_name)
				Toast.say("Using %s." % preset_name))
		_add_delete(row, preset_name)


# Delete only asks: a confirm button appears right after it, and that one deletes.
func _add_delete(row: HBoxContainer, preset_name: String) -> void:
	var ask := _button(row, "Delete", Callable())
	var confirm := _button(row, "Confirm delete", func() -> void:
			delete_requested.emit(preset_name)
			Toast.say("Deleted %s." % preset_name))
	confirm.theme_type_variation = &"Primary"
	confirm.visible = false
	ask.pressed.connect(func() -> void:
			if confirm.visible:
				UiFade.close(confirm)
			else:
				UiFade.open(confirm))


func _save() -> void:
	var preset_name := _name.text.strip_edges()
	if preset_name.is_empty():
		Toast.say("Give the preset a name first.")
		return
	save_requested.emit(preset_name)
	Toast.say("Saved %s." % preset_name)
	_name.clear()


func _button(parent: Control, text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"Chip"
	button.focus_mode = Control.FOCUS_NONE
	if pressed.is_valid():
		button.pressed.connect(pressed)
	parent.add_child(button)
	return button


func _card(title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override(&"separation", 10)
	card.add_child(inside)
	var heading := Label.new()
	heading.text = title
	heading.theme_type_variation = &"Heading"
	inside.add_child(heading)
	return inside


func _note(parent: Control, text: String) -> void:
	var note := Label.new()
	note.text = text
	note.theme_type_variation = &"Caption"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)
