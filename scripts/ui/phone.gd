# The phone. A key pulls it up from the bottom of the screen over the street, and it holds the
# things a person out in town needs: messages from clients, jobs and where they are, the portfolio,
# the bank, the map, the garage, the camera and a shortcut to the settings.
class_name Phone
extends Control

signal closed

const WIDTH := 372.0
const HEIGHT := 688.0
const MARGIN := 28.0
const SLIDE_SECONDS := 0.28
const APPS: Array[Array] = [
	[&"messages", "Messages", Color(0.2, 0.74, 0.36)],
	[&"jobs", "Jobs", Color(0.95, 0.56, 0.16)],
	[&"portfolio", "Portfolio", Color(0.6, 0.32, 0.84)],
	[&"bank", "Bank", Color(0.12, 0.58, 0.55)],
	[&"map", "Map", Color(0.22, 0.56, 0.3)],
	[&"garage", "Garage", Color(0.32, 0.4, 0.58)],
	[&"camera", "Camera", Color(0.84, 0.26, 0.32)],
	[&"settings", "Settings", Color(0.46, 0.47, 0.52)],
]
const SCREEN := Color(0.965, 0.96, 0.95)
const COMPASS: PackedStringArray = ["north", "north east", "east", "south east", "south", "south west",
		"west", "north west"]

## While the phone is up the town stands still, when this is on. The Misc settings page sets it.
static var town_waits := false

## Set before it is opened.
var client: ClientMode
var walk: Walkthrough
var visits: Visits
var garage: Garage

var _shade := ColorRect.new()
var _body := PanelContainer.new()
var _screen := PanelContainer.new()
var _status := Label.new()
var _page := &"home"
var _tween: Tween
var _closing := false
var _map: TownMap


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.02, 0.03, 0.07, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_body.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	_body.size = Vector2(WIDTH, HEIGHT)
	var bezel := StyleBoxFlat.new()
	bezel.bg_color = Color(0.09, 0.09, 0.11)
	bezel.set_corner_radius_all(40)
	bezel.set_border_width_all(3)
	bezel.border_color = Color(0.34, 0.35, 0.4)
	bezel.shadow_size = 36
	bezel.shadow_color = Color(0, 0, 0, 0.55)
	bezel.content_margin_left = 12.0
	bezel.content_margin_right = 12.0
	bezel.content_margin_top = 12.0
	bezel.content_margin_bottom = 10.0
	_body.add_theme_stylebox_override(&"panel", bezel)
	add_child(_body)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	_body.add_child(column)
	var bar := HBoxContainer.new()
	bar.custom_minimum_size.y = 20.0
	column.add_child(bar)
	_status.add_theme_font_size_override(&"font_size", 13)
	_status.add_theme_color_override(&"font_color", Color(0.85, 0.87, 0.92))
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_status)
	_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen.clip_contents = true
	column.add_child(_screen)
	var home := Button.new()
	home.flat = true
	home.focus_mode = Control.FOCUS_NONE
	home.custom_minimum_size = Vector2(0.0, 22.0)
	home.tooltip_text = "Home"
	home.pressed.connect(_show_home)
	home.draw.connect(func() -> void:
			home.draw_rect(Rect2(home.size.x / 2.0 - 46.0, home.size.y / 2.0 - 2.5, 92.0, 5.0),
					Color(0.7, 0.72, 0.78), true))
	column.add_child(home)
	resized.connect(_place)
	_show_home()
	_refresh_status()
	_place()
	_slide(true)
	if town_waits and walk != null:
		walk.townsfolk.set_process(false)


func _exit_tree() -> void:
	# The town carries on once the phone is put away, whichever way that happened.
	if is_instance_valid(walk) and is_instance_valid(walk.townsfolk):
		walk.townsfolk.set_process(true)


func _process(_delta: float) -> void:
	_refresh_status()


func _refresh_status() -> void:
	if walk != null:
		_status.text = walk.clock_text()


# Rests at the bottom middle of the screen.
func _place() -> void:
	_body.size = Vector2(WIDTH, HEIGHT)
	_body.position = _rest()


func _rest() -> Vector2:
	return Vector2((size.x - WIDTH) / 2.0, maxf(size.y - HEIGHT - MARGIN, 8.0))


func _slide(up: bool) -> void:
	if _tween != null:
		_tween.kill()
	var hidden := Vector2(_rest().x, size.y + 40.0)
	_body.position = hidden if up else _body.position
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if up else Tween.EASE_IN)
	_tween.tween_property(_body, ^"position", _rest() if up else hidden, SLIDE_SECONDS)
	_tween.tween_property(_shade, ^"color:a", 0.45 if up else 0.0, SLIDE_SECONDS)
	if not up:
		_tween.chain().tween_callback(closed.emit)


