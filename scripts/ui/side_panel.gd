# The right-hand panel: where things are picked to build. Money and search on top, the groups and
# categories under them, then the item tiles, and a few display switches and the menu buttons at
# the bottom.
extends PanelContainer

## The categories, gathered into four tabs so only a few show at a time.
const GROUPS: Dictionary[String, Array] = {
	"Structure": ["Rooms", "Walls", "Doors and windows", "Stairs", "Floors", "Roof"],
	"Furniture": ["Furniture", "Bedroom", "Kitchen", "Bathroom", "Lighting", "Electronics",
			"Small props", "Decor", "Plants", "Hobbies", "Pets and kids"],
	"Outdoor": ["Garden", "Outdoor", "Alternative rooms"],
	"Colors": ["Wall styles", "Paint"],
}
const STYLE_SHADER := preload("res://assets/shaders/swatch.gdshader")
const ERASER_ICON := preload("res://assets/icons/eraser.svg")
const ORIGINALS := "Originals"

@export var controller: BuildController
@export var house: HouseView
@export var shortcuts: ShortcutsPanel
@export var feedback: BuildFeedback
@export var view: ViewBar
@export var example: ExampleHouse
@export var saves: SavesPanel
@export var client: ClientMode
@export var menu: MainMenu
@export var labels: RoomLabels
## Seconds for the tile under a drag to shrink away as it leaves the panel.
@export var drag_fade_seconds: float = 0.15
## How a tile floats and grows under the mouse.
@export var hover_lift: float = 4.0
@export var hover_scale: float = 1.05
@export var hover_seconds: float = 0.12
## Tiles made at a time; the rest come as you scroll, so a big category opens at once.
@export var tile_batch: int = 60

var _category := "Rooms"
var _group := "Structure"
var _selected: StringName
var _tiles: Array[ItemTile] = []
var _tabs: Dictionary[String, Button] = {}
var _group_tabs: Dictionary[String, Button] = {}
var _chips := HFlowContainer.new()
var _drag_picture: Control
# The job the tiles were last filled for, as locked items differ between jobs.
var _job: ClientBrief

var _search := LineEdit.new()
# Money at or past which the list would gain something for sale, or below which it loses one.
var _gains_at := INF
var _loses_below := 0
var _collections := OptionButton.new()
var _scroll := ScrollContainer.new()
# The collection shown: a name, "" for every one, or ORIGINALS.
var _collection := ""
# What still has no tile.
var _waiting: Array[ItemDef] = []
var _grid := GridContainer.new()
var _palette := ColourPalette.new()
var _roof_panel := RoofPanel.new()
var _scope := HFlowContainer.new()
var _height_panel := HeightPanel.new()
var _note := Label.new()
var _list := VBoxContainer.new()
var _wallet := Label.new()
var _level := Label.new()
# The premium item the player has clicked once and must click again to buy.
var _title := Label.new()
var _example := Button.new()
var _snap := Button.new()

var _half := Button.new()
var _names := Button.new()


func _ready() -> void:
	controller.panel = self
	controller.tool_cleared.connect(_select.bind(&""))
	controller.item_picked.connect(_show_item)
	controller.snapping_changed.connect(_snap.set_pressed_no_signal)
	# The example is only offered while the lot is empty.
	example.data.room_added.connect(_offer_example.unbind(3))
	example.data.room_removed.connect(_offer_example.unbind(3))
	example.data.walls_changed.connect(_offer_example.unbind(2))
	example.data.objects_changed.connect(_offer_example.unbind(2))
	client.changed.connect(_on_job_changed)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	add_child(column)
	_add_header(column)
	_add_tabs(column)
	_title.theme_type_variation = &"Heading"
	column.add_child(_title)
	_collections.focus_mode = Control.FOCUS_NONE
	_collections.tooltip_text = "Show one furniture collection"
	_collections.item_selected.connect(func(index: int) -> void:
			_collection = _collections.get_item_metadata(index)
			_fill())
	column.add_child(_collections)
	_example.text = "Show me an example house"
	_example.focus_mode = Control.FOCUS_NONE
	_example.pressed.connect(func() -> void:
			example.build()
			_example.visible = false)
	column.add_child(_example)
	var scroll := _scroll
	scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: StringName in [&"margin_top", &"margin_left"]:
		margin.add_theme_constant_override(side, 6)
	scroll.add_child(margin)
	var list := _list
	margin.add_child(list)
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	_add_scope(list)
	list.add_child(_grid)
	_palette.visible = false
	_palette.chosen.connect(controller.use_colour)
	_palette.sampling_asked.connect(controller.start_sampling)
	controller.colour.sampled.connect(_palette.show_color)
	list.add_child(_palette)
	_roof_panel.visible = false
	_roof_panel.chosen.connect(controller.set_roof)
	_roof_panel.brush.connect(controller.paint_roof)
	controller.data.roof_changed.connect(func() -> void: _roof_panel.show_options(controller.data.roof))
	list.add_child(_roof_panel)
	_height_panel.visible = false
	_height_panel.chosen.connect(controller.set_wall_height)
	controller.data.heights_changed.connect(_show_heights)
	list.add_child(_height_panel)
	_note.theme_type_variation = &"Body"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(_note)
	_add_footer(column)
	resized.connect(_fit_columns)
	_show_category(_category)
	# The panel fades back in whenever the interface returns, from a walk or from the menu.
	var layer := get_parent() as CanvasLayer
	layer.visibility_changed.connect(func() -> void:
			# Not when the pause menu has hidden the panel and only shows the layer for itself.
			if layer.visible and visible:
				_fade_in(self))


