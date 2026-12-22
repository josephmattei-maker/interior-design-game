# The menu over the game: choose your home, your career, the neighborhood, settings, or quit.
# Escape with nothing in hand brings it back as the pause menu, and so does Escape on a walk.
class_name MainMenu
extends Control

## The walk that was paused goes on.
signal resumed

@export var client: ClientMode
@export var settings: SettingsPanel
@export var save_game: SaveGame
## The camera that slowly circles the home behind the start screen.
@export var rig: CameraRig
@export var saves: SavesPanel
## How far the start screen's view sways each way, in degrees.
@export var sway_degrees := 26.0
const SWAY_SPEED := 0.1
@export var show_on_start := true
@export var shade_color := Color(0.09, 0.11, 0.17, 0.55)

var _column := VBoxContainer.new()
var _card := PanelContainer.new()
var _left := Control.new()
var _right := Control.new()
var _fade_right := TextureRect.new()
# True while the first page of the start screen is showing: menu on the right over the town.
var _start_mode := false
var _over_town := false
var _settings_from_start := false
var _sway := 0.0
# The building interface that was put away behind the start screen.
var _start_hidden: Array[CanvasItem] = []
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
	# On the start screen the town shows through, darkening towards the menu on the right.
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.03, 0.05, 0.1, 0.0), Color(0.03, 0.05, 0.1, 0.9)])
	ramp.offsets = PackedFloat32Array([0.35, 1.0])
	var ramp_texture := GradientTexture2D.new()
	ramp_texture.gradient = ramp
	ramp_texture.fill_from = Vector2(0.0, 0.5)
	ramp_texture.fill_to = Vector2(1.0, 0.5)
	_fade_right.texture = ramp_texture
	_fade_right.stretch_mode = TextureRect.STRETCH_SCALE
	_fade_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade_right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_right.visible = false
	add_child(_fade_right)
	var middle := HBoxContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	for side: Control in [_left, _right]:
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(_left)
	middle.add_child(_card)
	middle.add_child(_right)
	_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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


func _process(delta: float) -> void:
	if _over_town and visible and rig != null:
		# A slow sway to and fro rather than a full circle, which would pass behind the houses.
		_sway += delta
		rig.drift(sway_degrees * SWAY_SPEED * cos(_sway * SWAY_SPEED) * delta)
		# Some of it shows itself again as things move, so it is put away each frame.
		_cover_interface(true)


func open() -> void:
	var arriving := not visible or UiFade.is_closing(self)
	UiFade.open(self)
	_show_home()
	if arriving:
		UiFade.rise(_card)


func close() -> void:
	_started = true
	_start_mode = false
	_over_town = false
	if rig != null:
		rig.vista(false)
	_cover_interface(false)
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
	if (is_paused() or _settings_from_start) and not settings.visible:
		_settings_from_start = false
		open()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or UiFade.is_closing(self):
		return
	if event.is_action_pressed(&"cancel") and _started:
		close()
	elif event.is_action_pressed(&"cancel") and _over_town and not _start_mode:
		_show_home()
	# Nothing reaches the game while the menu is up.
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


func _show_home() -> void:
	if is_paused():
		_show_pause()
		return
	_clear("House Builder", "Build a home you love.", not _started)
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
	if not _started:
		_button("New Game").pressed.connect(_show_new_game)
		_button("Load Game").pressed.connect(_show_load)
	_button("Portfolio").pressed.connect(_show_portfolio)
	_button("Replays").pressed.connect(_show_replays)
	_button("Career").pressed.connect(_show_career)
	_button("Settings").pressed.connect(func() -> void:
			if _started:
				close()
			else:
				# Still the start screen when the settings are put away.
				_settings_from_start = true
				UiFade.close(self)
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


# Starting again wipes the career, so it has a page of its own to be sure of.
func _show_new_game() -> void:
	_clear("New game", "Start your career again?")
	var warning := Label.new()
	warning.text = "Your money, stars, land, messages and replays are erased. Your house and saved houses stay."
	warning.theme_type_variation = &"Body"
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(warning)
	_button("Erase and start again", true).pressed.connect(func() -> void:
			save_game.forget_walk()
			client.reset_account()
			client.leave()
			close()
			Toast.say("A fresh start."))
	_button("Back").pressed.connect(_show_home)


## The houses saved from free building; one opens straight away.
func _show_load() -> void:
	_clear("Load game", "Pick a saved house.")
	var files := saves.house_files() if saves != null else PackedStringArray()
	if files.is_empty():
		var none := Label.new()
		none.text = "No saved houses yet."
		none.theme_type_variation = &"Body"
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_column.add_child(none)
	# A long list scrolls, so Back is always in reach.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = mini(files.size(), 7) * 54
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 8)
	scroll.add_child(list)
	if not files.is_empty():
		_column.add_child(scroll)
	for path in files:
		_button(saves.title_of(path), false, list).pressed.connect(func() -> void:
				save_game.forget_walk()
				close()
				saves.open(path))
	_button("Back").pressed.connect(_show_home)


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


