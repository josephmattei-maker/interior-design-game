# The Portfolio page: finished client houses to choose three from, and what the three are worth.
class_name PortfolioList
extends VBoxContainer

var client: ClientMode

var _total := Label.new()
var _effect := Label.new()
var _list := VBoxContainer.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	_total.theme_type_variation = &"Heading"
	add_child(_total)
	_effect.theme_type_variation = &"Body"
	add_child(_effect)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 300
	add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_list)
	_fill()


func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var shown := client.shown_works()
	var total := client.portfolio_score()
	_total.text = "Score %d of 100    (%d of %d on show)" % [roundi(total), shown.size(),
			Portfolio.PLACES]
	_effect.text = client.portfolio.effect(total)
	var works := client.finished_works()
	if works.is_empty():
		var none := Label.new()
		none.text = "Finish a client's house to have something to show."
		none.theme_type_variation = &"Body"
		_list.add_child(none)
	for brief in works:
		var button := Button.new()
		button.toggle_mode = true
		button.button_pressed = shown.has(brief)
		button.disabled = not shown.has(brief) and shown.size() >= Portfolio.PLACES
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s    %s    %d points%s" % [brief.display_name,
				"★".repeat(client.progress.stars(brief)), roundi(client.work_score(brief)),
				"    on show" if shown.has(brief) else ""]
		button.toggled.connect(func(on: bool) -> void:
				client.show_work(brief, on)
				_fill())
		_list.add_child(button)