func _fade_in(control: Control) -> void:
	control.visible = false
	UiFade.open(control)


## The money, the level and the search box. The tabs below say what the panel is for.
func _add_header(column: VBoxContainer) -> void:
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 6)
	heading.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(heading)
	_wallet.theme_type_variation = &"MoneyChip"
	_wallet.tooltip_text = "Money from finished client jobs. Spend it on premium items."
	_wallet.mouse_filter = Control.MOUSE_FILTER_STOP
	_wallet.text = MoneyText.of(client.money())
	heading.add_child(_wallet)
	_level.theme_type_variation = &"MoneyChip"
	_level.mouse_filter = Control.MOUSE_FILTER_STOP
	heading.add_child(_level)
	_update_level()
	client.wallet_changed.connect(_update_wallet)
	client.stock_changed.connect(_fill)
	client.xp_gained.connect(func(_amount: int, _now: int, _up: bool) -> void:
			_update_level()
			_fill())
	_search.placeholder_text = "Search everything…   (Ctrl+F)"
	_search.clear_button_enabled = true
	# Escape and Enter leave the box, so the keys go back to building.
	_search.text_submitted.connect(func(_text: String) -> void: _search.release_focus())
	_search.text_changed.connect(func(_text: String) -> void: _fill())
	column.add_child(_search)


func _show_heights() -> void:
	_height_panel.show_heights(controller.data.wall_heights, controller.house.look.wall_height)


func _update_level() -> void:
	_level.text = "Lv %d" % client.level()
	_level.tooltip_text = "Level %d. Jobs give experience, and each level opens more items in the shop." \
			% client.level() if client.xp_for_next_level() == 0 else \
			"Level %d: %d of %d experience to the next level. Jobs give experience, and each level opens more items in the shop." \
			% [client.level(), client.xp_in_level(), client.xp_for_next_level()]


func _update_wallet(money: int) -> void:
	_wallet.text = MoneyText.of(money)
	# Building the tiles again stalls the game, so only when money changes what is listed.
	if money >= _gains_at or money < _loses_below:
		_fill()


# Notes the prices at which money alone would change the list.
func _note_prices(items: Array[ItemDef]) -> void:
	_gains_at = INF
	_loses_below = 0
	var level := client.level()
	for item in items:
		if not client.is_for_sale(item) or level < client.item_level(item):
			continue
		var cost := client.unlock_cost(item)
		if cost > client.money():
			_gains_at = minf(_gains_at, cost)
		else:
			_loses_below = maxi(_loses_below, cost)


func _on_job_changed(brief: ClientBrief, _report: Dictionary) -> void:
	if brief != _job:
		_job = brief
		_fill()


func _unhandled_input(event: InputEvent) -> void:
	# The key presses the buttons, so the two can never disagree.
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed \
			and event.keycode == KEY_F:
		_search.grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_half_walls", false, true):
		_half.button_pressed = not _half.button_pressed
	elif event.is_action_pressed(&"toggle_room_names", false, true):
		_names.button_pressed = not _names.button_pressed
	elif event is InputEventKey and event.pressed and not event.echo \
			and not event.ctrl_pressed and event.keycode >= KEY_1 and event.keycode <= KEY_9:
		var index: int = event.keycode - KEY_1
		if index < _tiles.size() and not _tiles[index].button.disabled:
			_choose(_tiles[index])


