# One rounded tile in the panel: picture and name. It floats and grows under the mouse, keeps an
# outline while selected, and can be dragged out into the house.
class_name ItemTile
extends Control

signal chosen(tile: ItemTile)
signal dragged_out(tile: ItemTile)

const SIZE := Vector2(90, 146)
## Set by the panel before setup.
var lift := 4.0
var grow := 1.05
var hover_seconds := 0.12
const DRAG_PIXELS := 10.0
const ACCENT := Color(0.22, 0.44, 0.86)

## The catalog item, or null for the eraser.
var item: ItemDef
var button := Button.new()

var _outline := Panel.new()
var _price := Label.new()
var _tween: Tween
## True for an item that is not owned yet and cannot be placed.
var locked := false
var _selected := false
var _question: PanelContainer
var _dimmed := Color.WHITE
var _pressed_at := Vector2.INF


func setup(new_item: ItemDef, title: String, picture: Control) -> void:
	item = new_item
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.size = SIZE
	button.pivot_offset = SIZE / 2.0
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = title if item == null or item.price == 0 else "%s  ·  %s" % [title, MoneyText.of(item.price)]
	add_child(button)
	picture.position = Vector2(13, 10)
	picture.size = Vector2(64, 64)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(picture)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 12)
	label.add_theme_constant_override(&"line_spacing", -2)
	# Sized after wrapping is on, or a long name stretches the label past the tile.
	label.position = Vector2(4, 78)
	label.theme_type_variation = &"Body"
	label.size = Vector2(SIZE.x - 8, 30)
	label.max_lines_visible = 3
	button.add_child(label)
	_price.text = _price_text()
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price.theme_type_variation = &"Money"
	_price.add_theme_font_size_override(&"font_size", 13)
	_price.position = Vector2(4, 124)
	_price.size = Vector2(SIZE.x - 8, 18)
	_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(_price)
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.set_border_width_all(3)
	outline.border_color = ACCENT
	outline.set_corner_radius_all(12)
	_outline.add_theme_stylebox_override(&"panel", outline)
	_outline.size = SIZE
	_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline.modulate.a = 0.0
	button.add_child(_outline)
	button.mouse_entered.connect(_hover.bind(true))
	button.mouse_exited.connect(_hover.bind(false))
	button.button_down.connect(func() -> void: _pressed_at = button.get_global_mouse_position())
	button.button_up.connect(func() -> void: _pressed_at = Vector2.INF)
	button.pressed.connect(func() -> void: chosen.emit(self))
	button.gui_input.connect(_on_gui_input)


## Shows what it costs to buy the item with client money.
func offer(cost: int, affordable: bool) -> void:
	_price.text = "Buy %s" % MoneyText.of(cost)
	_price.add_theme_color_override(&"font_color",
			Color(0.75, 0.5, 0.05) if affordable else Color(0.75, 0.25, 0.2))
	button.modulate = Color(1, 1, 1, 0.75)
	button.tooltip_text = "%s  ·  %s to buy" % [item.display_name, MoneyText.of(cost)]


func _price_text() -> String:
	if item == null or item.price == 0:
		return ""
	var style := item as StyleItemDef
	return MoneyText.of(item.price) + ("/m²" if style != null else "")


## Covers the tile with "Buy?", a green check and a red cross. The check calls on_yes.
func ask_to_buy(cost: int, on_yes: Callable) -> void:
	if _question != null:
		return
	_question = PanelContainer.new()
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.98, 0.98, 0.96)
	card.set_corner_radius_all(12)
	card.border_color = ACCENT
	card.set_border_width_all(2)
	_question.add_theme_stylebox_override(&"panel", card)
	_question.size = SIZE
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 6)
	_question.add_child(column)
	var ask := Label.new()
	ask.text = "Buy?"
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.theme_type_variation = &"Heading"
	column.add_child(ask)
	var price := Label.new()
	price.text = MoneyText.of(cost)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.theme_type_variation = &"Money"
	column.add_child(price)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	column.add_child(row)
	row.add_child(_answer("✓", Color(0.2, 0.62, 0.3), func() -> void:
			_close_question()
			on_yes.call()))
	row.add_child(_answer("✕", Color(0.82, 0.25, 0.22), _close_question))
	# A tile for sale is dimmed, which would make the question see-through too.
	_dimmed = button.modulate
	button.modulate = Color.WHITE
	button.add_child(_question)


func _answer(text: String, color: Color, action: Callable) -> Button:
	var answer := Button.new()
	answer.text = text
	answer.focus_mode = Control.FOCUS_NONE
	answer.custom_minimum_size = Vector2(34, 34)
	answer.add_theme_color_override(&"font_color", Color.WHITE)
	answer.add_theme_color_override(&"font_hover_color", Color.WHITE)
	answer.add_theme_color_override(&"font_pressed_color", Color.WHITE)
	for state in [&"normal", &"hover", &"pressed"]:
		var fill := StyleBoxFlat.new()
		fill.bg_color = color.lightened(0.12) if state == &"hover" else color
		fill.set_corner_radius_all(17)
		answer.add_theme_stylebox_override(state, fill)
	answer.pressed.connect(action)
	return answer


func _close_question() -> void:
	if _question != null:
		_question.queue_free()
		_question = null
		button.modulate = _dimmed


## Greys the tile out, with a note on how to get it. It can still be clicked to buy.
func lock(why: String) -> void:
	locked = true
	button.modulate = Color(1, 1, 1, 0.4)
	button.tooltip_text = why


func set_selected(on: bool) -> void:
	_selected = on
	_outline.modulate.a = 1.0 if on else 0.0


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _pressed_at != Vector2.INF and item != null \
			and button.get_global_mouse_position().distance_to(_pressed_at) > DRAG_PIXELS:
		_pressed_at = Vector2.INF
		dragged_out.emit(self)


func _hover(over: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(button, ^"position:y", -lift if over else 0.0, hover_seconds)
	_tween.tween_property(button, ^"scale", Vector2.ONE * (grow if over else 1.0), hover_seconds)
	_tween.tween_property(_outline, ^"modulate:a", 1.0 if over or _selected else 0.0, hover_seconds)
