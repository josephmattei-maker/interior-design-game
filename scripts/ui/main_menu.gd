# The menu over the game: choose your home or a client, your career, the neighborhood, settings, or quit.
# Escape with nothing in hand brings it back as the pause menu, and so does Escape on a walk.
class_name MainMenu
extends Control

## The walk that was paused goes on.
signal resumed

@export var client: ClientMode
@export var settings: SettingsPanel
@export var shop: ShopPanel
@export var save_game: SaveGame
@export var show_on_start := true
@export var shade_color := Color(0.09, 0.11, 0.17, 0.55)

var _column := VBoxContainer.new()
var _card := PanelContainer.new()
var _started := false
# While a walk is paused: how to end it, and what of the interface was showing.
var _leave_walk := Callable()
var _hidden: Array[CanvasItem] = []
var _interface_was := true


func _ready() -> void:
	add_to_group(&"modal_ui")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = shade_color
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	middle.add_child(_card)
	_column.custom_minimum_size.x = 420
	_column.add_theme_constant_override(&"separation", 8)
	_card.add_child(_column)
	settings.visibility_changed.connect(_on_settings_closed)
	# The panels opened from here must draw over the shade.
	visible = show_on_start
	# The saved game arrives a moment later, and may add a way to carry on.
	save_game.restored.connect(func() -> void:
			if visible and not _started:
				_show_home())
	if visible:
		_show_home()
		UiFade.rise(_card)


func open() -> void:
	var arriving := not visible or UiFade.is_closing(self)
	UiFade.open(self)
	_show_home()
	if arriving:
		UiFade.rise(_card)


func close() -> void:
	_started = true
	UiFade.close(self)


## Opens over a walk. The rest of the interface stays away; `leave` goes back to building.
func pause(leave: Callable) -> void:
	_leave_walk = leave
	var layer := get_parent() as CanvasLayer
	_interface_was = layer.visible
	_hidden.clear()
	for child in layer.get_children():
		if child != self and child is CanvasItem and (child as CanvasItem).visible:
			(child as CanvasItem).hide()
			_hidden.append(child)
	layer.visible = true
	open()


func is_paused() -> bool:
	return _leave_walk.is_valid()


## Goes on with the walk that was paused.
func resume() -> void:
	if not is_paused():
		return
	_end_pause()
	resumed.emit()


func _end_pause() -> void:
	_leave_walk = Callable()
	settings.hide()
	hide()
	(get_parent() as CanvasLayer).visible = _interface_was
	for item in _hidden:
		item.show()
	_hidden.clear()


# Settings opened from the pause menu come back to it.
func _on_settings_closed() -> void:
	if is_paused() and not settings.visible:
		open()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or UiFade.is_closing(self):
		return
	if event.is_action_pressed(&"cancel") and _started:
		close()
	# Nothing reaches the game while the menu is up.
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


func _show_home() -> void:
	if is_paused():
		_show_pause()
		return
	_clear("House Builder", "Build a home you love.")
	# A saved walk stays on offer until you go somewhere else, settings and shop apart.
	var walking := save_game.has_waiting_walk()
	var carry_on := not _started and save_game.was_loaded() and not walking
	if walking:
		_button("Continue your walk", true).pressed.connect(func() -> void:
				close()
				save_game.resume())
	if _started:
		_button("Back to building", not walking).pressed.connect(close)
	elif carry_on:
		_button("Continue", true).pressed.connect(close)
	_button("My Home", not _started and not walking and not carry_on).pressed.connect(func() -> void:
			save_game.forget_walk()
			client.leave()
			close())
	_button("Client work").pressed.connect(_show_clients)
	_button("Career").pressed.connect(_show_career)
	_button("Shop").pressed.connect(func() -> void:
			close()
			shop.open())
	_button("Settings").pressed.connect(func() -> void:
			close()
			UiFade.open(settings))
	if _started:
		_save_button()
	_button("Quit").pressed.connect(save_game.quit_game)


func _save_button() -> void:
	_button("Save game").pressed.connect(func() -> void:
			Toast.say("Game saved." if save_game.save() else "The game could not be saved."))


func _show_pause() -> void:
	_clear("Paused", "Out for a walk.")
	_button("Keep walking", true).pressed.connect(resume)
	_button("Back to building").pressed.connect(func() -> void:
			var leave := _leave_walk
			_end_pause()
			leave.call())
	_button("Settings").pressed.connect(func() -> void:
			UiFade.close(self)
			UiFade.open(settings))
	_save_button()
	_button("Quit").pressed.connect(save_game.quit_game)