func _input(event: InputEvent) -> void:
	# Clicking outside the search box gives the keys back to the game.
	if event is InputEventMouseButton and event.pressed and _search.has_focus() \
			and not _search.get_global_rect().has_point(event.position):
		_search.release_focus()
	elif event.is_action_released(&"select_place") and _drag_picture != null:
		_drag_picture.queue_free()
		_drag_picture = null


func _process(_delta: float) -> void:
	if _drag_picture == null:
		return
	var mouse := get_global_mouse_position()
	_drag_picture.global_position = mouse - _drag_picture.size / 2.0
	var outside := not get_global_rect().has_point(mouse)
	if outside != _drag_picture.get_meta(&"outside"):
		_drag_picture.set_meta(&"outside", outside)
		var tween := _drag_picture.create_tween().set_parallel()
		tween.tween_property(_drag_picture, ^"scale", Vector2.ONE * (0.2 if outside else 1.0),
				drag_fade_seconds)
		tween.tween_property(_drag_picture, ^"modulate:a", 0.0 if outside else 0.9,
				drag_fade_seconds)


func _add_tabs(column: VBoxContainer) -> void:
	var groups := HBoxContainer.new()
	groups.add_theme_constant_override(&"separation", 4)
	column.add_child(groups)
	var group_buttons := ButtonGroup.new()
	for group in GROUPS:
		var tab := _button(groups, group)
		tab.theme_type_variation = &"Segment"
		tab.toggle_mode = true
		tab.button_group = group_buttons
		tab.pressed.connect(_show_group.bind(group))
		_group_tabs[group] = tab
	_chips.add_theme_constant_override(&"h_separation", 6)
	_chips.add_theme_constant_override(&"v_separation", 6)
	column.add_child(_chips)
	var chip_buttons := ButtonGroup.new()
	for group in GROUPS:
		for category: String in GROUPS[group]:
			var tab := Button.new()
			tab.text = category
			tab.theme_type_variation = &"Chip"
			tab.focus_mode = Control.FOCUS_NONE
			tab.toggle_mode = true
			tab.button_group = chip_buttons
			tab.pressed.connect(_show_category.bind(category))
			_chips.add_child(tab)
			_tabs[category] = tab


## Every category, in the order the tabs show them.
func categories() -> Array[String]:
	var all: Array[String] = []
	for group in GROUPS:
		all.append_array(GROUPS[group])
	return all


func _show_group(group: String) -> void:
	_group = group
	_group_tabs[group].button_pressed = true
	for category in _tabs:
		_tabs[category].visible = GROUPS[group].has(category)


func _add_footer(column: VBoxContainer) -> void:
	column.add_child(HSeparator.new())
	var caption := Label.new()
	caption.text = "Display"
	caption.theme_type_variation = &"Caption"
	column.add_child(caption)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 6)
	grid.add_theme_constant_override(&"v_separation", 6)
	column.add_child(grid)
	for pair: Array in [[_half, "Half walls (V)"], [_names, "Room names (B)"],
			[_snap, "Snap to grid (N)"]]:
		var toggle: Button = pair[0]
		toggle.text = pair[1]
		toggle.theme_type_variation = &"Chip"
		toggle.toggle_mode = true
		toggle.focus_mode = Control.FOCUS_NONE
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(toggle)
	_half.button_pressed = true
	_half.toggled.connect(house.set_inner_half_walls)
	_names.button_pressed = labels.always
	_names.toggled.connect(labels.set_always)

	_snap.button_pressed = controller.snapping
	_snap.toggled.connect(controller.set_snapping)
	var row := _row(column)
	row.add_theme_constant_override(&"separation", 6)
	for pair: Array in [["Menu", menu.open], ["Save", saves.save], ["Houses", saves.toggle],
			["Keys (F1)", shortcuts.toggle]]:
		var button := _button(row, pair[0])
		button.theme_type_variation = &"Chip"
		button.pressed.connect(pair[1])


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	return row


func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	return button


func _show_category(category: String) -> void:
	_category = category
	_search.text = ""
	for group in GROUPS:
		if GROUPS[group].has(category):
			_show_group(group)
	_tabs[category].button_pressed = true
	if is_node_ready() and is_visible_in_tree():
		_fade_in(_list)
	if category == "Paint":
		controller.use_colour(_palette.color)
	else:
		controller.stop_colouring()
	if category == "Roof":
		# The roof only shows from outside.
		view.show_exterior(true)
	_fill()