func _show_replays() -> void:
	_clear("Replays", "How your clients' houses were built.")
	_column.custom_minimum_size.x = 640
	var page := ReplaysList.new()
	page.client = client
	page.watch.connect(func(brief: ClientBrief) -> void:
			close()
			client.watch_film(brief))
	_column.add_child(page)
	_button("Back").pressed.connect(_show_home)


func _show_portfolio() -> void:
	_clear("Portfolio", "Show your three best. Clients see them.")
	_column.custom_minimum_size.x = 640
	var page := PortfolioList.new()
	page.client = client
	_column.add_child(page)
	_button("Back").pressed.connect(_show_home)


# The start screen's first page sits on the right with no box; every other page is a centred card.
func _set_layout(start: bool) -> void:
	_start_mode = start
	# Every page of the start screen sits over the town view, not just the first.
	_over_town = not _started and not is_paused()
	if rig != null:
		rig.vista(_over_town)
	_fade_right.visible = start
	_cover_interface.call_deferred(_over_town)
	(get_child(0) as ColorRect).visible = not start
	_left.size_flags_stretch_ratio = 3.2 if start else 1.0
	_right.size_flags_stretch_ratio = 1.0 if start else 1.0
	if start:
		_card.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	else:
		_card.remove_theme_stylebox_override(&"panel")


# The build panels stay away while the start screen shows the town.
func _cover_interface(on: bool) -> void:
	if on:
		for child in get_parent().get_children():
			if child != self and child != settings and child is CanvasItem \
					and (child as CanvasItem).visible \
					and not (child is Control and UiFade.is_closing(child)):
				(child as CanvasItem).hide()
				_start_hidden.append(child)
	elif not on:
		for item in _start_hidden:
			# One that the game put away itself in the meantime stays away.
			if is_instance_valid(item) and not (item is Control and UiFade.is_closing(item)):
				item.show()
		_start_hidden.clear()


func _clear(title: String, subtitle: String, start := false) -> void:
	_set_layout(start)
	# A new page fades in, the same way the menu itself does.
	if visible and is_inside_tree():
		_column.visible = false
		UiFade.open(_column)
	_column.custom_minimum_size.x = 480 if start else 420
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	for entry: Array in [[title, &"MenuTitle" if start else &"Title"],
			[subtitle, &"MenuCaption" if start else &"Body"]]:
		var label := Label.new()
		label.text = String(entry[0]).to_upper() if start else entry[0]
		label.theme_type_variation = entry[1]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if start else HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if start else TextServer.AUTOWRAP_OFF
		_column.add_child(label)
	# A little air between the heading and the choices.
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_column.add_child(gap)


func _button(text: String, main := false, parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text.to_upper() if _start_mode else text
	if _start_mode:
		button.theme_type_variation = &"MenuMain" if main else &"Menu"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# A soft slide towards the pointer along with the colour change.
		button.offset_transform_enabled = true
		button.mouse_entered.connect(func() -> void: _nudge(button, 12.0))
		button.mouse_exited.connect(func() -> void: _nudge(button, 0.0))
	elif main:
		button.theme_type_variation = &"Primary"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 44 if _start_mode else 48
	(parent if parent != null else _column).add_child(button)
	return button


func _nudge(button: Button, x: float) -> void:
	var tween := button.create_tween()
	tween.tween_property(button, ^"offset_transform_position:x", x, 0.14) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
