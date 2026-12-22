# Every graphics option: its page, name, how it is shown and its first value. The settings
# screen is built from this list, so a new option is one line here and one line in GraphicsApplier.
class_name GraphicsOptions
extends RefCounted

const PAGES: Array[String] = ["Display", "Lighting", "Image", "Effects"]
const PRESETS: Array[String] = ["Low", "Medium", "High", "Ultra", "Epic"]

## What each preset sets on top of MEDIUM, which is the look the game shipped with.
const MEDIUM := {
	"msaa": 1, "screen_aa": 0, "taa": false, "aniso": 2, "lod": 1.5,
	"scaling": 0, "render_scale": 1.0, "gi": 1, "gi_bounce": 0.5, "reflections": 1,
	"reflection_steps": 48, "ao": 1, "shadow_res": 2, "shadow_soft": 2, "shadow_dist": 2, "fog": 0,
	"sss": 1,
	"bloom": true, "dof": false, "motion_blur": 0.0, "chroma": 0.0, "grain": 0.0, "flare": 0.0,
}
const OVERRIDES := {
	"Low": {"msaa": 0, "screen_aa": 1, "aniso": 1, "lod": 3.0, "scaling": 1, "render_scale": 0.85,
			"gi": 0, "reflections": 0, "ao": 0, "shadow_res": 1, "shadow_soft": 0, "shadow_dist": 0, "sss": 0,
			"bloom": false},
	"Medium": {},
	"High": {"msaa": 1, "aniso": 3, "lod": 1.0, "ao": 2, "reflection_steps": 64, "shadow_soft": 2,
			"sss": 2},
	"Ultra": {"msaa": 1, "screen_aa": 2, "aniso": 4, "lod": 0.5, "gi": 2, "reflections": 2,
			"reflection_steps": 96, "ao": 2, "shadow_res": 2, "shadow_soft": 2, "fog": 2, "sss": 3},
	"Epic": {"msaa": 3, "screen_aa": 2, "taa": true, "aniso": 4, "lod": 0.0, "gi": 3,
			"gi_bounce": 1.0, "reflections": 2, "reflection_steps": 160, "ao": 2, "shadow_res": 3,
			"shadow_soft": 4, "shadow_dist": 3, "fog": 2, "sss": 3, "dof": true, "motion_blur": 0.6,
			"chroma": 0.12, "grain": 0.06, "flare": 0.5},
}

static var _list: Array[Dictionary] = []


## All options in the order they are shown.
static func all() -> Array[Dictionary]:
	if _list.is_empty():
		_build()
	return _list


## The first value of every option.
static func defaults() -> Dictionary:
	var values := {"preset": "Medium"}
	for option in all():
		values[option.key] = option.default
	return values


## The values a preset sets.
static func preset_values(name: String) -> Dictionary:
	var values := MEDIUM.duplicate()
	values.merge(OVERRIDES.get(name, {}), true)
	return values


