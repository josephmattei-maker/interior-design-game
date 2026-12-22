# The key list of the settings: click a key, press a new one. Escape gives up.
class_name KeysPage
extends VBoxContainer

## A key was chosen for an action.
signal rebound(action: String, chosen: Dictionary)
## The reset button was pressed.
signal reset_requested

## Only used on foot, so they may share a key with a building action.
const WALK_ONLY: Array[StringName] = [&"interact", &"phone"]

var _waiting_for: StringName
var _grid := GridContainer.new()

var waiting: bool:
	get:
		return not _waiting_for.is_empty()


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	var top := HBoxContainer.new()
	add_child(top)
	var note := Label.new()
	note.text = "Click a key, then press the new one. Escape gives up."
	note.theme_type_variation = &"Caption"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(note)
	var reset := Button.new()
	reset.text = "Reset all keys"
	reset.theme_type_variation = &"Chip"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(reset_requested.emit)
	top.add_child(reset)
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 16)
	_grid.add_theme_constant_override(&"v_separation", 6)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_grid)
	_fill()


func _input(event: InputEvent) -> void:
	if not waiting or not event is InputEventKey or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	# Escape gives up. A modifier alone waits for the key it goes with.
	if key.keycode == KEY_ESCAPE:
		_waiting_for = &""
	elif key.keycode not in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
		var chosen := {"code": key.physical_keycode, "ctrl": key.ctrl_pressed,
				"shift": key.shift_pressed, "alt": key.alt_pressed}
		bind(_waiting_for, chosen)
		rebound.emit(String(_waiting_for), chosen)
		_waiting_for = &""
	_fill()


## Gives an action a new key, keeping any mouse buttons it has. An action that already had that key
## takes over the old one, so two never share a key. Returns those moved ones as action: chosen.
static func bind(action: StringName, chosen: Dictionary) -> Dictionary:
	var moved := {}
	if not InputMap.has_action(action):
		return moved
	var old: InputEventKey = null
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			if old == null:
				old = event
			InputMap.action_erase_event(action, event)
	var key := InputEventKey.new()
	key.physical_keycode = chosen.code
	key.ctrl_pressed = chosen.ctrl
	key.shift_pressed = chosen.shift
	key.alt_pressed = chosen.alt
	InputMap.action_add_event(action, key)
	if old == null:
		return moved
	for entry: Array in ShortcutsPanel.ACTIONS:
		var other := StringName(entry[0])
		if other == action or not InputMap.has_action(other) or (other in WALK_ONLY) != (action in WALK_ONLY):
			continue
		for event in InputMap.action_get_events(other):
			if event is InputEventKey and _chosen(event) == chosen:
				InputMap.action_erase_event(other, event)
				InputMap.action_add_event(other, old.duplicate())
				moved[String(other)] = _chosen(old)
	return moved


static func _chosen(key: InputEventKey) -> Dictionary:
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	return {"code": int(code), "ctrl": key.ctrl_pressed, "shift": key.shift_pressed,
			"alt": key.alt_pressed}


## Shows the keys as they are now, for example after a reset.
func refresh() -> void:
	_fill()


func _fill() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for entry: Array in ShortcutsPanel.ACTIONS:
		var names := PackedStringArray()
		var rebindable := true
		for event in InputMap.action_get_events(entry[0]):
			rebindable = rebindable and event is InputEventKey
			names.append(ShortcutsPanel.key_name(event))
		if not rebindable:
			continue
		var label := Label.new()
		label.text = entry[1]
		label.theme_type_variation = &"Body"
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.custom_minimum_size.x = 340
		_grid.add_child(label)
		var button := Button.new()
		button.text = "press a key…" if _waiting_for == entry[0] else " or ".join(names)
		button.theme_type_variation = &"Chip"
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.x = 200
		var action: String = entry[0]
		button.pressed.connect(func() -> void:
				_waiting_for = action
				_fill())
		_grid.add_child(button)
