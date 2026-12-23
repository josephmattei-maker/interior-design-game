# The counter of a vehicle shop or the home garage: one row for each vehicle, with what that place
# does to it. Buying, painting, tuning, storing and bringing out.
class_name VehiclePanel
extends PanelContainer

signal closed
## Something bought or moved; bring is the vehicle to stand by the garage, or empty.
signal changed(bring: StringName)

var place: StringName
var client: ClientMode
var garage: Garage
## False while the town is moved for a job and the vehicles wait at home.
var about := true

var _wallet := Label.new()
var _list := VBoxContainer.new()
## The rows scroll when there are more than the screen holds, so Done always stays on screen.
var _scroll := ScrollContainer.new()


func _ready() -> void:
	custom_minimum_size = Vector2(680, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var title := Label.new()
	title.text = Shops.NAMES[place]
	title.theme_type_variation = &"Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_wallet.theme_type_variation = &"MoneyChip"
	heading.add_child(_wallet)
	_list.add_theme_constant_override(&"separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_list)
	column.add_child(_scroll)
	var done := Button.new()
	done.text = "Done"
	done.theme_type_variation = &"Primary"
	done.pressed.connect(closed.emit)
	column.add_child(done)
	_fill()


func _fill() -> void:
	_wallet.text = MoneyText.of(client.money())
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var progress := client.progress
	_fit.call_deferred()
	for id in Garage.VEHICLES:
		var owned := garage.owns(progress, id)
		if place != Shops.DEALER and not owned:
			continue
		var card := PanelContainer.new()
		card.theme_type_variation = &"Card"
		_list.add_child(card)
		var column := VBoxContainer.new()
		card.add_child(column)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		column.add_child(row)
		var name_label := Label.new()
		name_label.text = garage.names[id]
		name_label.theme_type_variation = &"Heading"
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		match place:
			Shops.DEALER:
				if owned:
					_note(row, "Yours")
				else:
					_buy(row, "Buy", garage.prices[id], func() -> void:
							progress.set_vehicle(id, "owned", true))
			Shops.PAINT:
				_paint(column, row, id)
			Shops.TUNING:
				for part in Garage.PARTS:
					_tune(column, id, part)
			Shops.GARAGE:
				_keep(row, id)


## Sizes the scrolling list to its rows, up to what leaves room for the heading and Done button.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size.y - 230.0
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, maxf(room, 160.0))


func _paint(column: VBoxContainer, row: HBoxContainer, id: StringName) -> void:
	var picker := ColorPickerButton.new()
	picker.color = garage.paint(client.progress, id)
	picker.edit_alpha = false
	picker.custom_minimum_size = Vector2(90, 34)
	row.add_child(picker)
	var buy := _buy(row, "Paint", garage.paint_price, func() -> void:
			client.progress.set_vehicle(id, "paint", picker.color))
	buy.disabled = true
	picker.color_changed.connect(func(colour: Color) -> void:
			buy.disabled = client.money() < garage.paint_price \
					or colour.is_equal_approx(garage.paint(client.progress, id)))
	_note(column, "Pick a colour, then paint.")


func _tune(column: VBoxContainer, id: StringName, part: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	column.add_child(row)
	var tier := garage.tier(client.progress, id, part)
	var label := "Engine" if part == &"engine" else "Brakes"
	if id == &"bicycle" and part == &"engine":
		label = "Drivetrain"
	_note(row, "%s: tier %d of 3  (%d%%)" % [label, tier,
			roundi(100.0 * garage.strength(client.progress, id, part))]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var price := garage.next_price(client.progress, id, part)
	if price == 0:
		_note(row, "Top tier")
	else:
		_buy(row, "Upgrade", price, func() -> void:
				client.progress.set_vehicle(id, part, tier + 1))


func _keep(row: HBoxContainer, id: StringName) -> void:
	var stored := garage.is_stored(client.progress, id)
	_note(row, "In the garage" if stored else "Out")
	var bring := Button.new()
	bring.text = "Bring here"
	bring.pressed.connect(func() -> void:
			client.progress.set_vehicle(id, "stored", false)
			changed.emit(id)
			_fill())
	if id != &"skateboard" and not about:
		bring.disabled = true
		bring.tooltip_text = "It is at home until the job is done."
		_note(row, "at home")
	row.add_child(bring)
	var store := Button.new()
	store.text = "Store"
	store.disabled = stored
	store.pressed.connect(func() -> void:
			client.progress.set_vehicle(id, "stored", true)
			changed.emit(&"")
			_fill())
	row.add_child(store)


# A button that takes the money, then does the thing.
func _buy(row: HBoxContainer, verb: String, price: int, then: Callable) -> Button:
	var buy := Button.new()
	buy.text = "%s  %s" % [verb, MoneyText.of(price)]
	buy.theme_type_variation = &"Primary"
	buy.custom_minimum_size.x = 160
	buy.disabled = client.money() < price
	buy.pressed.connect(func() -> void:
			if client.spend(price, "Vehicles: %s" % verb):
				then.call()
				changed.emit(&"")
			_fill())
	row.add_child(buy)
	return buy


func _note(into: Control, text: String) -> Label:
	var note := Label.new()
	note.text = text
	note.theme_type_variation = &"Body"
	into.add_child(note)
	return note
