# The odds and ends of the settings: secret codes, starting the account over and the camera.
class_name MiscPage
extends VBoxContainer

## A code changed how the game looks: the graphics options to set.
signal look_requested(values: Dictionary)
## The camera stiffness slider moved.
signal stiffness_changed(value: float)
## The walking field of view slider moved.
signal fov_changed(value: float)
## The townspeople slider moved.
signal density_changed(value: float)
## The autosave choice changed, in minutes. 0 is off.
signal autosave_changed(minutes: float)

const AUTOSAVE_MINUTES: Array[float] = [0.0, 1.0, 2.0, 5.0, 10.0]

@export var client: ClientMode
## The camera stiffness to start with, and the range of the slider.
@export var stiffness := 1.5
@export var stiffness_range := Vector2(0.3, 4.0)
@export var stiffness_default := 1.5
## Seconds the reset button waits for its second click.
@export var confirm_seconds: float = 4.0

var _code := LineEdit.new()
var _timer_label := Label.new()
var _reset := Button.new()
# True while the answer under the code box says items are unlocked.
var _unlock_shown := false
var _armed := false
var _elapsed := 0.0


func _ready() -> void:
	add_theme_constant_override(&"separation", 12)
	var codes := _card("Codes")
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	codes.add_child(line)
	_code.placeholder_text = "Enter a code"
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.text_submitted.connect(func(_text: String) -> void: _redeem())
	line.add_child(_code)
	var redeem := Button.new()
	redeem.text = "Redeem"
	redeem.theme_type_variation = &"Primary"
	redeem.focus_mode = Control.FOCUS_NONE
	redeem.pressed.connect(_redeem)
	line.add_child(redeem)
	_timer_label.theme_type_variation = &"MoneyChip"
	_timer_label.visible = false
	codes.add_child(_timer_label)
	var account := _card("Account")
	_note(account, "Starts your money, purchases, stars and client houses over. The houses in My Home are kept.")
	_reset.text = "Reset account"
	_reset.theme_type_variation = &"Chip"
	_reset.focus_mode = Control.FOCUS_NONE
	_reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_reset.pressed.connect(_on_reset)
	account.add_child(_reset)
	var camera := _card("Camera")
	_note(camera, "How quickly the camera follows you. Stiff is snappy, slippery glides on after you let go.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	camera.add_child(row)
	var label := Label.new()
	label.text = "Stiffness"
	label.theme_type_variation = &"Body"
	label.custom_minimum_size.x = 120
	row.add_child(label)
	var slider := HSlider.new()
	# The wheel scrolls the page, never the value under the pointer.
	slider.scrollable = false
	slider.min_value = stiffness_range.x
	slider.max_value = stiffness_range.y
	slider.step = 0.05
	slider.value = stiffness
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown := Label.new()
	shown.theme_type_variation = &"Caption"
	shown.custom_minimum_size.x = 56
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shown.text = "%.2f×" % stiffness
	row.add_child(shown)
	slider.value_changed.connect(func(value: float) -> void:
			shown.text = "%.2f×" % value
			stiffness_changed.emit(value))
	var slippery := Button.new()
	slippery.text = "Reset camera"
	slippery.theme_type_variation = &"Chip"
	slippery.focus_mode = Control.FOCUS_NONE
	slippery.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	slippery.pressed.connect(func() -> void: slider.value = stiffness_default)
	camera.add_child(slippery)
	_build_fov()
	_build_town()
	_build_saving()


func _build_town() -> void:
	var card := _card("Town")
	_note(card, "How many people live in the town and walk its streets.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
	var label := Label.new()
	label.text = "Townspeople"
	label.theme_type_variation = &"Body"
	label.custom_minimum_size.x = 120
	row.add_child(label)
	var slider := HSlider.new()
	# The wheel scrolls the page, never the value under the pointer.
	slider.scrollable = false
	slider.max_value = 2.0
	slider.step = 0.1
	slider.value = Townsfolk.density
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown := Label.new()
	shown.theme_type_variation = &"Caption"
	shown.custom_minimum_size.x = 56
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shown.text = "%d%%" % roundi(slider.value * 100.0)
	row.add_child(shown)
	# Applied on letting go: every change makes the town's people again.
	slider.value_changed.connect(func(value: float) -> void:
			shown.text = "%d%%" % roundi(value * 100.0))
	slider.drag_ended.connect(func(_changed: bool) -> void:
			density_changed.emit(slider.value))


func _build_saving() -> void:
	var card := _card("Saving")
	_note(card, "The game also saves when you quit, when a job starts or ends, and with Ctrl + S.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
	var label := Label.new()
	label.text = "Autosave"
	label.theme_type_variation = &"Body"
	label.custom_minimum_size.x = 120
	row.add_child(label)
	var choice := OptionButton.new()
	choice.focus_mode = Control.FOCUS_NONE
	for minutes in AUTOSAVE_MINUTES:
		choice.add_item("Off" if minutes == 0.0 else "Every %d min" % int(minutes))
	choice.select(maxi(AUTOSAVE_MINUTES.find(SaveGame.autosave_minutes), 0))
	choice.item_selected.connect(func(index: int) -> void:
			autosave_changed.emit(AUTOSAVE_MINUTES[index]))
	row.add_child(choice)


func _build_fov() -> void:
	var card := _card("Walking view")
	_note(card, "Field of view while walking through your house. Wider shows more of the room at once.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
	var label := Label.new()
	label.text = "Field of view"
	label.theme_type_variation = &"Body"
	label.custom_minimum_size.x = 120
	row.add_child(label)
	var slider := HSlider.new()
	# The wheel scrolls the page, never the value under the pointer.
	slider.scrollable = false
	slider.min_value = Walkthrough.FOV_RANGE.x
	slider.max_value = Walkthrough.FOV_RANGE.y
	slider.step = 1.0
	slider.value = Walkthrough.fov_choice
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var shown := Label.new()
	shown.theme_type_variation = &"Caption"
	shown.custom_minimum_size.x = 56
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shown.text = "%d°" % int(slider.value)
	row.add_child(shown)
	slider.value_changed.connect(func(value: float) -> void:
			shown.text = "%d°" % int(value)
			fov_changed.emit(value))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var left := client.progress.unlock_seconds_left() if client != null and client.progress != null else 0
	_timer_label.visible = left > 0
	_timer_label.text = "Everything is unlocked: %d:%02d left" % [left / 60, left % 60]
	# The message under the code box must not go on saying items are open once the time is up.
	if _unlock_shown and left <= 0:
		_unlock_shown = false
		Toast.say("The unlock ran out. Items are locked again.")
	if _armed:
		_elapsed += delta
		if _elapsed > confirm_seconds:
			_disarm()


func _redeem() -> void:
	var look := CheatCodes.look_for(_code.text)
	if not look.is_empty():
		look_requested.emit(look)
		Toast.say("The look changed. To go back, use Reset all graphics under My presets.")
		_code.clear()
		return
	Toast.say(CheatCodes.redeem(_code.text, client))
	_unlock_shown = client.progress.unlock_seconds_left() > 0
	_code.clear()


func _on_reset() -> void:
	if not _armed:
		_armed = true
		_elapsed = 0.0
		_reset.text = "Click again to erase everything"
		return
	_disarm()
	client.reset_account()
	_unlock_shown = false
	Toast.say("Account reset. You start again with %s." % MoneyText.of(client.money()))


func _disarm() -> void:
	_armed = false
	_reset.text = "Reset account"


func _card(title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override(&"separation", 10)
	card.add_child(inside)
	var heading := Label.new()
	heading.text = title
	heading.theme_type_variation = &"Heading"
	inside.add_child(heading)
	return inside


func _note(parent: Control, text: String) -> void:
	var note := Label.new()
	note.text = text
	note.theme_type_variation = &"Caption"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)
