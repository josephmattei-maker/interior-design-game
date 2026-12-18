# The graphics choices as a plain list of values, kept in the settings file.
class_name GraphicsSettings
extends RefCounted

const SECTION := "graphics"

var values: Dictionary = GraphicsOptions.defaults()


## Reads what was saved. Missing or wrongly typed values keep their first value.
func load_from(config: ConfigFile) -> void:
	for key: String in values:
		var saved: Variant = config.get_value(SECTION, key, values[key])
		if typeof(saved) == typeof(values[key]):
			values[key] = saved
		elif typeof(values[key]) == TYPE_FLOAT and saved is int:
			values[key] = float(saved)


func save_to(config: ConfigFile) -> void:
	for key: String in values:
		config.set_value(SECTION, key, values[key])


## A change by hand makes the set of options custom.
func set_value(key: String, value: Variant) -> void:
	values[key] = value
	# The retro look sits on top of any preset, so it leaves the preset as it was.
	if key != "preset" and key != "retro":
		values["preset"] = "Custom"


func use_preset(name: String) -> void:
	values.merge(GraphicsOptions.preset_values(name), true)
	values["preset"] = name


## Sets several options at once, as a hand change.
func set_values(changes: Dictionary) -> void:
	values.merge(changes, true)
	values["preset"] = "Custom"


## Takes on a preset the player saved. Options it does not know, or of the wrong type, are left.
func use_saved(name: String, saved: Dictionary) -> void:
	values = GraphicsOptions.defaults()
	for key: String in values:
		var value: Variant = saved.get(key)
		if typeof(value) == typeof(values[key]):
			values[key] = value
	values["preset"] = name


## Puts some options back to their standard values.
func reset_keys(keys: Array) -> void:
	var standard := GraphicsOptions.defaults()
	for key: String in keys:
		values[key] = standard[key]
	values["preset"] = "Custom"


func reset() -> void:
	values = GraphicsOptions.defaults()