## Puts the phone away: it slides down and then this is closed.
func dismiss() -> void:
	if _closing:
		return
	_closing = true
	if _map != null:
		_map.queue_free()
		_map = null
	_slide(false)


## What Escape and the phone key do: step back from an app first, then put the phone away.
func back_or_dismiss(escape: bool) -> void:
	if _map != null:
		_map.queue_free()
		_map = null
	elif _page != &"home" and escape:
		_show_home()
	else:
		dismiss()


func _gui_input(event: InputEvent) -> void:
	# A click on the street beside the phone puts it away.
	if event is InputEventMouseButton and event.pressed and not _closing \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
			and not Rect2(_body.position, _body.size).has_point(event.position):
		dismiss()


# ---- Pages ----

func _clear() -> void:
	for child in _screen.get_children():
		_screen.remove_child(child)
		child.queue_free()


func _paper(colour: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(26)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	_screen.add_theme_stylebox_override(&"panel", style)


func _show_home() -> void:
	_page = &"home"
	_clear()
	_paper(Color(0.12, 0.17, 0.3))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	_screen.add_child(column)
	var top := Control.new()
	top.custom_minimum_size.y = 10.0
	column.add_child(top)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 22)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)
	for app: Array in APPS:
		grid.add_child(_icon_button(app))
	var money := Label.new()
	money.text = MoneyText.of(client.money())
	money.add_theme_font_size_override(&"font_size", 22)
	money.add_theme_color_override(&"font_color", Color(0.75, 0.95, 0.8))
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	column.add_child(money)


func _icon_button(app: Array) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(96.0, 104.0)
	button.pressed.connect(_open_app.bind(app[0]))
	var icon := PhoneIcon.new()
	icon.kind = app[0]
	icon.colour = app[2]
	icon.position = Vector2(16.0, 4.0)
	icon.size = Vector2(PhoneIcon.SIZE, PhoneIcon.SIZE)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var label := Label.new()
	label.text = app[1]
	label.add_theme_font_size_override(&"font_size", 13)
	label.add_theme_color_override(&"font_color", Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0.0, 74.0)
	label.size = Vector2(96.0, 22.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	return button


func _open_app(app: StringName) -> void:
	match app:
		&"map":
			if visits.world.site >= 0:
				Toast.say("There is no town map while you are at a job.")
			else:
				_open_map()
		&"camera":
			walk.start_photo_mode()
		_:
			_show_app(app)


# An app's page: a back button and a title over a scrolling list.
func _show_app(app: StringName) -> void:
	_page = app
	_clear()
	_paper(SCREEN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	_screen.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var back := Button.new()
	back.text = "‹ Home"
	back.theme_type_variation = &"Chip"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_show_home)
	head.add_child(back)
	var title := Label.new()
	title.theme_type_variation = &"Heading"
	title.text = _title_of(app)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	var balance := Control.new()
	balance.custom_minimum_size.x = back.get_combined_minimum_size().x
	head.add_child(balance)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 8)
	scroll.add_child(list)
	match app:
		&"messages":
			_messages(list)
		&"jobs":
			_jobs(list)
		&"portfolio":
			var shown := PortfolioList.new()
			shown.client = client
			shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			list.add_child(shown)
		&"bank":
			_bank(list)
		&"garage":
			_garage(list)
		&"settings":
			_settings(list)


func _title_of(app: StringName) -> String:
	for entry: Array in APPS:
		if entry[0] == app:
			return entry[1]
	return ""


