# The shop, opened from the main menu: everything that is not a basic starts locked, and client
# money buys it. Filter by category or search by name.
class_name ShopPanel
extends PanelContainer

## Rows and padlocks built at once, however big the catalog grows.
const ROW_LIMIT := 80
const LOCK_LIMIT := 12

const LOCK_ICON := preload("res://assets/icons/lock.svg")

@export var client: ClientMode

var _category := ""
var _search := LineEdit.new()
var _wallet := Label.new()
var _chips := HFlowContainer.new()
var _list := VBoxContainer.new()
var _count := Label.new()


func _ready() -> void:
	add_to_group(&"modal_ui")
	add_to_group(UiFade.POPUP)
	visible = false
	custom_minimum_size = Vector2(760, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var title := Label.new()
	title.text = "Shop"
	title.theme_type_variation = &"Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_wallet.theme_type_variation = &"MoneyChip"
	heading.add_child(_wallet)
	_search.placeholder_text = "Search the shop…"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: _fill())
	column.add_child(_search)
	_chips.add_theme_constant_override(&"h_separation", 6)
	_chips.add_theme_constant_override(&"v_separation", 6)
	column.add_child(_chips)
	_count.theme_type_variation = &"Caption"
	column.add_child(_count)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 420
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_list)
	var done := Button.new()
	done.text = "Done"
	done.theme_type_variation = &"Primary"
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(UiFade.close.bind(self))
	column.add_child(done)
	# A closed shop is filled when it opens, so money changes cost nothing until then.
	client.wallet_changed.connect(func(_money: int) -> void:
			if visible:
				_fill())
	client.stock_changed.connect(func() -> void:
			if visible:
				_fill())
	client.xp_gained.connect(func(_amount: int, _level: int, _up: bool) -> void:
			if visible:
				_fill())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"cancel"):
		UiFade.close(self)
		get_viewport().set_input_as_handled()


func open() -> void:
	_search.text = ""
	_category = ""
	# Filling takes a moment, long enough to swallow the fade, so the popup arrives after it.
	visible = true
	modulate.a = 0.0
	_fill()
	for i in 2:
		await get_tree().process_frame
	if visible and not UiFade.is_closing(self):
		UiFade.pop(self)


## Everything still waiting to be bought, cheapest first.
func for_sale() -> Array[ItemDef]:
	var items: Array[ItemDef] = []
	for category in _categories():
		items.append_array(Catalog.get_by_category(category).filter(client.is_for_sale))
	items.sort_custom(func(a: ItemDef, b: ItemDef) -> bool:
			return client.unlock_cost(a) < client.unlock_cost(b))
	return items


func _categories() -> Array[String]:
	var found: Array[String] = []
	for item: ItemDef in Catalog.all_items():
		if not found.has(item.category):
			found.append(item.category)
	return found


func _fill() -> void:
	_wallet.text = "%s   ·   Level %d" % [MoneyText.of(client.money()), client.level()]
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()
	var all := for_sale()
	var present: Array[String] = []
	for item in all:
		if not present.has(item.category):
			present.append(item.category)
	_add_chip("All", "")
	for category in present:
		_add_chip(category, category)
	var wanted := _search.text.strip_edges().to_lower()
	var shown := 0
	var locked: Array[ItemDef] = []
	var by_tag: Array[ItemDef] = []
	for item in all:
		if not _category.is_empty() and item.category != _category:
			continue
		if client.level() < client.item_level(item):
			# A search never gives away what is behind a lock.
			if wanted.is_empty():
				locked.append(item)
		elif wanted.is_empty() or item.display_name.to_lower().contains(wanted):
			if shown < ROW_LIMIT:
				_add_row(item)
			shown += 1
		elif Catalog.has_tag(item, wanted):
			by_tag.append(item)
	# Items only a hidden tag finds come after those found by name.
	for item in by_tag:
		if shown < ROW_LIMIT:
			_add_row(item)
		shown += 1
	if wanted.is_empty():
		_add_locks(locked)
	var open_seconds := client.progress.unlock_seconds_left()
	_count.text = "%d items for sale. Basics are free from the start. Level up to open more." % shown
	if shown > ROW_LIMIT:
		_count.text = "%d items for sale, the cheapest %d shown. Search to find the rest." % [shown, ROW_LIMIT]
	if shown == 0 and not locked.is_empty():
		_count.text = "Nothing to buy yet. Level up to open items."
	if open_seconds > 0:
		_count.text = "Everything is unlocked: %d:%02d left." % [open_seconds / 60, open_seconds % 60]
	if shown == 0 and (locked.is_empty() or not wanted.is_empty()):
		var none := Label.new()
		none.text = "Nothing left to buy here." if all.is_empty() else "Nothing matches."
		_list.add_child(none)


