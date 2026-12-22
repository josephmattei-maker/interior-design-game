# Your saved houses, with a picture of each, down the left side while you build freely. It steps
# aside for client jobs. It starts tucked away, with a small tab on the left edge to bring it out.
# Ctrl + S saves to the house that is open.
class_name SavesPanel
extends PanelContainer

## A short line to show the player.
signal told(text: String)

@export var data: HouseData
@export var controller: BuildController
@export var client: ClientMode
@export var folder := "user://houses"
@export var picture_size := Vector2i(320, 180)
@export var width: float = 300.0
## Room left under the panel for the hint and the floor figures.
@export var bottom_gap: float = 140.0

## The file being worked on, or empty before the first save.
var current := ""

var _list := VBoxContainer.new()
# Whether the player wants it open; a client job hides it either way.
var _wanted := false
# Sticks out of the left edge while the panel is tucked away.
var _tab := Button.new()


func _ready() -> void:
	add_to_group(&"modal_ui")
	set_anchors_preset(Control.PRESET_LEFT_WIDE)
	offset_left = 16.0
	offset_right = 16.0 + width
	offset_top = 16.0
	offset_bottom = -bottom_gap
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_BOTH
	_build_tab()
	# Shown just below, once it is known this is free build, so the list gets filled.
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := Label.new()
	title.text = "My houses"
	title.theme_type_variation = &"Heading"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _button(head, "Hide")
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.theme_type_variation = &"Chip"
	close.pressed.connect(toggle)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 12)
	scroll.add_child(_list)
	var fresh := _button(column, "Save as a new house")
	fresh.theme_type_variation = &"Primary"
	fresh.pressed.connect(save_new)
	client.changed.connect(func(_brief: ClientBrief, _report: Dictionary) -> void: _show_if_free())
	_show_if_free.call_deferred()


# The tab is a neighbour of the panel, so it can show while the panel does not.
func _build_tab() -> void:
	_tab.theme = theme
	_tab.icon = preload("res://assets/icons/houses.svg")
	_tab.tooltip_text = "My houses"
	_tab.focus_mode = Control.FOCUS_NONE
	_tab.custom_minimum_size = Vector2(46, 58)
	_tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tab.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_tab.grow_vertical = Control.GROW_DIRECTION_BOTH
	# Flat against the screen's edge, rounded where it sticks out.
	for state: Array in [["normal", 0.94], ["hover", 1.0], ["pressed", 0.86]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, state[1])
		box.corner_radius_top_right = 14
		box.corner_radius_bottom_right = 14
		box.shadow_color = Color(0, 0, 0, 0.18)
		box.shadow_size = 6
		box.set_content_margin_all(8)
		_tab.add_theme_stylebox_override(state[0], box)
	_tab.visible = false
	_tab.pressed.connect(toggle)
	_slot_in.call_deferred()


# Under the menus and windows, which come after the bars in the screen's draw order.
func _slot_in() -> void:
	add_sibling(_tab)
	var first_window := get_parent().get_node_or_null(^"ShortcutsPanel")
	if first_window != null:
		get_parent().move_child(self, first_window.get_index())
		get_parent().move_child(_tab, first_window.get_index())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"save", false, true):
		save()
		get_viewport().set_input_as_handled()


## Opens or hides the panel. A client job has that side of the screen to itself.
func toggle() -> void:
	if client.brief != null:
		told.emit("Your saved houses are in My Home.")
		return
	_wanted = not _wanted
	_show_if_free()


func _show_if_free() -> void:
	var on := _wanted and client.brief == null
	if on:
		if not visible:
			_fill()
		UiFade.open(self)
	else:
		UiFade.close(self)
	_tab.visible = not _wanted and client.brief == null


func save_new() -> void:
	current = ""
	save()


func save() -> void:
	# A job's house is the client's, not one of yours: only the game is saved.
	if client.brief != null:
		get_tree().call_group(SaveGame.GROUP, &"save")
		told.emit("Game saved.")
		return
	DirAccess.make_dir_recursive_absolute(folder)
	if current.is_empty():
		var number := 1
		while FileAccess.file_exists(_path(number)):
			number += 1
		current = _path(number)
	# The picture is taken before the list is drawn over the view.
	var shown := visible
	var tab_shown := _tab.visible
	visible = false
	_tab.visible = false
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	visible = shown
	_tab.visible = tab_shown
	# Written beside the old file first, so a failed save cannot spoil a good one.
	var temporary := current + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null or not file.store_string(HouseFile.to_text(data)):
		told.emit("Could not save the house.")
		return
	file.close()
	if DirAccess.rename_absolute(temporary, current) != OK:
		told.emit("Could not save the house.")
		return
	if picture != null:
		picture.resize(picture_size.x, picture_size.y, Image.INTERPOLATE_LANCZOS)
		picture.save_png(current.get_basename() + ".png")
	told.emit("Saved %s." % _title(current))
	get_tree().call_group(SaveGame.GROUP, &"save")
	if visible:
		_fill()


