# Messages that pop up in the middle of the screen, drift up a little as they fade in, and leave
# on their own. Anything can say one with Toast.say().
class_name Toast
extends CanvasLayer

@export var theme: Theme = preload("res://data/ui_theme.tres")
## How far a message rises as it appears, in pixels.
@export var rise: float = 18.0
@export var in_seconds: float = 0.22
@export var out_seconds: float = 0.3
## Time on screen: this long, plus reading time for each letter.
@export var base_seconds: float = 1.6
@export var seconds_per_letter: float = 0.035
## Where the message sits, as a share of the screen height from the top.
@export var height_share: float = 0.42

static var _current: Toast


## The camera hides messages so they stay out of the picture.
static func hush(on: bool) -> void:
	if _current != null:
		_current.visible = not on

var _card := PanelContainer.new()
var _label := Label.new()
var _tween: Tween


## Shows a message. A newer one takes the place of the one showing.
static func say(text: String) -> void:
	if _current != null and not text.is_empty():
		_current._show(text)


func _enter_tree() -> void:
	_current = self


func _exit_tree() -> void:
	if _current == self:
		_current = null


func _ready() -> void:
	# Over every panel, the menu included.
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_card.theme = theme
	_card.theme_type_variation = &"Bar"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	add_child(_card)
	_label.theme_type_variation = &"Body"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_label)


func _show(text: String) -> void:
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size = Vector2.ZERO
	_label.text = text
	# Long messages wrap instead of running across the screen.
	if _label.get_minimum_size().x > 560.0:
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.custom_minimum_size.x = 560.0
	_card.visible = true
	_card.reset_size()
	var screen := _card.get_viewport_rect().size
	var at := Vector2((screen.x - _card.size.x) / 2.0, screen.y * height_share).round()
	if _tween != null:
		_tween.kill()
	_card.modulate.a = 0.0
	_card.position = at + Vector2(0.0, rise)
	_tween = create_tween()
	_tween.tween_property(_card, ^"modulate:a", 1.0, in_seconds)
	_tween.parallel().tween_property(_card, ^"position", at, in_seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(base_seconds + seconds_per_letter * text.length())
	_tween.tween_property(_card, ^"modulate:a", 0.0, out_seconds)
	_tween.tween_callback(_card.hide)
