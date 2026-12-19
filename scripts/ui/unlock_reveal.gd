# The moment a new item is yours: its picture comes up with a short chime.
# Several items are shown one after another.
class_name UnlockReveal
extends Control

signal closed

const THEME: Theme = preload("res://data/ui_theme.tres")
var _items: Array[ItemDef] = []
var _heading := ""
var _picture := TextureRect.new()
var _name := Label.new()
var _title := Label.new()
var _next := Button.new()
var _time := 0.0
var _shown := 0


## Call before adding it to the tree.
func setup(items: Array, heading: String) -> void:
	_items.assign(items)
	_heading = heading


func _ready() -> void:
	add_to_group(&"modal_ui")
	theme = THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for label: Label in [_title, _name]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override(&"font_color", Color.WHITE)
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override(&"outline_size", 8)
		label.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_title.add_theme_font_size_override(&"font_size", 40)
	_title.offset_top = -230
	_title.offset_bottom = -170
	_name.add_theme_font_size_override(&"font_size", 30)
	_name.offset_top = 130
	_name.offset_bottom = 180
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.set_anchors_preset(Control.PRESET_CENTER)
	_picture.offset_left = -110
	_picture.offset_right = 110
	_picture.offset_top = -130
	_picture.offset_bottom = 90
	_picture.pivot_offset = Vector2(110, 110)
	add_child(_picture)
	_next.theme_type_variation = &"Primary"
	_next.set_anchors_preset(Control.PRESET_CENTER)
	_next.offset_left = -110
	_next.offset_right = 110
	_next.offset_top = 200
	_next.offset_bottom = 248
	_next.pressed.connect(_advance)
	add_child(_next)
	for child: Control in [_title, _name, _picture, _next]:
		UiFade.rise(child)
	_show_item()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.1, 0.78 * minf(_time * 4.0, 1.0)))
	draw_circle(size / 2.0 + Vector2(0, -20), 135.0,
			Color(0.95, 0.94, 0.91, 0.95 * minf(_time * 4.0, 1.0)))


func _show_item() -> void:
	var item := _items[_shown]
	_time = 0.0
	_title.text = _heading
	_name.text = item.display_name
	_picture.texture = item.thumbnail
	_next.text = "Next" if _shown + 1 < _items.size() else "Lovely!"
	_picture.modulate.a = 0.0
	create_tween().tween_property(_picture, ^"modulate:a", 1.0, 0.35)
	get_tree().call_group(&"ui_sounds", &"reward")


func _advance() -> void:
	_shown += 1
	if _shown < _items.size():
		_show_item()
	else:
		closed.emit()