## Fills the grid with the tab's items, or with every item whose name matches the search, then those a hidden tag matches.
func _fill() -> void:
	for tile in _tiles:
		_grid.remove_child(tile)
		tile.queue_free()
	_tiles.clear()
	var wanted := _search.text.strip_edges().to_lower()
	var colours := _category == "Paint" and wanted.is_empty()
	var roofing := _category == "Roof" and wanted.is_empty()
	colours = colours or roofing
	_grid.visible = not colours
	_scope.visible = _category in ["Floors", "Wall styles"] and wanted.is_empty()
	_palette.visible = colours and _category == "Paint"
	_roof_panel.visible = roofing
	_height_panel.visible = _category == "Walls" and wanted.is_empty()
	_show_heights()
	var items: Array[ItemDef] = []
	if wanted.is_empty():
		items = Catalog.get_by_category(_category)
		if _category == "Rooms":
			items.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return _room_order(a) < _room_order(b))
	else:
		# Items whose name matches come first, then those that only a hidden tag finds.
		var by_tag: Array[ItemDef] = []
		for category in categories():
			for item in Catalog.get_by_category(category):
				if item.display_name.to_lower().contains(wanted):
					items.append(item)
				elif Catalog.has_tag(item, wanted):
					by_tag.append(item)
		items.append_array(by_tag)
	var locked := client.locked_items()
	_note_prices(items)
	# Locked things, and things for sale that cannot be afforded yet, stay out of the list.
	items = items.filter(func(item: ItemDef) -> bool:
			return not locked.has(item.id) and (not client.is_for_sale(item) or client.can_afford(item)))
	# A bare [] would not do here: it has no type, which stops the game with an error.
	var none: Array[ItemDef] = []
	_offer_collections(items if wanted.is_empty() else none)
	if wanted.is_empty() and _collections.visible and not _collection.is_empty():
		var name_wanted := "" if _collection == ORIGINALS else _collection
		items = items.filter(func(item: ItemDef) -> bool: return item.collection == name_wanted)
	_waiting = _in_order(items)
	_add_batch()
	_scroll.scroll_vertical = 0
	if _category == "Walls" and wanted.is_empty():
		_add_tile(null, "Delete full wall", _icon(ERASER_ICON))
		_add_tile(null, "Delete wall piece", _icon(ERASER_ICON), &"eraser_fine")
	_title.text = _category if colours else "%s  ·  %d" % [
			_category if wanted.is_empty() else "Search results", _tiles.size() + _waiting.size()]
	_offer_example()
	_note.text = ""
	if _tiles.is_empty() and not colours:
		_note.text = "Nothing matches." if not wanted.is_empty() \
				else "Nothing here yet."
	_fit_columns()


# The plain pieces first, then each collection in the order they open.
func _in_order(items: Array[ItemDef]) -> Array[ItemDef]:
	var plain := items.filter(func(item: ItemDef) -> bool: return item.collection.is_empty())
	var rest := items.filter(func(item: ItemDef) -> bool: return not item.collection.is_empty())
	rest.sort_custom(func(a: ItemDef, b: ItemDef) -> bool:
			return a.level < b.level if a.level != b.level else String(a.id) < String(b.id))
	plain.append_array(rest)
	return plain


## Makes tiles for the next items still waiting.
func _add_batch() -> void:
	for item: ItemDef in _waiting.slice(0, tile_batch):
		_add_tile(item, item.display_name, _picture(item))
		if client.is_for_sale(item):
			_tiles.back().offer(client.unlock_cost(item), true)
	_waiting = _waiting.slice(tile_batch)


func _on_scrolled(value: float) -> void:
	var bar := _scroll.get_v_scroll_bar()
	if not _waiting.is_empty() and value + bar.page > bar.max_value - 300.0:
		_add_batch()


# The list of collections that have something here. It hides when there is nothing to choose.
func _offer_collections(items: Array[ItemDef]) -> void:
	var found: Array[String] = []
	for item in items:
		if not item.collection.is_empty() and not found.has(item.collection):
			found.append(item.collection)
	_collections.visible = not found.is_empty()
	if found.is_empty():
		return
	found.sort()
	if not found.has(_collection) and _collection != ORIGINALS:
		_collection = ""
	_collections.clear()
	for entry: Array in [["All collections", ""], [ORIGINALS, ORIGINALS]]:
		_collections.add_item(entry[0])
		_collections.set_item_metadata(_collections.item_count - 1, entry[1])
	for name_found in found:
		_collections.add_item(name_found)
		_collections.set_item_metadata(_collections.item_count - 1, name_found)
	for i in _collections.item_count:
		if _collections.get_item_metadata(i) == _collection:
			_collections.select(i)


func _offer_example() -> void:
	_example.visible = _category == "Rooms" and _search.text.strip_edges().is_empty() \
			and example.can_build()


