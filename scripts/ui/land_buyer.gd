# Buying land, only while the Land mode from the main menu is on: plots next to yours glow yellow,
# a click on one opens a small prompt asking whether to buy it, and the one under the pointer shows
# its price. Each plot costs a little more than the last. Esc or Done ends the mode.
class_name LandBuyer
extends Control

@export var client: ClientMode
@export var ground: LotGround
@export var grid: GridService
@export var controller: BuildController

var _prompt := PanelContainer.new()
var _question := Label.new()
var _yes := Button.new()
var _tile := GridService.NO_TILE
var _price := Label.new()
var _bar := PanelContainer.new()
var _active := false
# The note about unowned ground stays up until then.
var _refused_until := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_price.theme_type_variation = &"MoneyChip"
	_price.visible = false
	_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_price)
	_build_prompt()
	_build_bar()
	client.land_changed.connect(_refresh)
	client.plots.changed.connect(_refresh)
	controller.land_refused.connect(_on_refused)
	_refresh()


## Starts the land mode: nothing but buying land until it is ended.
func begin() -> void:
	_active = true
	controller.use_tool(null)
	_bar.visible = true
	_refresh()


func end() -> void:
	_active = false
	_close()
	_bar.visible = false
	_price.visible = false
	_refresh()


## The strip at the top that says what the mode is and ends it.
func _build_bar() -> void:
	_bar.visible = false
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 84)
	_bar.theme_type_variation = &"Card"
	add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	_bar.add_child(row)
	var note := Label.new()
	note.text = "Buying land. Click a glowing plot."
	note.theme_type_variation = &"Heading"
	row.add_child(note)
	var done := Button.new()
	done.text = "Done"
	done.theme_type_variation = &"Primary"
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(end)
	row.add_child(done)


func _build_prompt() -> void:
	_prompt.visible = false
	add_child(_prompt)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	_prompt.add_child(column)
	_question.theme_type_variation = &"Heading"
	column.add_child(_question)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	column.add_child(row)
	_yes.theme_type_variation = &"Primary"
	_yes.focus_mode = Control.FOCUS_NONE
	_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yes.pressed.connect(_buy)
	row.add_child(_yes)
	var no := Button.new()
	no.text = "Not now"
	no.focus_mode = Control.FOCUS_NONE
	no.pressed.connect(_close)
	row.add_child(no)


func _process(_delta: float) -> void:
	_price.visible = false
	if not _active or _prompt_up():
		return
	var tile := grid.hovered_tile
	if tile == GridService.NO_TILE or not client.plots.can_buy(tile):
		return
	_price.visible = true
	_price.text = "Land for sale  %s" % MoneyText.of(client.plot_price())
	_price.position = get_viewport().get_mouse_position() + Vector2(18, 18)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	# Only Escape leaves: the right button is for panning the view.
	if event is InputEventKey and event.is_action_pressed(&"cancel"):
		if _prompt_up():
			_close()
		else:
			end()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed(&"select_place") or get_viewport().gui_get_hovered_control() != null:
		return
	var tile := grid.hovered_tile
	if tile != GridService.NO_TILE and client.plots.can_buy(tile):
		_open(tile)
		get_viewport().set_input_as_handled()
	elif _prompt_up():
		_close()


# A prompt on its way out no longer counts.
func _prompt_up() -> bool:
	return _prompt.visible and not UiFade.is_closing(_prompt)


func _open(tile: Vector2i) -> void:
	_tile = tile
	var cost := client.plot_price()
	_question.text = "Buy this plot for %s?" % MoneyText.of(cost)
	_yes.text = "Buy" if client.money() >= cost else "Not enough money"
	_yes.disabled = client.money() < cost
	_prompt.reset_size()
	_prompt.position = ((get_viewport().get_visible_rect().size - _prompt.size) / 2.0).round()
	# Picking another plot with the prompt up only changes what it says.
	if not _prompt_up():
		UiFade.pop(_prompt)
	ground.show_plots(client.plots, true, tile)


func _buy() -> void:
	if client.buy_plot(_tile):
		_close()


func _close() -> void:
	UiFade.close(_prompt)
	_tile = GridService.NO_TILE
	_refresh()


func _refresh() -> void:
	ground.show_plots(client.plots, _active, _tile)


func _on_refused() -> void:
	# A drag over unowned ground refuses many times in a row; once is enough to say it.
	if Time.get_ticks_msec() >= _refused_until:
		Toast.say("That ground is not yours yet. Use Land in the top bar to buy it.")
	_refused_until = Time.get_ticks_msec() + 2500
