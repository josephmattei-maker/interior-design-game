# The job sheet during a client job: budget bar, checklist and the button to hand the house in.
# Also shows the result.
extends Control

@export var client: ClientMode
## The bar turns amber past this share of the budget, and red past all of it.
@export var warn_share: float = 0.9
@export var good_color := Color(0.28, 0.68, 0.4)
@export var warn_color := Color(0.93, 0.66, 0.16)
@export var over_color := Color(0.86, 0.27, 0.24)

var _sheet := PanelContainer.new()
var _name := Label.new()
var _story := Label.new()
var _money := Label.new()
var _bar := ProgressBar.new()
var _fill := StyleBoxFlat.new()
var _lines := VBoxContainer.new()
var _submit := Button.new()
var _why := Label.new()
var _result := PanelContainer.new()
var _film := Button.new()
var _stars := Label.new()
var _reaction := Label.new()
var _pay := Label.new()
var _notes := Label.new()
var _xp := Label.new()
# What the last job gave, set just before the result is shown.
var _xp_text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_sheet()
	_build_result()
	client.changed.connect(_show)
	client.xp_gained.connect(_on_xp)
	client.rated.connect(_on_rated)
	client.rewarded.connect(_on_rewarded)
	_show(client.brief, client.report)


func _build_sheet() -> void:
	_sheet.position = Vector2(16, 16)
	_sheet.custom_minimum_size.x = 360
	add_child(_sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	_sheet.add_child(column)
	_name.theme_type_variation = &"Heading"
	column.add_child(_name)
	for label: Label in [_story, _why]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 316
		label.theme_type_variation = &"Body"
	column.add_child(_story)
	_money.theme_type_variation = &"Heading"
	column.add_child(_money)
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 12
	_fill.set_corner_radius_all(6)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	column.add_child(_bar)
	column.add_child(_lines)
	column.add_child(_why)
	var row := HBoxContainer.new()
	column.add_child(row)
	_submit.text = "Hand it in"
	_submit.theme_type_variation = &"Primary"
	_submit.focus_mode = Control.FOCUS_NONE
	_submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_submit.pressed.connect(client.submit)
	row.add_child(_submit)
	var leave := Button.new()
	leave.text = "Leave job"
	leave.focus_mode = Control.FOCUS_NONE
	leave.pressed.connect(client.leave)
	row.add_child(leave)


func _build_result() -> void:
	_result.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result.grow_vertical = Control.GROW_DIRECTION_BOTH
	_result.visible = false
	add_child(_result)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	column.custom_minimum_size.x = 420
	_result.add_child(column)
	_stars.add_theme_font_size_override(&"font_size", 56)
	_stars.add_theme_color_override(&"font_color", Color(0.96, 0.7, 0.12))
	_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_stars)
	_reaction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reaction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reaction.custom_minimum_size.x = 420
	column.add_child(_reaction)
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notes.theme_type_variation = &"Body"
	_notes.custom_minimum_size.x = 420
	column.add_child(_notes)
	_pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pay.theme_type_variation = &"Heading"
	_pay.add_theme_color_override(&"font_color", good_color)
	column.add_child(_pay)
	_xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp.theme_type_variation = &"Heading"
	_xp.add_theme_color_override(&"font_color", Color(0.38, 0.36, 0.85))
	column.add_child(_xp)
	_film.text = "Watch the build as a timelapse"
	_film.pressed.connect(func() -> void:
			_result.hide()
			client.watch_timelapse())
	column.add_child(_film)
	var close := Button.new()
	close.text = "Back to my house"
	close.theme_type_variation = &"Primary"
	close.pressed.connect(func() -> void:
			_result.hide())
	column.add_child(close)


func _show(brief: ClientBrief, report: Dictionary) -> void:
	_sheet.visible = brief != null
	if brief == null:
		_result.hide()
		return
	_name.text = brief.display_name
	_name.add_theme_color_override(&"font_color", brief.emoji_color.darkened(0.25))
	_story.text = brief.story
	var cost: int = report.cost
	_money.text = "%s of %s" % [MoneyText.of(cost), MoneyText.of(brief.budget)]
	_bar.max_value = brief.budget
	_bar.value = mini(cost, brief.budget)
	_fill.bg_color = over_color if cost > brief.budget \
			else warn_color if cost >= brief.budget * warn_share else good_color
	for line in _lines.get_children():
		_lines.remove_child(line)
		line.queue_free()
	var wished := false
	for entry: Dictionary in report.lines:
		if not entry.required and not wished:
			wished = true
			_add_line("Would love:", Color(0.45, 0.47, 0.55))
		var count := "  (%d of %d)" % [entry.have, entry.want] if entry.want > 1 else ""
		_add_line(("✓  " if entry.met else "○  ") + entry.text + count,
				good_color if entry.met else Color(0.22, 0.25, 0.32), entry.get("hint", ""))
	_submit.disabled = not report.ready
	_why.text = report.blocked
	_why.visible = not report.ready


## One line of the checklist. A line with a hint gets a small ? button that shows or hides it.
func _add_line(text: String, color: Color, hint := "") -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 316 if hint.is_empty() else 284
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.theme_type_variation = &"Body"
	label.add_theme_color_override(&"font_color", color)
	if hint.is_empty():
		_lines.add_child(label)
		return
	var holder := VBoxContainer.new()
	var row := HBoxContainer.new()
	row.add_child(label)
	var ask := Button.new()
	ask.text = "?"
	ask.tooltip_text = "What do I need?"
	ask.focus_mode = Control.FOCUS_NONE
	ask.custom_minimum_size = Vector2(28, 0)
	row.add_child(ask)
	holder.add_child(row)
	var note := Label.new()
	note.text = hint
	note.visible = false
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 316
	note.theme_type_variation = &"Body"
	note.add_theme_color_override(&"font_color", Color(0.3, 0.42, 0.7))
	holder.add_child(note)
	ask.pressed.connect(func() -> void: note.visible = not note.visible)
	_lines.add_child(holder)


## The promised item gets its own moment, over the result card.
func _on_rewarded(items: Array[ItemDef]) -> void:
	var reveal := UnlockReveal.new()
	reveal.setup(items, "You unlocked a reward!")
	reveal.closed.connect(reveal.queue_free)
	add_child(reveal)


func _on_xp(amount: int, level: int, leveled_up: bool) -> void:
	_xp_text = "+%d XP" % amount
	if leveled_up:
		_xp_text += "   ·   Level %d! More items are open in the shop." % level


func _on_rated(_brief: ClientBrief, stars: int, reaction: String, pay: int,
		notes: PackedStringArray) -> void:
	_stars.text = "★".repeat(stars) + "☆".repeat(5 - stars)
	_reaction.text = reaction
	_notes.text = "\n".join(notes)
	_notes.visible = not notes.is_empty()
	_pay.text = "You earned %s" % MoneyText.of(pay) if pay > 0 else "Nothing more to earn from this one."
	_xp.text = _xp_text
	_film.visible = client.has_timelapse()
	_result.show()
	_result.pivot_offset = _result.size / 2.0
	_result.scale = Vector2.ONE * 0.6
	create_tween().tween_property(_result, ^"scale", Vector2.ONE, 0.35) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
