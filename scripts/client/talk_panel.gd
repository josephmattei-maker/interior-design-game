# The talk at a client's door: who is speaking, what they say, and the replies to choose from.
class_name TalkPanel
extends Control

signal closed

const THEME: Theme = preload("res://data/ui_theme.tres")

var _name := Label.new()
var _line := Label.new()
var _replies := HBoxContainer.new()


func _init() -> void:
	theme = THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sheet := PanelContainer.new()
	sheet.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sheet.offset_bottom = -90.0
	add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	sheet.add_child(column)
	_name.theme_type_variation = &"Heading"
	column.add_child(_name)
	_line.theme_type_variation = &"Body"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size.x = 680
	column.add_child(_line)
	_replies.add_theme_constant_override(&"separation", 8)
	column.add_child(_replies)


## replies holds [words on the button, what happens] pairs.
func say(speaker: String, line: String, replies: Array) -> void:
	_name.text = speaker
	_line.text = line
	for child in _replies.get_children():
		_replies.remove_child(child)
		child.queue_free()
	for reply: Array in replies:
		var button := Button.new()
		button.text = reply[0]
		button.pressed.connect(reply[1])
		_replies.add_child(button)


func close() -> void:
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		close()
