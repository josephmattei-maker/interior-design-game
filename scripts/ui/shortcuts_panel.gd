# Lists every shortcut, with key names read from the Input Map. F1 or the panel button shows it.
class_name ShortcutsPanel
extends PanelContainer

## Input actions to list, with what they do.
const ACTIONS := [
	["select_place", "Select, place, or drag to paint copies"], ["cancel", "Cancel, deselect"],
	["rotate_left", "Turn left 90°"], ["rotate_right", "Turn right 90°"],
	["mirror", "Mirror the selection or what you are placing"],
	["toggle_console", "Command box: playerspeed, fly, cash"],
	["rotation_wheel", "Rotation ring on the selection"], ["keep_wall", "Hold: keep the wall between rooms"],
	["free_place", "Hold: place freely"], ["toggle_snap", "Snapping on or off"],
	["multi_select", "Hold (or Ctrl): add things or rooms to the selection, or drag a box"],
	["raise_item", "Raise the selected window or picture 10 cm"], ["lower_item", "Lower it 10 cm"],
	["delete_selected", "Delete the selection"], ["duplicate", "Copy the selection"],
	["undo", "Undo"], ["redo", "Redo"], ["eyedropper", "Eyedropper: pick up what is under the mouse"],
	["zoom_in", "Zoom in"], ["zoom_out", "Zoom out"], ["camera_rotate_left", "Turn the view left"],
	["camera_rotate_right", "Turn the view right"], ["camera_pan_drag", "Hold and drag: pan"],
	["pan_up", "Pan up"], ["pan_down", "Pan down"], ["pan_left", "Pan left"],
	["pan_right", "Pan right"], ["focus_selected", "Look at the selection"],
	["toggle_view", "Interior or exterior view"], ["toggle_half_walls", "Half walls inside the house on or off"], ["toggle_room_names", "Room names on or off"], ["toggle_grid", "Ground grid on or off"],
	["toggle_help", "This list"], ["save", "Save the house"], ["floor_up", "Go upstairs"], ["floor_down", "Go downstairs"], ["time_of_day", "Day, sunset or night"],
	["toggle_lens", "Miniature lens blur on or off"], ["toggle_interface", "Hide or show the panels"],
	["take_photo", "Save a photo to your Pictures folder"], ["toggle_walkthrough", "Walk through the house and out to the street (again to leave)"], ["interact", "While walking: use what you look at, such as doors, a record player or the mailbox"], ["skateboard", "While walking: hop on or off the skateboard"], ["phone", "While walking: the phone, with your jobs, map, bank, garage and camera"], ["toggle_sound", "Sound on or off"],
]
## Things the Input Map cannot say.
const MOUSE_LINES := [
	["Ctrl + right drag", "Tilt the view"], ["Shift + click a wall (painting)", "Paint the whole room"],
	["W A S D + mouse, Shift", "While walking: move, look around, run"],
	["Space, Ctrl or C", "While walking: jump, hold to crouch"],
	["E by a bike or car", "Get on or off"],
	["W, S, A D, Shift, Space", "On a bike: pedal or throttle, brake or back, steer, sprint, hand brake"],
	["V, R", "On a bike or car: change view, back to the road"],
	["Space, ← →, slider", "In a build timelapse (after handing a house in): play or pause, step back and forth, scrub"],
	["Mouse, hold left button", "At the pool table while walking: aim, build power, let go to shoot"],
	["1 to 9", "Pick the first nine tiles in the panel"], ["Drag a tile into the house", "Place it"],
]

var _list := GridContainer.new()


func _ready() -> void:
	add_to_group(&"modal_ui")
	add_to_group(UiFade.POPUP)
	visible = false
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820, 720)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list.columns = 2
	_list.add_theme_constant_override(&"h_separation", 28)
	scroll.add_child(_list)
	_fill()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_help") \
			or (visible and not UiFade.is_closing(self) and event.is_action_pressed(&"cancel")):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible and not UiFade.is_closing(self):
		UiFade.close(self)
		return
	# Keys can be rebound in the settings, so the list is read again each time.
	_fill()
	UiFade.open(self)


func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for entry: Array in ACTIONS:
		var keys: Array = InputMap.action_get_events(entry[0]).map(key_name)
		_add_line(" or ".join(keys), entry[1])
	for entry: Array in MOUSE_LINES:
		_add_line(entry[0], entry[1])


static func key_name(event: InputEvent) -> String:
	return event.as_text().replace(" (Physical)", "").replace(" - Physical", "") \
			.replace("Mouse Button", "Mouse").trim_suffix(" - All Devices")


func _add_line(keys: String, text: String) -> void:
	for part in [keys, text]:
		var label := Label.new()
		label.text = part
		_list.add_child(label)
