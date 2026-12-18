# A letter from the mailbox, opened on screen: who it is from, what it says and anything inside.
class_name LetterView
extends Control

## The parcel that came with the letter is being opened.
signal parcel_opened
signal closed

const THEME: Theme = preload("res://data/ui_theme.tres")
const INK := Color(0.17, 0.17, 0.22)
const PAPER := Color(0.98, 0.95, 0.87)

var _letter := {}


## {"from", "to", "text"}, with "enclosed" (money) or "gift" (a parcel) if there is one.
func setup(letter: Dictionary) -> void:
	_letter = letter


func _ready() -> void:
	theme = THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var sheet := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(6)
	paper.set_content_margin_all(36)
	paper.shadow_size = 18
	paper.shadow_color = Color(0, 0, 0, 0.35)
	sheet.add_theme_stylebox_override(&"panel", paper)
	sheet.custom_minimum_size.x = 560
	middle.add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	sheet.add_child(column)
	_line(column, "To %s" % _letter.to, 15, HORIZONTAL_ALIGNMENT_LEFT)
	var text := _line(column, _letter.text, 21, HORIZONTAL_ALIGNMENT_LEFT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 488
	_line(column, "— %s" % _letter.from, 19, HORIZONTAL_ALIGNMENT_RIGHT)
	if _letter.has("enclosed"):
		_line(column, "Enclosed: %s" % MoneyText.of(_letter.enclosed), 19, HORIZONTAL_ALIGNMENT_CENTER) \
				.add_theme_color_override(&"font_color", Color(0.13, 0.5, 0.25))
	var button := Button.new()
	button.theme_type_variation = &"Primary"
	button.focus_mode = Control.FOCUS_NONE
	button.text = "Open the parcel" if _letter.has("gift") else "Put it away (E)"
	button.pressed.connect(parcel_opened.emit if _letter.has("gift") else closed.emit)
	column.add_child(button)
	# Slides up out of the envelope.
	modulate.a = 0.0
	sheet.position.y += 40
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.25)


func _line(parent: Control, text: String, size_px: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override(&"font_size", size_px)
	label.add_theme_color_override(&"font_color", INK)
	parent.add_child(label)
	return label
