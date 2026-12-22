# The settings screen: graphics pages, sound, keys and a misc page, with a list of sections down
# the side. Changes apply at once and are kept in user://settings.cfg.
class_name SettingsPanel
extends PanelContainer

const DEFAULT_STIFFNESS := 1.5

@export var applier: GraphicsApplier
@export var client: ClientMode
@export var rig: CameraRig
@export var file := "user://settings.cfg"

var graphics := GraphicsSettings.new()
var music := 1.0
var effects := 1.0
## How stiff the camera is: high feels snappy, low feels slippery.
var camera_stiffness := DEFAULT_STIFFNESS

const PRESETS_SECTION := "graphics_presets"

var _config := ConfigFile.new()
var _retro: RetroFilter
var _presets := PresetsPage.new()
var _pages: Dictionary[String, Control] = {}
var _tabs: Dictionary[String, Button] = {}
var _graphics_pages: Array[GraphicsPage] = []
var _keys := KeysPage.new()
var _sound: SoundPage
var _content := Control.new()


func _ready() -> void:
	add_to_group(&"modal_ui")
	add_to_group(UiFade.POPUP)
	visible = false
	load_settings()
	_build()


func load_settings() -> void:
	# A first game has no file yet, and that is fine.
	_config.load(file)
	graphics.load_from(_config)
	# The retro look used to be a secret code, kept apart from the graphics options.
	if _config.has_section("codes"):
		graphics.values["retro"] = _config.get_value("codes", "retro", false)
		_config.erase_section("codes")
		graphics.save_to(_config)
		_config.save(file)
	music = _config.get_value("audio", "music", 1.0)
	effects = _config.get_value("audio", "effects", 1.0)
	camera_stiffness = _config.get_value("camera", "stiffness", DEFAULT_STIFFNESS)
	Walkthrough.fov_choice = _config.get_value("walking", "fov", Walkthrough.DEFAULT_FOV)
	SaveGame.autosave_minutes = _config.get_value("saving", "minutes", 2.0)
	Townsfolk.density = _config.get_value("town", "density", 1.0)
	Phone.town_waits = _config.get_value("phone", "waits", false)
	Phone.remember_waiting = func(on: bool) -> void:
		_config.set_value("phone", "waits", on)
		_config.save(file)
	for action: String in _config.get_section_keys("keys") if _config.has_section("keys") else []:
		KeysPage.bind(action, _config.get_value("keys", action))
	_apply()


## Chooses a preset: the options it covers change, and the rest stay.
func use_preset(name: String) -> void:
	graphics.use_preset(name)
	_after_change()


func _apply() -> void:
	applier.apply(graphics.values)
	_show_retro(graphics.values.retro)
	rig.stiffness = camera_stiffness
	for pair: Array in [["Music", music], ["Effects", effects]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), linear_to_db(pair[1]))


func _after_change() -> void:
	graphics.save_to(_config)
	_config.save(file)
	_apply()
	for page in _graphics_pages:
		page.refresh(graphics.values)


func _on_option(key: String, value: Variant) -> void:
	graphics.set_value(key, value)
	_after_change()


func _on_volume(bus: String, value: float) -> void:
	if bus == "Music":
		music = value
	else:
		effects = value
	_config.set_value("audio", bus.to_lower(), value)
	_config.save(file)
	_apply()


func _reset_options(keys: Array) -> void:
	graphics.reset_keys(keys)
	_after_change()


func _on_stiffness(value: float) -> void:
	camera_stiffness = value
	_config.set_value("camera", "stiffness", value)
	_config.save(file)
	_apply()


func _on_fov(value: float) -> void:
	Walkthrough.fov_choice = value
	_config.set_value("walking", "fov", value)
	_config.save(file)


func _reset_sound() -> void:
	_on_volume("Music", 1.0)
	_on_volume("Effects", 1.0)
	_sound.show_volumes(music, effects)


func _reset_keys() -> void:
	InputMap.load_from_project_settings()
	_config.erase_section("keys")
	_config.save(file)
	_keys.refresh()


func _reset_graphics() -> void:
	graphics.reset()
	_after_change()


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _keys.waiting and event.is_action_pressed(&"cancel"):
		UiFade.close(self)
		get_viewport().set_input_as_handled()


