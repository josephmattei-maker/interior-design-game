# The Replays page: every kept client build film, favourites first, to watch, mark or delete.
class_name ReplaysList
extends ScrollContainer

signal watch(brief: ClientBrief)

## The second press of Delete counts only between these times after the first, in milliseconds, so
## a double click deletes nothing.
const CONFIRM_AFTER := 600
const CONFIRM_WITHIN := 4000

var client: ClientMode

var _list := VBoxContainer.new()


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	custom_minimum_size.y = 380
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	add_child(_list)
	_fill()


func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var filmed := client.clients.filter(
			func(brief: ClientBrief) -> bool: return client.progress.has_film(brief))
	var loved := filmed.filter(
			func(brief: ClientBrief) -> bool: return client.progress.is_favourite(brief))
	var rest := filmed.filter(func(brief: ClientBrief) -> bool: return not loved.has(brief))
	if filmed.is_empty():
		var none := Label.new()
		none.text = "Finish a client's house to get your first replay."
		none.theme_type_variation = &"Body"
		_list.add_child(none)
	for brief: ClientBrief in loved + rest:
		_row(brief)


func _row(brief: ClientBrief) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 6)
	_list.add_child(line)
	var favourite := client.progress.is_favourite(brief)
	_button(line, "★" if favourite else "☆").pressed.connect(func() -> void:
			client.progress.set_favourite(brief, not favourite)
			_fill())
	var play := _button(line, "%s    %s" % [brief.display_name,
			"★".repeat(client.progress.stars(brief))])
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.alignment = HORIZONTAL_ALIGNMENT_LEFT
	play.pressed.connect(func() -> void: watch.emit(brief))
	var delete := _button(line, "Delete")
	delete.custom_minimum_size.x = 150
	delete.pressed.connect(func() -> void:
			# Asked twice, since a film cannot be got back.
			var waited: int = Time.get_ticks_msec() - delete.get_meta(&"asked", -CONFIRM_WITHIN)
			if waited > CONFIRM_WITHIN:
				delete.text = "Sure?"
				delete.set_meta(&"asked", Time.get_ticks_msec())
			elif waited >= CONFIRM_AFTER:
				client.progress.delete_film(brief)
				_fill())


func _button(line: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	line.add_child(button)
	return button
