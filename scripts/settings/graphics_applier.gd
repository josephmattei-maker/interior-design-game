# Puts a set of graphics values onto the screen: the window, the 3D picture, the light, the
# colours and the lens. It only applies; GraphicsSettings keeps the values.
class_name GraphicsApplier
extends Node

@export var world: WorldEnvironment
@export var camera: Camera3D
@export var sun: DirectionalLight3D
## The lens layer: its shader gets the blur, grain, fringes, motion blur and flare.
@export var lens: ColorRect
## Walking, which closes rooms in and needs different bounced light and longer shadows.
@export var walkthrough_path: NodePath = ^"../Walkthrough"

## Full motion blur is only this much of the raw amount, so even 100% is gentle.
const MOTION_SCALE := 0.05
const LOWEST_FPS_LIMIT := 30
## The "Bounce count" slider is scaled by this, so even its top stays stable.
const BOUNCE_FEEDBACK := 0.3
## Meters of shadows on a walk for each "Shadow distance" choice.
const SHADOW_DISTANCES: Array[float] = [30.0, 60.0, 120.0, 250.0]
const SHADOW_SIZES: Array[int] = [1024, 2048, 4096, 8192]
## Soft shadow filter levels the "Shadow edges" choices stand for.
const SHADOW_SOFTNESS: Array[int] = [0, 2, 3, 4, 5]
const TONEMAPPERS: Array[int] = [Environment.TONE_MAPPER_FILMIC, Environment.TONE_MAPPER_ACES,
		Environment.TONE_MAPPER_AGX, Environment.TONE_MAPPER_REINHARDT]

var _dynamic := DynamicResolution.new()
var _attributes := CameraAttributesPractical.new()
var _dof_range := 45.0
var _walking := false
var _values := {}
# The sun as it was before a walk.
var _sun_distance := 0.0
var _sun_mode := DirectionalLight3D.SHADOW_ORTHOGONAL


func _ready() -> void:
	_dynamic.viewport = get_viewport()
	add_child(_dynamic)
	var walkthrough := get_node_or_null(walkthrough_path) as Walkthrough
	if walkthrough != null:
		walkthrough.active_changed.connect(_on_walk_changed)


## Keeps the far blur behind the house however far the camera is zoomed.
func _process(_delta: float) -> void:
	if camera != null:
		_attributes.dof_blur_far_distance = camera.position.length() + _dof_range
		_attributes.dof_blur_far_transition = maxf(_dof_range, 1.0)


# The light is put on again for the walk, or for coming back from it.
func _on_walk_changed(on: bool) -> void:
	_walking = on
	if on:
		_sun_distance = sun.directional_shadow_max_distance
		_sun_mode = sun.directional_shadow_mode
	else:
		sun.directional_shadow_max_distance = _sun_distance
		sun.directional_shadow_mode = _sun_mode
	if not _values.is_empty():
		_light(_values)


func apply(v: Dictionary) -> void:
	_values = v
	_window(v)
	_picture(v)
	_light(v)
	_image(v)
	_lens(v)


func _window(v: Dictionary) -> void:
	var mode := DisplayServer.window_get_mode()
	var full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
			or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if v.fullscreen != full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v.fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)
	var syncs: Array[DisplayServer.VSyncMode] = [DisplayServer.VSYNC_DISABLED,
			DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if v.unlimited_fps
			else syncs[v.vsync])
	var limit := int(v.max_fps)
	# A limit this low only makes the game look broken, so it is raised.
	Engine.max_fps = 0 if v.unlimited_fps or limit <= 0 else maxi(limit, LOWEST_FPS_LIMIT)


# Smoothing, scaling and texture detail: everything on the viewport.
func _picture(v: Dictionary) -> void:
	var view := get_viewport()
	var msaa: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X,
			Viewport.MSAA_4X, Viewport.MSAA_8X]
	view.msaa_3d = msaa[v.msaa]
	var screen: Array[Viewport.ScreenSpaceAA] = [Viewport.SCREEN_SPACE_AA_DISABLED,
			Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA]
	view.screen_space_aa = screen[v.screen_aa]
	view.use_taa = v.taa
	var modes: Array[Viewport.Scaling3DMode] = [Viewport.SCALING_3D_MODE_BILINEAR,
			Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR,
			Viewport.SCALING_3D_MODE_FSR2]
	view.scaling_3d_mode = modes[v.scaling]
	var scaled: bool = v.scaling > 0 or v.dynamic_res
	view.scaling_3d_scale = v.render_scale if scaled else 1.0
	view.fsr_sharpness = (1.0 - v.sharpness) * 2.0
	_dynamic.ceiling = v.render_scale if scaled else 1.0
	_dynamic.target_fps = v.target_fps
	_dynamic.set_process(v.dynamic_res)
	var aniso: Array[Viewport.AnisotropicFiltering] = [Viewport.ANISOTROPY_DISABLED,
			Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X,
			Viewport.ANISOTROPY_16X]
	view.anisotropic_filtering_level = aniso[v.aniso]
	view.mesh_lod_threshold = v.lod
	var sss: Array[RenderingServer.SubSurfaceScatteringQuality] = [
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED,
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW,
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM,
			RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH]
	RenderingServer.sub_surface_scattering_set_quality(sss[v.sss])


