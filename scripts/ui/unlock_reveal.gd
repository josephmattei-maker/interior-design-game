# The moment a new item is yours: rays turn behind its picture, confetti falls and a fanfare plays.
# Several items are shown one after another.
class_name UnlockReveal
extends Control

signal closed

const THEME: Theme = preload("res://data/ui_theme.tres")
const CONFETTI: Array[Color] = [Color(1.0, 0.82, 0.25), Color(0.4, 0.75, 1.0), Color(1.0, 0.5, 0.65),
		Color(0.55, 0.9, 0.55)]

var _items: Array[ItemDef] = []
var _heading := ""
var _picture := TextureRect.new()
var _name := Label.new()
var _title := Label.new()
var _next := Button.new()
var _player := AudioStreamPlayer.new()
var _bits: Array[Dictionary] = []
var _time := 0.0
var _shown := 0


## Call before adding it to the tree.
func setup(items: Array, heading: String) -> void:
	_items.assign(items)
	_heading = heading


func _ready() -> void:
	theme = THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player.bus = &"Effects"
	add_child(_player)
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
	_show_item()


func _process(delta: float) -> void:
	_time += delta
	for bit in _bits:
		bit.speed.y += 380.0 * delta
		bit.at += bit.speed * delta
		bit.turn += bit.spin * delta
	queue_redraw()


func _draw() -> void:
	var middle := size / 2.0 + Vector2(0, -20)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.1, 0.78 * minf(_time * 4.0, 1.0)))
	var grow := minf(_time * 2.5, 1.0)
	for i in 14:
		var angle := _time * 0.5 + i * TAU / 14.0
		draw_colored_polygon(PackedVector2Array([middle,
				middle + Vector2.from_angle(angle - 0.09) * 330.0 * grow,
				middle + Vector2.from_angle(angle + 0.09) * 330.0 * grow]), Color(1.0, 0.85, 0.35, 0.16))
	draw_circle(middle, 135.0 * grow, Color(1.0, 0.95, 0.8, 0.92))
	for bit in _bits:
		draw_set_transform(bit.at, bit.turn)
		draw_rect(Rect2(-5, -3, 10, 6), bit.color)
	draw_set_transform(Vector2.ZERO)


func _show_item() -> void:
	var item := _items[_shown]
	_time = 0.0
	_title.text = _heading
	_name.text = item.display_name
	_picture.texture = item.thumbnail
	_next.text = "Next" if _shown + 1 < _items.size() else "Lovely!"
	_bits.clear()
	for i in 140:
		var side := Vector2.from_angle(randf_range(-PI, 0.0))
		_bits.append({"at": size / 2.0 + Vector2(0, -20), "speed": side * randf_range(150.0, 620.0),
				"turn": randf() * TAU, "spin": randf_range(-9.0, 9.0), "color": CONFETTI[i % 4]})
	_picture.scale = Vector2.ONE * 0.05
	_picture.rotation = -TAU
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	tween.tween_property(_picture, ^"scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(_picture, ^"rotation", 0.0, 0.6).set_trans(Tween.TRANS_BACK)
	_player.stream = Sfx.stream(&"fanfare")
	_player.play()


func _advance() -> void:
	_shown += 1
	if _shown < _items.size():
		_show_item()
	else:
		closed.emit()