func _add_chip(text: String, category: String) -> void:
	var chip := Button.new()
	chip.text = text
	chip.theme_type_variation = &"Chip"
	chip.toggle_mode = true
	chip.focus_mode = Control.FOCUS_NONE
	chip.button_pressed = category == _category
	chip.pressed.connect(func() -> void:
			_category = category
			_fill())
	_chips.add_child(chip)


func _add_row(item: ItemDef) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	_list.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	card.add_child(row)
	var picture := TextureRect.new()
	picture.texture = item.thumbnail
	picture.custom_minimum_size = Vector2(56, 56)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(names)
	var name_label := Label.new()
	name_label.text = item.display_name
	name_label.theme_type_variation = &"Heading"
	names.add_child(name_label)
	var kind := Label.new()
	kind.text = "%s  ·  worth %s" % [item.category, MoneyText.of(item.price)]
	kind.theme_type_variation = &"Caption"
	names.add_child(kind)
	var cost := client.unlock_cost(item)
	var buy := Button.new()
	buy.text = "Buy  %s" % MoneyText.of(cost)
	buy.focus_mode = Control.FOCUS_NONE
	buy.custom_minimum_size.x = 150
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.disabled = client.money() < cost
	buy.theme_type_variation = &"Primary"
	buy.pressed.connect(client.buy.bind(item))
	row.add_child(buy)


## Locked things show only a padlock, with what opens it underneath. Client rewards are among them.
func _add_locks(by_level: Array[ItemDef]) -> void:
	var notes: Array[Array] = []
	# The next few to open are enough.
	# A collection shows as one padlock, not one for each of its pieces.
	var listed: Dictionary[String, bool] = {}
	by_level.sort_custom(func(a: ItemDef, b: ItemDef) -> bool:
			return client.item_level(a) < client.item_level(b))
	for item in by_level:
		if notes.size() >= LOCK_LIMIT:
			break
		var at := client.item_level(item)
		if item.collection.is_empty():
			notes.append(["Level %d" % at, "Opens at level %d." % at])
		elif not listed.has(item.collection):
			listed[item.collection] = true
			notes.append(["%s\nLevel %d" % [item.collection, at],
					"The %s collection opens at level %d." % [item.collection, at]])
	var rewards := client.locked_items()
	var gifts := 0
	for id in rewards:
		if gifts >= LOCK_LIMIT / 2:
			break
		var item := Catalog.get_item(id)
		if item != null and (_category.is_empty() or item.category == _category):
			gifts += 1
			notes.append(["Gift", "Make %s happy to unlock this." % rewards[id]])
	if notes.is_empty():
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	_list.add_child(flow)
	for note: Array in notes:
		var card := PanelContainer.new()
		card.theme_type_variation = &"Card"
		card.custom_minimum_size = Vector2(84, 0)
		card.tooltip_text = note[1]
		flow.add_child(card)
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(column)
		var picture := TextureRect.new()
		picture.texture = LOCK_ICON
		picture.custom_minimum_size = Vector2(40, 40)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(picture)
		var caption := Label.new()
		caption.text = note[0]
		caption.theme_type_variation = &"Caption"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)
