# Short, clean fades for menus and panels coming and going. Call these instead of show() and
# hide(); a panel on its way out no longer takes clicks.
class_name UiFade
extends RefCounted

const IN_SECONDS := 0.16
const OUT_SECONDS := 0.12
const TWEEN := &"ui_fade"
const CLOSING := &"ui_closing"


static func open(control: Control) -> void:
	_stop(control)
	if not control.visible:
		control.modulate.a = 0.0
		control.visible = true
	if control.is_inside_tree():
		_fade(control, 1.0, IN_SECONDS)
	else:
		control.modulate.a = 1.0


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