func _note(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"Caption"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 280.0
	return label


func _card() -> VBoxContainer:
	var holder := PanelContainer.new()
	holder.theme_type_variation = &"Card"
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override(&"separation", 4)
	holder.add_child(inside)
	# The caller adds the card's parts to inside, and the card to a list through its parent.
	return inside


func _add_card(list: VBoxContainer, inside: VBoxContainer) -> void:
	list.add_child(inside.get_parent())


func _body_text(text: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"Body"
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 270.0
	return label


# ---- Messages ----

func _messages(list: VBoxContainer) -> void:
	var all := client.progress.messages()
	if all.is_empty():
		list.add_child(_note("Nothing yet. Clients write to you once they have seen their house."))
		return
	for i in range(all.size() - 1, -1, -1):
		var card := _card()
		var from := Label.new()
		from.theme_type_variation = &"Heading"
		from.text = all[i][0]
		card.add_child(from)
		card.add_child(_body_text(all[i][1]))
		_add_card(list, card)


# ---- Jobs ----

func _jobs(list: VBoxContainer) -> void:
	var here := walk.player_spot()
	if client.brief != null and not client.report.is_empty() and visits != null \
			and visits.world.site >= 0:
		_current_job(list)
	var shown := 0
	if visits.world.site >= 0:
		shown = 1
	for call_at in visits.open_calls():
		if call_at.done:
			continue
		shown += 1
		var brief: ClientBrief = call_at.brief
		var card := _card()
		var name_label := Label.new()
		name_label.theme_type_variation = &"Heading"
		name_label.text = brief.display_name if brief != null else "A newcomer"
		card.add_child(name_label)
		if brief != null:
			var stars := client.progress.stars(brief)
			card.add_child(_body_text("Budget %s%s" % [MoneyText.of(brief.budget),
					"" if stars == 0 else "    Your best: %d of 5 stars" % stars]))
			card.add_child(_body_text(brief.story))
		else:
			card.add_child(_body_text("Knock on their door to hear what they want."))
		var spot: Vector2 = call_at.door
		card.add_child(_note("%s, %s" % [_distance(here, spot), "knock at the door to talk"]))
		card.add_child(_waypoint_button(spot))
		_add_card(list, card)
	if shown == 0:
		list.add_child(_note("No one is looking for you right now. Finish a house and new clients come."))
	list.add_child(_note("Houses finished: %d" % client.finished_works().size()))


func _current_job(list: VBoxContainer) -> void:
	var card := _card()
	var title := Label.new()
	title.theme_type_variation = &"Heading"
	title.text = "Now: %s" % client.brief.display_name
	card.add_child(title)
	for line: Dictionary in client.report.get("lines", []):
		if not line.required:
			continue
		var row := _body_text("%s  %s" % ["✓" if line.met else "○", line.text])
		card.add_child(row)
	_add_card(list, card)


func _waypoint_button(spot: Vector2) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"Chip"
	button.focus_mode = Control.FOCUS_NONE
	var set_here := visits != null and visits.waypoint.is_equal_approx(spot)
	button.disabled = visits.world.site >= 0
	button.text = "Clear waypoint" if set_here else "Set waypoint"
	button.pressed.connect(func() -> void:
			visits.set_waypoint(Vector2.INF if set_here else spot)
			_show_app(_page))
	return button


# How far off a place is and which way, in words.
func _distance(from: Vector2, to: Vector2) -> String:
	var way := to - from
	if way.length() < 4.0:
		return "Right here"
	var index := int(round(fposmod(atan2(way.x, -way.y), TAU) / (TAU / 8.0))) % 8
	return "%d m %s" % [roundi(way.length()), COMPASS[index]]


# ---- Bank ----

func _bank(list: VBoxContainer) -> void:
	var balance := Label.new()
	balance.theme_type_variation = &"Title"
	balance.text = MoneyText.of(client.money())
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(balance)
	list.add_child(_note("Balance"))
	var log := client.progress.ledger()
	var earned := 0
	var spent := 0
	for entry: Array in log:
		if int(entry[1]) > 0:
			earned += int(entry[1])
		else:
			spent -= int(entry[1])
	if log.is_empty():
		list.add_child(_note("Nothing in or out yet."))
		return
	list.add_child(_note("Of the last %d: %s in, %s out" % [log.size(), MoneyText.of(earned),
			MoneyText.of(spent)]))
	for i in range(log.size() - 1, -1, -1):
		var row := HBoxContainer.new()
		var what := Label.new()
		what.theme_type_variation = &"Body"
		what.text = log[i][0]
		what.clip_text = true
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		var amount := Label.new()
		amount.theme_type_variation = &"Body"
		var value := int(log[i][1])
		amount.text = ("+" if value > 0 else "") + MoneyText.of(value)
		amount.add_theme_color_override(&"font_color",
				Color(0.1, 0.55, 0.25) if value > 0 else Color(0.75, 0.2, 0.18))
		row.add_child(amount)
		list.add_child(row)


# ---- Garage ----

func _garage(list: VBoxContainer) -> void:
	var here := walk.player_spot()
	var any := false
	for entry: Dictionary in walk.vehicle_list():
		if entry.id == &"skateboard":
			continue
		any = true
		var card := _card()
		var name_label := Label.new()
		name_label.theme_type_variation = &"Heading"
		name_label.text = entry.name
		card.add_child(name_label)
		if entry.stored:
			card.add_child(_note("In the garage. Bring it out at the post by your house."))
		elif not entry.out:
			card.add_child(_note("At home until the job is done."))
		else:
			card.add_child(_note("Parked %s" % _distance(here, entry.at)))
			card.add_child(_waypoint_button(entry.at))
			var call := Button.new()
			call.theme_type_variation = &"Primary"
			call.focus_mode = Control.FOCUS_NONE
			call.text = "Call to me  %s" % MoneyText.of(entry.fee)
			call.disabled = client.money() < entry.fee or entry.driving
			var id: StringName = entry.id
			call.pressed.connect(func() -> void:
					var said := walk.call_vehicle(id)
					_show_app(&"garage")
					Toast.say(said))
			card.add_child(call)
		_add_card(list, card)
	if not any:
		list.add_child(_note("You have no car yet. The vehicle shop across the road sells one."))


# ---- Settings ----

func _settings(list: VBoxContainer) -> void:
	var card := _card()
	var time := Label.new()
	time.theme_type_variation = &"Heading"
	time.text = "Town time  %s" % walk.clock_text()
	card.add_child(time)
	_add_card(list, card)
	var waits := CheckButton.new()
	waits.text = "The town waits while the phone is open"
	waits.theme_type_variation = &"Body"
	waits.focus_mode = Control.FOCUS_NONE
	waits.button_pressed = town_waits
	waits.toggled.connect(func(on: bool) -> void:
			town_waits = on
			walk.townsfolk.set_process(not on)
			Phone.remember_waiting.call(on))
	list.add_child(waits)
	var open := Button.new()
	open.theme_type_variation = &"Primary"
	open.focus_mode = Control.FOCUS_NONE
	open.text = "Open the game settings"
	open.pressed.connect(walk.open_settings)
	list.add_child(open)


## Called when the checkbox changes, so the settings file can keep it. The settings panel sets this.
static var remember_waiting: Callable = func(_on: bool) -> void: pass


# ---- Map ----

func _open_map() -> void:
	if _map != null:
		return
	_map = TownMap.new()
	_map.walk = walk
	_map.visits = visits
	_map.closed.connect(func() -> void:
			if _map != null:
				_map.queue_free()
				_map = null)
	add_child(_map)


## One app icon: a coloured rounded square with a simple picture on it.
class PhoneIcon extends Control:
	const SIZE := 64.0

	var kind: StringName
	var colour := Color.GRAY

	func _draw() -> void:
		var back := StyleBoxFlat.new()
		back.bg_color = colour
		back.set_corner_radius_all(16)
		back.anti_aliasing = true
		draw_style_box(back, Rect2(Vector2.ZERO, size))
		var white := Color(1, 1, 1, 0.96)
		match kind:
			&"messages":
				var bubble := StyleBoxFlat.new()
				bubble.bg_color = white
				bubble.set_corner_radius_all(10)
				draw_style_box(bubble, Rect2(13, 15, 38, 26))
				draw_colored_polygon(PackedVector2Array([Vector2(21, 39), Vector2(21, 51), Vector2(34, 39)]), white)
			&"jobs":
				var bag := StyleBoxFlat.new()
				bag.bg_color = white
				bag.set_corner_radius_all(5)
				draw_style_box(bag, Rect2(13, 24, 38, 27))
				draw_rect(Rect2(24, 16, 16, 12), white, false, 3.0)
				draw_rect(Rect2(13, 35, 38, 3), colour)
			&"portfolio":
				draw_rect(Rect2(14, 15, 36, 34), white, false, 3.5)
				draw_colored_polygon(PackedVector2Array([Vector2(18, 45), Vector2(28, 28), Vector2(35, 38),
						Vector2(40, 32), Vector2(46, 45)]), white)
				draw_circle(Vector2(40, 23), 4.0, white)
			&"bank":
				draw_arc(Vector2(32, 32), 17.0, 0.0, TAU, 40, white, 3.5, true)
				draw_string(ThemeDB.fallback_font, Vector2(23, 41), "$", HORIZONTAL_ALIGNMENT_CENTER, 18, 28, white)
			&"map":
				draw_circle(Vector2(32, 27), 12.0, white)
				draw_colored_polygon(PackedVector2Array([Vector2(21, 33), Vector2(43, 33), Vector2(32, 53)]), white)
				draw_circle(Vector2(32, 27), 5.0, colour)
			&"garage":
				draw_colored_polygon(PackedVector2Array([Vector2(10, 30), Vector2(32, 12), Vector2(54, 30)]), white)
				draw_rect(Rect2(16, 29, 32, 22), white)
				draw_rect(Rect2(25, 35, 14, 16), colour)
			&"camera":
				var shell := StyleBoxFlat.new()
				shell.bg_color = white
				shell.set_corner_radius_all(7)
				draw_style_box(shell, Rect2(11, 21, 42, 28))
				draw_rect(Rect2(24, 15, 16, 8), white)
				draw_circle(Vector2(32, 35), 10.0, colour)
				draw_circle(Vector2(32, 35), 6.0, white)
			&"settings":
				for i in 8:
					var a := TAU * i / 8.0
					draw_line(Vector2(32, 32) + Vector2(cos(a), sin(a)) * 12.0,
							Vector2(32, 32) + Vector2(cos(a), sin(a)) * 21.0, white, 7.0)
				draw_circle(Vector2(32, 32), 15.0, white)
				draw_circle(Vector2(32, 32), 6.0, colour)