## Keeps a house that has nowhere else to go.
func keep_recovered(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("Recovered %d.json" % Time.get_unix_time_from_system())
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out != null:
		out.store_string(text)


## Puts a saved house on the lot. Undo brings back what was there.
func open(path: String) -> void:
	# A saved house is a free build one, so any job is put away first.
	client.leave()
	var edit := HouseFile.to_edit(data, FileAccess.get_file_as_string(path))
	if edit == null:
		told.emit("That save file could not be read.")
		return
	controller.use_tool(null)
	controller.history.commit(edit)
	current = path
	told.emit("Opened %s.  Undo brings back what was here before." % _title(path))


## The saved houses, as file paths, for the start screen's Load Game.
func house_files() -> PackedStringArray:
	var found := PackedStringArray()
	if DirAccess.dir_exists_absolute(folder):
		for file_name in DirAccess.get_files_at(folder):
			if file_name.get_extension() == "json":
				found.append(folder.path_join(file_name))
	return found


## The name shown for a saved house.
func title_of(path: String) -> String:
	return _title(path)


func _fill() -> void:
	for child in _list.get_children():
		child.queue_free()
	var names := DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) \
			else PackedStringArray()
	for file_name in names:
		if file_name.get_extension() != "json":
			continue
		_add_row(folder.path_join(file_name))
	if _list.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "No saved houses yet."
		_list.add_child(empty)


## One saved house: its picture and name open it; the small buttons under it rename or delete it.
func _add_row(path: String) -> void:
	var row := VBoxContainer.new()
	_list.add_child(row)
	var button := _button(row, _title(path))
	button.clip_text = true
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size.y = 180
	var picture := path.get_basename() + ".png"
	if FileAccess.file_exists(picture):
		button.icon = ImageTexture.create_from_image(Image.load_from_file(picture))
		button.expand_icon = true
	button.pressed.connect(open.bind(path))
	var side := HBoxContainer.new()
	row.add_child(side)
	var rename := _button(side, "Rename")
	rename.theme_type_variation = &"Chip"
	rename.pressed.connect(_ask_name.bind(row, button, path))
	var delete := _button(side, "Delete")
	delete.theme_type_variation = &"Chip"
	# Deleting asks once more, so one slip cannot lose a house.
	delete.pressed.connect(func() -> void:
			if delete.text == "Delete":
				delete.text = "Sure?"
			else:
				remove(path))


## Turns the name into a box to type a new one in.
func _ask_name(row: VBoxContainer, button: Button, path: String) -> void:
	if row.has_node(^"NameBox"):
		return
	var box := LineEdit.new()
	box.name = &"NameBox"
	box.text = _title(path)
	box.max_length = 40
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_theme_font_size_override(&"font_size", 22)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.custom_minimum_size.y = 48
	var done := [false]
	# Enter or clicking away keeps the new name, Esc keeps the old one. Either way, only once.
	var finish := func(keep: bool) -> void:
		if done[0]:
			return
		done[0] = true
		if keep and box.text.strip_edges() != _title(path):
			rename(path, box.text)
		else:
			_fill()
	box.text_submitted.connect(func(_text: String) -> void: finish.call(true))
	box.focus_exited.connect(func() -> void: finish.call(true))
	box.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
				finish.call(false)
				get_viewport().set_input_as_handled())
	row.add_child(box)
	row.move_child(box, 0)
	button.hide()
	box.grab_focus.call_deferred()
	box.select_all.call_deferred()


## Gives a house a new name. Names that are empty or already taken are refused.
func rename(path: String, new_name: String) -> void:
	var clean := new_name.strip_edges().validate_filename()
	var target := folder.path_join(clean + ".json")
	if clean.is_empty() or (FileAccess.file_exists(target) and target != path):
		told.emit("Pick a different name.")
		_fill()
		return
	for extension in ["json", "png"]:
		var from: String = path.get_basename() + "." + extension
		if FileAccess.file_exists(from):
			DirAccess.rename_absolute(from, folder.path_join(clean + "." + extension))
	if current == path:
		current = target
	_fill()


func remove(path: String) -> void:
	for extension in ["json", "png"]:
		DirAccess.remove_absolute(path.get_basename() + "." + extension)
	if current == path:
		current = ""
	_fill()


func _path(number: int) -> String:
	return folder.path_join("House %d.json" % number)


func _title(path: String) -> String:
	return path.get_file().get_basename()


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	return button