func _build() -> void:
	custom_minimum_size = Vector2(1060, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var title := Label.new()
	title.text = "Settings"
	title.theme_type_variation = &"Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var done := Button.new()
	done.text = "Done"
	done.theme_type_variation = &"Primary"
	done.custom_minimum_size.x = 120
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(UiFade.close.bind(self))
	heading.add_child(done)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 18)
	column.add_child(body)
	var nav := VBoxContainer.new()
	nav.custom_minimum_size.x = 170
	nav.add_theme_constant_override(&"separation", 6)
	body.add_child(nav)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.custom_minimum_size = Vector2(820, 600)
	body.add_child(_content)
	var group := ButtonGroup.new()
	_section(nav, "Graphics")
	for page in GraphicsOptions.PAGES:
		var graphics_page := GraphicsPage.new()
		graphics_page.build(page, graphics.values, page == GraphicsOptions.PAGES[0])
		graphics_page.changed.connect(_on_option)
		graphics_page.preset_chosen.connect(use_preset)
		graphics_page.reset_asked.connect(_reset_options)
		_graphics_pages.append(graphics_page)
		_add_page(nav, group, page, graphics_page)
	_presets.save_requested.connect(save_preset)
	_presets.load_requested.connect(load_preset)
	_presets.delete_requested.connect(delete_preset)
	_presets.reset_requested.connect(_reset_graphics)
	_add_page(nav, group, "My presets", _scrolled(_presets))
	_presets.show_presets(preset_names())
	_section(nav, "Game")
	var sound := SoundPage.new()
	sound.build(music, effects)
	sound.volume_changed.connect(_on_volume)
	sound.reset_requested.connect(_reset_sound)
	_sound = sound
	_add_page(nav, group, "Sound", _scrolled(sound))
	_keys.rebound.connect(func(action: String, chosen: Dictionary) -> void:
			_config.set_value("keys", action, chosen)
			_config.save(file))
	_keys.reset_requested.connect(_reset_keys)
	_add_page(nav, group, "Keys", _scrolled(_keys))
	var misc := MiscPage.new()
	misc.client = client
	misc.stiffness = camera_stiffness
	misc.stiffness_default = DEFAULT_STIFFNESS
	misc.stiffness_changed.connect(_on_stiffness)
	misc.fov_changed.connect(_on_fov)
	misc.autosave_changed.connect(func(minutes: float) -> void:
			SaveGame.autosave_minutes = minutes
			_config.set_value("saving", "minutes", minutes)
			_config.save(file))
	misc.density_changed.connect(func(value: float) -> void:
			Townsfolk.density = value
			_config.set_value("town", "density", value)
			_config.save(file))
	misc.look_requested.connect(func(look: Dictionary) -> void:
			graphics.set_values(look)
			_after_change())
	_add_page(nav, group, "Misc", _scrolled(misc))
	show_page(GraphicsOptions.PAGES[0])


## The presets the player saved, by name.
func preset_names() -> PackedStringArray:
	return _config.get_section_keys(PRESETS_SECTION) if _config.has_section(PRESETS_SECTION) \
			else PackedStringArray()


func save_preset(preset_name: String) -> void:
	var values := graphics.values.duplicate()
	values.erase("preset")
	_config.set_value(PRESETS_SECTION, preset_name, values)
	graphics.values["preset"] = preset_name
	_after_change()
	_presets.show_presets(preset_names())


func load_preset(preset_name: String) -> void:
	graphics.use_saved(preset_name, _config.get_value(PRESETS_SECTION, preset_name, {}))
	_after_change()


func delete_preset(preset_name: String) -> void:
	_config.set_value(PRESETS_SECTION, preset_name, null)
	_config.save(file)
	_presets.show_presets(preset_names())


# The retro look: a filter over the picture that leaves text alone.
func _show_retro(on: bool) -> void:
	if on and _retro == null:
		_retro = RetroFilter.new()
		add_child(_retro)
	elif not on and _retro != null:
		_retro.queue_free()
		_retro = null


## Shows one section by name, for example "Misc".
func show_page(name: String) -> void:
	for key in _pages:
		_pages[key].visible = key == name
		_tabs[key].set_pressed_no_signal(key == name)


func _section(nav: Control, text: String) -> void:
	var label := Label.new()
	label.text = text.to_upper()
	label.theme_type_variation = &"Caption"
	nav.add_child(label)


func _add_page(nav: Control, group: ButtonGroup, name: String, page: Control) -> void:
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.add_child(page)
	_pages[name] = page
	var button := Button.new()
	button.text = name
	button.theme_type_variation = &"Segment"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.toggle_mode = true
	button.button_group = group
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(show_page.bind(name))
	_tabs[name] = button
	nav.add_child(button)


func _scrolled(page: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	return scroll