# Bounced light, reflections, corner shading, shadows and fog.
func _light(v: Dictionary) -> void:
	var env := world.environment
	var gi: int = v.gi
	# Probe light (SDFGI) leaves closed rooms black and leaks sun round the ceiling, so a walk
	# swaps it for the even room light and screen-space bounce.
	var probes := gi >= 2 and not _walking
	env.ssil_enabled = gi == 1 or gi == 3 or (gi == 2 and _walking)
	env.ssil_intensity = 0.8 * v.gi_strength
	var ssil_quality := RenderingServer.ENV_SSIL_QUALITY_ULTRA if gi == 3 \
			else RenderingServer.ENV_SSIL_QUALITY_MEDIUM
	RenderingServer.environment_set_ssil_quality(ssil_quality, gi != 3, 0.5, 4, 0.5, 4.0)
	env.sdfgi_enabled = probes
	env.sdfgi_cascades = 6 if gi == 3 else 4
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	# Above about half, light feeds back on itself and a room keeps getting brighter.
	env.sdfgi_bounce_feedback = v.gi_bounce * BOUNCE_FEEDBACK
	env.sdfgi_energy = v.gi_strength
	env.ssr_enabled = v.reflections > 0
	env.ssr_max_steps = int(v.reflection_steps)
	var traced: bool = v.reflections == 2
	env.ssr_fade_in = 0.08 if traced else 0.15
	env.ssr_fade_out = 1.0 if traced else 2.0
	env.ssr_depth_tolerance = 0.1 if traced else 0.2
	var fine: bool = v.ao == 2
	env.ssao_enabled = v.ao > 0
	env.ssao_intensity = v.ao_strength
	env.ssao_radius = v.ao_radius
	RenderingServer.environment_set_ssao_quality(
			RenderingServer.ENV_SSAO_QUALITY_ULTRA if fine else RenderingServer.ENV_SSAO_QUALITY_LOW,
			not fine, 0.5, 2, 50.0, 300.0)
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZES[v.shadow_res], true)
	var softness: int = SHADOW_SOFTNESS[v.shadow_soft]
	RenderingServer.directional_soft_shadow_filter_set_quality(softness)
	RenderingServer.positional_soft_shadow_filter_set_quality(softness)
	sun.shadow_blur = v.sun_softness
	# At eye level shadows are split in two, sharp close by and still there far off.
	if _walking:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = SHADOW_DISTANCES[v.shadow_dist]
	# The far haze is part of the look, so it stays on. The Haze choice thickens it.
	env.fog_enabled = true
	env.fog_density = 0.8 + (v.fog_density * 0.2 if v.fog == 1 else 0.0)
	env.volumetric_fog_enabled = v.fog == 2
	env.volumetric_fog_density = v.fog_density * 0.0025
	env.volumetric_fog_albedo = Color(0.9, 0.92, 0.96)
	env.volumetric_fog_length = 200.0
	sun.light_volumetric_fog_energy = v.light_shafts


# Tone mapping, colour grading, bloom and depth of field.
func _image(v: Dictionary) -> void:
	var env := world.environment
	env.tonemap_mode = TONEMAPPERS[v.tonemapper] if v.hdr else Environment.TONE_MAPPER_LINEAR
	env.tonemap_white = v.white_point
	env.adjustment_enabled = true
	env.adjustment_brightness = v.brightness
	env.adjustment_contrast = v.contrast * 1.04
	env.adjustment_saturation = v.saturation * 1.14
	env.glow_enabled = v.bloom
	env.glow_strength = v.bloom_strength
	env.glow_hdr_threshold = v.bloom_threshold
	_dof_range = v.dof_distance
	_attributes.dof_blur_far_enabled = v.dof
	_attributes.auto_exposure_enabled = v.auto_exposure
	_attributes.dof_blur_amount = v.dof_amount
	# On the world, so the walking camera gets the same.
	world.camera_attributes = _attributes if v.dof or v.auto_exposure else null


func _lens(v: Dictionary) -> void:
	var material := lens.material as ShaderMaterial
	material.set_shader_parameter(&"blur", v.blur)
	material.set_shader_parameter(&"sharp", v.blur_band)
	material.set_shader_parameter(&"center", 0.5 + v.blur_center)
	material.set_shader_parameter(&"vignette", v.vignette)
	material.set_shader_parameter(&"grain", v.grain)
	material.set_shader_parameter(&"chroma", v.chroma)
	material.set_shader_parameter(&"flare", v.flare)
	# The slider's whole range is a gentle smear: 100% is only a twentieth of the raw amount.
	material.set_shader_parameter(&"motion_amount", v.motion_blur * MOTION_SCALE)