## Small before big, and the draw-your-own room last.
func _room_order(item: ItemDef) -> int:
	return 100000 if item.footprint == Vector2i.ZERO else item.footprint.x * item.footprint.y


# A tile without an item is an eraser, told apart by `eraser`.
func _add_tile(item: ItemDef, title: String, picture: Control, eraser := &"eraser") -> void:
	var tile := ItemTile.new()
	tile.set_meta(&"eraser", eraser)
	tile.lift = hover_lift
	tile.grow = hover_scale
	tile.hover_seconds = hover_seconds
	tile.setup(item, title, picture)
	tile.chosen.connect(_choose)
	tile.dragged_out.connect(_drag_out)
	_grid.add_child(tile)
	tile.set_selected(_key_of(tile) == _selected)
	_tiles.append(tile)


# How much a click of a floor covering or wall finish paints.
func _add_scope(list: Control) -> void:
	_scope.add_theme_constant_override(&"h_separation", 6)
	_scope.add_theme_constant_override(&"v_separation", 6)
	list.add_child(_scope)
	var group := ButtonGroup.new()
	for entry: Array in [["Small squares", PaintTool.Scope.SQUARE],
			["Room or wall", PaintTool.Scope.AREA], ["Whole house", PaintTool.Scope.HOUSE]]:
		var button := Button.new()
		button.theme_type_variation = &"Chip"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.text = entry[0]
		button.button_pressed = entry[1] == controller.paint_scope
		button.pressed.connect(controller.set_paint_scope.bind(entry[1]))
		_scope.add_child(button)


func _fit_columns() -> void:
	# What is left of the width after the panel padding, the grid margin and the scroll bar.
	_grid.columns = maxi(1, int((size.x - 62.0 + 8.0) / (ItemTile.SIZE.x + 8.0)))


func _picture(item: ItemDef) -> Control:
	var style := item as StyleItemDef
	if style == null:
		return _icon(item.thumbnail)
	var swatch := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = STYLE_SHADER
	material.set_shader_parameter(&"base_color", style.color)
	material.set_shader_parameter(&"pattern", style.pattern)
	material.set_shader_parameter(&"piece_size", style.piece_size)
	swatch.material = material
	return swatch


func _icon(texture: Texture2D) -> Control:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return picture


func _key_of(tile: ItemTile) -> StringName:
	return tile.get_meta(&"eraser") if tile.item == null else tile.item.id


## Clicking the selected tile again puts its tool away.
func _choose(tile: ItemTile) -> void:
	if tile.item != null and (tile.locked or client.is_for_sale(tile.item)):
		_try_to_buy(tile)
		return
	if _key_of(tile) == _selected:
		_select(&"")
		controller.use_tool(null)
		return
	_select(_key_of(tile))
	if tile.item == null:
		controller.choose_eraser(_selected == &"eraser_fine")
	else:
		controller.choose(tile.item)


## Items for sale ask "Buy?" on their own tile first, so a stray click cannot spend the money.
func _try_to_buy(tile: ItemTile) -> void:
	var item := tile.item
	if client.level() < client.item_level(item):
		Toast.say("%s opens at level %d." % [item.display_name, client.item_level(item)])
		return
	if client.money() < client.unlock_cost(item):
		Toast.say("%s costs %s and you have %s. Finish client jobs to earn more." % [
				item.display_name, MoneyText.of(client.unlock_cost(item)), MoneyText.of(client.money())])
		return
	tile.ask_to_buy(client.unlock_cost(item), func() -> void:
			if client.buy(item):
				Toast.say("Bought %s. It is yours now." % item.display_name))


func _select(key: StringName) -> void:
	_selected = key
	for tile in _tiles:
		tile.set_selected(_key_of(tile) == key)


## Shows the tab and tile of an item picked up with the eyedropper.
func _show_item(id: StringName) -> void:
	_selected = id
	_collection = ""
	_show_category(Catalog.get_item(id).category)
	while not _waiting.is_empty() and not _tiles.any(
			func(tile: ItemTile) -> bool: return _key_of(tile) == id):
		_add_batch()


func _drag_out(tile: ItemTile) -> void:
	# Items still in the shop cannot be dragged out.
	if tile.item != null and (tile.locked or client.is_for_sale(tile.item)):
		return
	_select(_key_of(tile))
	controller.drag_out(tile.item)
	_drag_picture = _picture(tile.item)
	_drag_picture.size = Vector2(64, 64)
	_drag_picture.pivot_offset = Vector2(32, 32)
	_drag_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_picture.top_level = true
	_drag_picture.set_meta(&"outside", false)
	add_child(_drag_picture)
