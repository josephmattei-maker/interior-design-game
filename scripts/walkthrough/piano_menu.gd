# The song list that opens at a piano while walking.
class_name PianoMenu
extends PanelContainer

## A song was picked, or -1 to stop playing.
signal chosen(index: int)
## The menu is done with.
signal closed


func _ready() -> void:
	theme = preload("res://data/ui_theme.tres")
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	column.custom_minimum_size.x = 360
	add_child(column)
	var title := Label.new()
	title.text = "Play the piano"
	title.theme_type_variation = &"Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for i in Songs.SONGS.size():
		_button(column, "♪  %s" % Songs.SONGS[i].name, i)
	_button(column, "Stop playing", -1)
	var back := Button.new()
	back.text = "Close (Esc)"
	back.pressed.connect(closed.emit)
	column.add_child(back)


func _button(column: VBoxContainer, text: String, index: int) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"Primary" if index >= 0 else &""
	button.pressed.connect(func() -> void:
			chosen.emit(index)
			closed.emit())
	column.add_child(button)