## Time played, jobs done and the level reached.
func _show_career() -> void:
	_clear("Career", "Your work so far.")
	var level := client.level()
	var next := client.xp_for_next_level()
	var minutes := int(client.play_seconds() / 60.0)
	_stat("Current level", str(level))
	_stat("Experience", "Top level reached" if next == 0 \
			else "%d of %d to level %d" % [client.xp_in_level(), next, level + 1])
	_stat("Clients completed", str(client.jobs_completed()))
	var levels := client.collection_levels()
	var opened := levels.values().filter(func(at: int) -> bool: return at <= level).size()
	_stat("Furniture collections", "%d of %d open" % [opened, levels.size()])
	_stat("Time played", "%d h %02d min" % [minutes / 60, minutes % 60] if minutes >= 60 \
			else "%d min" % minutes)
	_button("Back").pressed.connect(_show_home)


func _stat(title: String, value: String) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	_column.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	card.add_child(row)
	var name_label := Label.new()
	name_label.text = title
	name_label.theme_type_variation = &"Body"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.theme_type_variation = &"Heading"
	row.add_child(value_label)


func _show_clients() -> void:
	_clear("Client work", "Make one happy to meet the next.")
	_column.custom_minimum_size.x = 780
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	_column.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(470, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(list)
	for brief in client.clients:
		var stars := client.progress.stars(brief)
		var open_to_you := client.is_open(brief)
		var text := "%s    %s" % [brief.display_name, MoneyText.of(brief.budget)]
		if brief.min_plots > 0:
			text += "    %d plots" % brief.min_plots
		if stars > 0:
			text += "    " + "★".repeat(stars) + "☆".repeat(5 - stars) + "   done"
		elif not open_to_you:
			text += "    (locked)"
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 6)
		list.add_child(line)
		var button := _button(text, false, line)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not open_to_you or client.is_finished(brief)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(func() -> void:
				close()
				client.start(brief))
		if client.progress.has_film(brief):
			var watch := _button("Watch build", false, line)
			watch.pressed.connect(func() -> void:
					close()
					client.watch_film(brief))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 260
	side.add_theme_constant_override(&"separation", 8)
	row.add_child(side)
	_random_card(side)
	_button("Back").pressed.connect(_show_home)


## The card beside the list: a made-up client who only asks for what can be done.
func _random_card(side: VBoxContainer) -> void:
	var title := Label.new()
	title.text = "Random client"
	title.theme_type_variation = &"Heading"
	side.add_child(title)
	var about := Label.new()
	about.text = "Someone new, asking only for what your land and items can do. No item to win, but they pay and give experience."
	about.theme_type_variation = &"Caption"
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = 250
	side.add_child(about)
	var shown := VBoxContainer.new()
	shown.add_theme_constant_override(&"separation", 6)
	side.add_child(shown)
	var roll := _button("Find a client", true, side)
	roll.pressed.connect(func() -> void:
			_show_rolled(shown, client.roll_random())
			roll.text = "Find someone else")


func _show_rolled(shown: VBoxContainer, brief: ClientBrief) -> void:
	for child in shown.get_children():
		shown.remove_child(child)
		child.queue_free()
	var name_label := Label.new()
	name_label.text = brief.display_name
	name_label.theme_type_variation = &"Heading"
	name_label.add_theme_color_override(&"font_color", brief.emoji_color.darkened(0.25))
	shown.add_child(name_label)
	var lines := PackedStringArray([brief.story, "Budget %s, about %d plots." % [
			MoneyText.of(brief.budget), brief.min_plots]])
	for need in brief.needs:
		lines.append("•  " + need.text)
	var text := Label.new()
	text.text = "\n".join(lines)
	text.theme_type_variation = &"Body"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 250
	shown.add_child(text)
	var take := _button("Take this job", false, shown)
	take.pressed.connect(func() -> void:
			close()
			client.start(brief))


func _clear(title: String, subtitle: String) -> void:
	# A new page fades in, the same way the menu itself does.
	if visible and is_inside_tree():
		_column.visible = false
		UiFade.open(_column)
	_column.custom_minimum_size.x = 420
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	for entry: Array in [[title, &"Title"], [subtitle, &"Body"]]:
		var label := Label.new()
		label.text = entry[0]
		label.theme_type_variation = entry[1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_column.add_child(label)
	# A little air between the heading and the choices.
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_column.add_child(gap)


func _button(text: String, main := false, parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text
	if main:
		button.theme_type_variation = &"Primary"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 48
	(parent if parent != null else _column).add_child(button)
	return button
