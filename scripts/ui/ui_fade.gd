# Short, clean fades for menus and panels coming and going. Call these instead of show() and
# hide(); a panel on its way out no longer takes clicks.
class_name UiFade
extends RefCounted

const IN_SECONDS := 0.16
const OUT_SECONDS := 0.12
const TWEEN := &"ui_fade"
const CLOSING := &"ui_closing"
## Popups (in the "popup" group) also come up from a little below.
const POPUP := &"popup"
const RISE := 18.0
const RISE_SECONDS := 0.22
const RISE_TWEEN := &"ui_rise"


static func open(control: Control) -> void:
	if control.is_in_group(POPUP) and not control.visible:
		pop(control)
		return
	_stop(control)
	if not control.visible:
		control.modulate.a = 0.0
		control.visible = true
	if control.is_inside_tree():
		_fade(control, 1.0, IN_SECONDS)
	else:
		control.modulate.a = 1.0


## A popup arriving: it fades in from nothing while it moves up into place.
static func pop(control: Control) -> void:
	_stop(control)
	control.modulate.a = 0.0
	control.visible = true
	if control.is_inside_tree():
		_fade(control, 1.0, IN_SECONDS)
		rise(control)
	else:
		control.modulate.a = 1.0


## Only the movement. It moves the drawing, so containers and anchors do not undo it.
static func rise(control: Control) -> void:
	if control.has_meta(RISE_TWEEN):
		(control.get_meta(RISE_TWEEN) as Tween).kill()
	control.offset_transform_enabled = true
	control.offset_transform_position = Vector2(0, RISE)
	var tween := control.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, ^"offset_transform_position", Vector2.ZERO, RISE_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	control.set_meta(RISE_TWEEN, tween)


## True while a panel is fading away.
static func is_closing(control: Control) -> bool:
	return control.get_meta(CLOSING, false)


static func close(control: Control) -> void:
	_stop(control)
	if not control.visible:
		control.modulate.a = 1.0
		return
	if not control.is_visible_in_tree():
		control.visible = false
		control.modulate.a = 1.0
		return
	control.set_meta(CLOSING, true)
	_fade(control, 0.0, OUT_SECONDS).finished.connect(func() -> void:
			control.set_meta(CLOSING, false)
			control.visible = false
			control.modulate.a = 1.0)


static func _fade(control: Control, to: float, seconds: float) -> Tween:
	# Menus work while the game is paused too.
	var tween := control.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, ^"modulate:a", to, seconds).set_trans(Tween.TRANS_SINE)
	control.set_meta(TWEEN, tween)
	return tween


static func _stop(control: Control) -> void:
	control.set_meta(CLOSING, false)
	if control.has_meta(TWEEN):
		(control.get_meta(TWEEN) as Tween).kill()
		control.remove_meta(TWEEN)