static func _build() -> void:
	var p := "Display"
	var g := "Window"
	_toggle(p, g, "fullscreen", "Fullscreen", true)
	_choice(p, g, "vsync", "Screen sync", ["Off", "V-Sync", "Adaptive", "Mailbox"], 1,
			"Adaptive is the one for G-Sync and FreeSync screens. Mailbox is triple buffering.")
	_slider(p, g, "max_fps", "Frame rate limit", 0.0, 240.0, 10.0, 0.0, "", 1.0, "Unlimited",
			"Anything under 30 counts as 30.")
	g = "Resolution and sharpness"
	_choice(p, g, "scaling", "Upscaling", ["Native", "Bilinear", "FSR 1.0", "FSR 2.2"], 0,
			"Renders smaller and stretches it back. FSR 1.0 is the spatial one; 2.2 is temporal.")
	_slider(p, g, "render_scale", "Render scale", 0.5, 1.0, 0.05, 1.0, "%", 100.0, "",
			"Below 100% needs an upscaler above.")
	_slider(p, g, "sharpness", "Sharpening", 0.0, 1.0, 0.05, 0.6, "%", 100.0, "",
			"The edge sharpening after FSR, the same job NIS does.")
	_toggle(p, g, "dynamic_res", "Dynamic resolution", false,
			"Lowers the render scale when the frame rate drops and raises it when there is room.")
	_slider(p, g, "target_fps", "Target frame rate", 30.0, 144.0, 5.0, 60.0, " fps")
	_toggle(p, g, "unlimited_fps", "Unlimited frame rate", false,
			"No frame limit and V-Sync off, as fast as the graphics card goes.")
	g = "Smoothing"
	_choice(p, g, "msaa", "MSAA", ["Off", "2x", "4x", "8x"], 1)
	_choice(p, g, "screen_aa", "Screen smoothing", ["Off", "FXAA", "SMAA"], 0,
			"FXAA is cheap and soft. SMAA is sharper.")
	_toggle(p, g, "taa", "TAA", false, "Temporal smoothing. Best when the camera is still.")
	g = "Detail"
	_choice(p, g, "aniso", "Texture filtering", ["Off", "2x", "4x", "8x", "16x"], 2,
			"Anisotropic filtering keeps floors sharp at a slant.")
	_slider(p, g, "lod", "Model simplifying", 0.0, 8.0, 0.5, 1.5, " px", 1.0, "",
			"Level of detail: the bigger the number, the sooner far models get simpler.")
	p = "Lighting"
	g = "Global illumination"
	_choice(p, g, "gi", "Bounced light", ["Off", "Screen-space", "Dynamic", "Path-traced style"], 1,
			"Dynamic is probe based, the Lumen way. Path-traced style adds more bounces.")
	_slider(p, g, "gi_strength", "Bounce strength", 0.2, 2.0, 0.05, 1.0, "×")
	_slider(p, g, "gi_bounce", "Bounce count", 0.0, 1.5, 0.05, 0.5, "×", 1.0, "",
			"Only for Dynamic and Path-traced style.")
	g = "Reflections"
	_choice(p, g, "reflections", "Reflections", ["Off", "Screen-space", "Ray-traced style"], 1,
			"Ray-traced style traces much further and keeps sharp reflections.")
	_slider(p, g, "reflection_steps", "Reflection quality", 16.0, 256.0, 16.0, 48.0, " steps")
	g = "Ambient occlusion"
	_choice(p, g, "ao", "Corner shading", ["Off", "SSAO", "HBAO style"], 1,
			"The soft dark where things meet. HBAO style is the finer, full-size one.")
	_slider(p, g, "ao_strength", "Strength", 0.0, 4.0, 0.1, 2.6, "×")
	_slider(p, g, "ao_radius", "Reach", 0.2, 3.0, 0.1, 1.0, " m")
	g = "Shadows"
	_choice(p, g, "shadow_res", "Shadow sharpness", ["Low", "Medium", "High", "Ultra"], 2)
	_choice(p, g, "shadow_soft", "Shadow edges", ["Hard", "Soft", "Softer", "Softest", "Ultra"], 2)
	_choice(p, g, "shadow_dist", "Shadow distance", ["Low", "Medium", "High", "Ultra"], 2,
			"How far away things still have shadows while walking. Further costs frames.")
	_slider(p, g, "sun_softness", "Sun softness", 0.0, 3.0, 0.1, 1.2, "×")
	g = "Fog and light shafts"
	_choice(p, g, "fog", "Atmosphere", ["Off", "Haze", "Volumetric"], 0,
			"Volumetric fog makes sunbeams through windows. It costs the most of all.")
	_slider(p, g, "fog_density", "Thickness", 0.0, 1.0, 0.05, 0.35, "%", 100.0)
	_slider(p, g, "light_shafts", "Light shafts", 0.0, 4.0, 0.1, 1.2, "×")
	g = "Materials"
	_choice(p, g, "sss", "Subsurface scattering", ["Off", "Low", "Medium", "High"], 1,
			"The glow of light through leaves, wax and skin. Only materials that use it change.")
	p = "Image"
	g = "Colour and range"
	_toggle(p, g, "hdr", "HDR tone mapping", true, "Off clips bright light instead of rolling it off.")
	_toggle(p, g, "auto_exposure", "Auto exposure", false,
			"The picture brightens and dims by itself, like eyes getting used to the light.")
	_choice(p, g, "tonemapper", "Tone mapper", ["Filmic", "ACES", "AgX", "Reinhard"], 1)
	_slider(p, g, "white_point", "White point", 1.0, 16.0, 0.5, 6.0)
	_slider(p, g, "brightness", "Brightness", 0.7, 1.4, 0.01, 1.0, "×")
	_slider(p, g, "contrast", "Contrast", 0.7, 1.5, 0.01, 1.05, "×")
	_slider(p, g, "saturation", "Saturation", 0.5, 1.6, 0.01, 0.98, "×")
	g = "Bloom"
	_toggle(p, g, "bloom", "Bloom", true)
	_slider(p, g, "bloom_strength", "Strength", 0.0, 2.0, 0.05, 1.0, "×")
	_slider(p, g, "bloom_threshold", "Starts at", 0.0, 2.0, 0.05, 1.0, "×")
	g = "Depth of field"
	_toggle(p, g, "dof", "Depth of field", false, "Blurs what is far behind the house.")
	_slider(p, g, "dof_distance", "Focus distance", 5.0, 120.0, 1.0, 45.0, " m")
	_slider(p, g, "dof_amount", "Amount", 0.0, 0.5, 0.01, 0.1, "×")
	g = "Edge blur"
	_slider(p, g, "blur", "Strength", 0.0, 4.0, 0.1, 2.2, "×", 1.0, "", "The miniature look at the top and bottom.")
	_slider(p, g, "blur_band", "Sharp area", 0.05, 0.5, 0.01, 0.26, "%", 200.0)
	_slider(p, g, "blur_center", "Sharp area height", -0.3, 0.3, 0.01, 0.02, "")
	p = "Effects"
	g = "Style"
	_toggle(p, g, "retro", "Retro look", false,
			"Big pixels and few colours, like an old console. Text and menus stay sharp.")
	g = "Camera"
	_slider(p, g, "motion_blur", "Motion blur", 0.0, 1.0, 0.01, 0.0, "%", 100.0, "Off",
			"Smears the picture while the camera moves. 100% is still gentle.")
	_slider(p, g, "chroma", "Chromatic aberration", 0.0, 1.0, 0.05, 0.0, "%", 100.0, "Off",
			"Colour fringes toward the corners.")
	_slider(p, g, "flare", "Lens flare", 0.0, 1.0, 0.05, 0.0, "%", 100.0, "Off",
			"Rings and glow from the sun.")
	g = "Film"
	_slider(p, g, "grain", "Film grain", 0.0, 1.0, 0.05, 0.0, "%", 100.0, "Off")
	_slider(p, g, "vignette", "Vignette", 0.0, 1.0, 0.02, 0.22, "%", 100.0, "Off",
			"Darker corners.")


static func _add(entry: Dictionary) -> void:
	_list.append(entry)


static func _choice(page: String, group: String, key: String, label: String, choices: Array,
		default: int, tip := "") -> void:
	_add({"page": page, "group": group, "key": key, "label": label, "kind": "choice",
			"choices": choices, "default": default, "tip": tip})


static func _toggle(page: String, group: String, key: String, label: String, default: bool,
		tip := "") -> void:
	_add({"page": page, "group": group, "key": key, "label": label, "kind": "toggle",
			"default": default, "tip": tip})


static func _slider(page: String, group: String, key: String, label: String, low: float,
		high: float, step: float, default: float, unit := "", show := 1.0, zero := "",
		tip := "") -> void:
	_add({"page": page, "group": group, "key": key, "label": label, "kind": "slider",
			"min": low, "max": high, "step": step, "default": default, "unit": unit,
			"show": show, "zero": zero, "tip": tip})
