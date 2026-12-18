# The record list that opens at a music player while walking.
class_name MusicMenu
extends PanelContainer

## A record was picked, or -1 to stop the music.
signal chosen(index: int)
## The menu is done with.
signal closed

## The record already on, or -1.
var playing := -1


func _ready() -> void:
	theme = preload("res://data/ui_theme.tres")
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	column.custom_minimum_size.x = 360
	add_child(column)
	var title := Label.new()
	title.text = "Music"
	title.theme_type_variation = &"Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for i in Records.ALL.size():
		_button(column, Records.ALL[i].name, i)
	if playing >= 0:
		_button(column, "Stop the music", -1)
	var back := Button.new()
	back.text = "Close (Esc)"
	back.pressed.connect(closed.emit)
	column.add_child(back)


func _button(column: VBoxContainer, text: String, index: int) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"Primary" if index == playing and index >= 0 else &""
	button.pressed.connect(func() -> void:
			chosen.emit(index)
			closed.emit())
	column.add_child(button)
