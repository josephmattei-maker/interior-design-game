# Changes the time of day: eases the sun, the sky, the glow and the lamps from one look to the next.
class_name DayCycle
extends Node

signal time_changed(index: int, time: TimeOfDay)

@export var sun: DirectionalLight3D
@export var world: WorldEnvironment
@export var things: ObjectView
@export var horizon: Horizon
## The looks, in the order the key steps through them.
@export var times: Array[TimeOfDay] = []
## Seconds a change takes.
@export var seconds: float = 1.4
## Meters of clear air past the ground the camera looks at, and how far on the haze is thickest.
@export var clear_air: float = 45.0
@export var haze_depth: float = 480.0

var index := 0

var _environment: Environment
var _sky: ShaderMaterial
# The look on screen this moment.
var _look := TimeOfDay.new()
var _tween: Tween
var _from: TimeOfDay
var _lamps := 1.0


func _ready() -> void:
	# A copy, so changing the light never touches the file.
	_environment = world.environment.duplicate(true)
	world.environment = _environment
	_sky = _environment.sky.sky_material.duplicate() as ShaderMaterial
	_environment.sky.sky_material = _sky
	_from = times[0]
	_blend(1.0, times[0])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"time_of_day"):
		show_time((index + 1) % times.size())


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var begin := maxf(camera.global_position.y, 0.0) * 1.75 + clear_air
		if not is_equal_approx(begin, _environment.fog_depth_begin):
			_environment.fog_depth_begin = begin
			_environment.fog_depth_end = begin + haze_depth


func show_time(new_index: int) -> void:
	if new_index == index:
		return
	_from = _now()
	index = new_index
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_blend.bind(times[index]), 0.0, 1.0, seconds)
	time_changed.emit(index, times[index])


## The same without the easing, for loading a save.
func set_time(new_index: int) -> void:
	if _tween != null:
		_tween.kill()
	index = new_index
	_from = times[index]
	_blend(1.0, times[index])
	time_changed.emit(index, times[index])


## The light as it is this moment, so a change can start halfway through another.
func _now() -> TimeOfDay:
	var now := TimeOfDay.new()
	now.sun_angle = Vector2(sun.rotation_degrees.x, sun.rotation_degrees.y)
	now.sun_color = sun.light_color
	now.sun_energy = sun.light_energy
	now.ambient_color = _environment.ambient_light_color
	now.ambient_energy = _environment.ambient_light_energy
	now.sky_top = _look.sky_top
	now.sky_horizon = _look.sky_horizon
	now.cloud = _look.cloud
	now.haze = _look.haze
	now.mountain = _look.mountain
	now.night = _look.night
	now.exposure = _environment.tonemap_exposure
	now.glow = _environment.glow_intensity
	now.lamp_strength = _lamps
	return now


func _blend(amount: float, to: TimeOfDay) -> void:
	var angle := _from.sun_angle.lerp(to.sun_angle, amount)
	sun.rotation_degrees = Vector3(angle.x, angle.y, 0.0)
	sun.light_color = _from.sun_color.lerp(to.sun_color, amount)
	sun.light_energy = lerpf(_from.sun_energy, to.sun_energy, amount)
	_environment.ambient_light_color = _from.ambient_color.lerp(to.ambient_color, amount)
	_environment.ambient_light_energy = lerpf(_from.ambient_energy, to.ambient_energy, amount)
	_look.sky_top = _from.sky_top.lerp(to.sky_top, amount)
	_look.sky_horizon = _from.sky_horizon.lerp(to.sky_horizon, amount)
	_look.cloud = _from.cloud.lerp(to.cloud, amount)
	_look.haze = _from.haze.lerp(to.haze, amount)
	_look.mountain = _from.mountain.lerp(to.mountain, amount)
	_look.night = to.night if amount > 0.5 else _from.night
	_sky.set_shader_parameter(&"top_color", _look.sky_top)
	_sky.set_shader_parameter(&"horizon_color", _look.sky_horizon)
	_sky.set_shader_parameter(&"cloud_color", _look.cloud)
	_sky.set_shader_parameter(&"haze_color", _look.haze)
	_environment.fog_light_color = _look.haze
	horizon.paint(_look)
	_environment.tonemap_exposure = lerpf(_from.exposure, to.exposure, amount)
	_environment.glow_intensity = lerpf(_from.glow, to.glow, amount)
	_lamps = lerpf(_from.lamp_strength, to.lamp_strength, amount)
	things.set_lamp_strength(_lamps)
