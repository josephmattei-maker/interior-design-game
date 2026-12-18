# The distant view all round: three ranges of mountains, each paler than the one before, and a city
# skyline down the road. Its colours follow the time of day.
class_name Horizon
extends Node3D

const SHADER := preload("res://assets/shaders/horizon.gdshader")

## Each range's distance, lowest and highest peak in meters, how much it fades into the sky, and
## the height from 0 to 1 where its snow starts.
@export var ranges: Array[Vector4] = [
	Vector4(520.0, 30.0, 75.0, 0.15), Vector4(800.0, 70.0, 170.0, 0.4),
	Vector4(1150.0, 130.0, 300.0, 0.62)]
@export var snow_lines: Array[float] = [2.0, 2.0, 0.82]
## The city stands this far off, this way round, in degrees from the road.
@export var city_distance: float = 470.0
@export var city_angle: float = 9.0
@export var city_towers: int = 44
@export var planting_seed: int = 5

var _materials: Array[ShaderMaterial] = []
var _city: ShaderMaterial


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = planting_seed
	for i in ranges.size():
		var material := _material()
		material.set_shader_parameter(&"snow_line", snow_lines[i])
		_materials.append(material)
		_add(_ridge(random, ranges[i]), material)
	_city = _material()
	_add(_skyline(random), _city)


## Mixes the colours for this time of day.
func paint(time: TimeOfDay) -> void:
	for i in _materials.size():
		var fade := ranges[i].w
		var material := _materials[i]
		material.set_shader_parameter(&"body_color",
				time.mountain.lerp(time.sky_horizon, fade))
		material.set_shader_parameter(&"mist_color", time.haze.lerp(time.sky_horizon, fade))
		material.set_shader_parameter(&"snow_color",
				time.cloud.lerp(time.sky_horizon, fade * 0.5))
	_city.set_shader_parameter(&"body_color",
			time.mountain.darkened(0.15).lerp(time.sky_horizon, 0.22))
	_city.set_shader_parameter(&"mist_color", time.haze.lerp(time.sky_horizon, 0.3))
	_city.set_shader_parameter(&"window_light", 0.95 if time.night else 0.12)


func _material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	return material


func _add(mesh: ArrayMesh, material: ShaderMaterial) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)


# A ring of peaks: a few big summits with smaller crags along their flanks.
func _ridge(random: RandomNumberGenerator, shape: Vector4) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 240
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 1.0
	noise.fractal_octaves = 4
	var heights: Array[float] = []
	for i in steps:
		var angle := TAU * i / steps
		var at := Vector2.from_angle(angle) * 3.2
		var big := clampf(noise.get_noise_2d(at.x, at.y) * 1.4 + 0.5, 0.0, 1.0)
		var crag := noise.get_noise_2d(at.x * 5.0 + 9.0, at.y * 5.0) * 0.22
		heights.append(lerpf(shape.y, shape.z, clampf(big + crag, 0.0, 1.0)))
	for i in steps:
		var next := (i + 1) % steps
		var one := Vector2.from_angle(TAU * i / steps) * shape.x
		var two := Vector2.from_angle(TAU * next / steps) * shape.x
		var corners := [
			[Vector3(one.x, -40.0, one.y), 0.0, i], [Vector3(two.x, -40.0, two.y), 0.0, i + 1],
			[Vector3(two.x, heights[next], two.y), heights[next] / shape.z, i + 1],
			[Vector3(one.x, heights[i], one.y), heights[i] / shape.z, i]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(Vector2(0.0, corners[k][1]))
			tool.set_uv2(Vector2(float(corners[k][2]) / steps, 0.0))
			tool.add_vertex(corners[k][0])
	return tool.commit()


# Towers bunched toward the middle, tallest at the heart of the city.
func _skyline(random: RandomNumberGenerator) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in city_towers:
		var off := random.randfn(0.0, 6.5)
		var angle := deg_to_rad(city_angle + off)
		var out := Vector2.from_angle(angle)
		var middle := out * (city_distance + random.randf_range(-30.0, 30.0))
		var across := Vector2(-out.y, out.x)
		var wide := random.randf_range(7.0, 17.0)
		var tall := random.randf_range(30.0, 55.0) + 80.0 * maxf(0.0, 1.0 - absf(off) / 9.0) \
				* random.randf()
		_slab(tool, middle, across, wide, -20.0, tall)
		if random.randf() < 0.4:
			_slab(tool, middle, across, wide * 0.5, tall, tall + random.randf_range(3.0, 10.0))
	return tool.commit()


func _slab(tool: SurfaceTool, middle: Vector2, across: Vector2, wide: float, foot: float,
		top: float) -> void:
	var one := middle - across * wide / 2.0
	var two := middle + across * wide / 2.0
	# UV.x counts meters along the wall for the windows; it starts above 0 to mark a wall.
	var corners := [
		[Vector3(one.x, foot, one.y), 0.01, foot], [Vector3(two.x, foot, two.y), wide, foot],
		[Vector3(two.x, top, two.y), wide, top], [Vector3(one.x, top, one.y), 0.01, top]]
	for k: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(Vector2(corners[k][1], clampf(corners[k][2] / 80.0, 0.0, 1.0)))
		tool.set_uv2(Vector2(0.0, corners[k][2]))
		tool.add_vertex(corners[k][0])
