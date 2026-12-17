# The ground of the neighborhood: grass, a road with a dashed middle line, pavements, lamp posts
# and a few trees. Rebuilt whenever the street grows.
class_name Street
extends Node3D

@export var grass := Color(0.36, 0.56, 0.26)
@export var asphalt := Color(0.17, 0.18, 0.2)
@export var pavement := Color(0.68, 0.67, 0.64)
@export var line := Color(0.9, 0.86, 0.6)
## Meters between lamp posts and between dashes.
@export var lamp_spacing: float = 17.0
@export var dash_spacing: float = 6.0
## Grass kept around the ends of the street.
@export var margin: float = 900.0


## Draws the street from the first plot to this length along x.
func build(layout: StreetLayout, length: float) -> void:
	for child in get_children():
		child.queue_free()
	var start := -layout.plot_width / 2.0
	var end := start + length
	var middle := (start + end) / 2.0
	var long := length + 2.0 * margin
	var depth := 2.0 * (layout.road_width / 2.0 + layout.pavement_width + layout.plot_depth) + 2.0 * margin
	_box(Vector3(long, 0.2, depth), Vector3(middle, -0.1, 0.0), grass)
	_box(Vector3(length + 2.0 * margin, 0.06, layout.road_width), Vector3(middle, 0.03, 0.0), asphalt)
	var kerb := layout.road_width / 2.0 + layout.pavement_width / 2.0
	for side in [-1.0, 1.0]:
		_box(Vector3(length, 0.1, layout.pavement_width), Vector3(middle, 0.05, kerb * side), pavement)
	var x := start + dash_spacing / 2.0
	while x < end:
		_box(Vector3(dash_spacing / 2.0, 0.02, 0.25), Vector3(x, 0.075, 0.0), line)
		x += dash_spacing
	x = start + lamp_spacing / 2.0
	var lamp_side := 1.0
	while x < end:
		_lamp(Vector3(x, 0.0, (layout.road_width / 2.0 + 0.6) * lamp_side))
		lamp_side = -lamp_side
		x += lamp_spacing


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	mesh.material = material
	part.mesh = mesh
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)


func _lamp(at: Vector3) -> void:
	var post := MeshInstance3D.new()
	var pole := CylinderMesh.new()
	pole.top_radius = 0.08
	pole.bottom_radius = 0.1
	pole.height = 5.0
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.1, 0.12)
	pole.material = dark
	post.mesh = pole
	post.position = at + Vector3(0.0, 2.5, 0.0)
	add_child(post)
	var bulb := MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 0.3
	globe.height = 0.6
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.9, 0.65)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.85, 0.5)
	glow.emission_energy_multiplier = 1.5
	globe.material = glow
	bulb.mesh = globe
	bulb.position = at + Vector3(0.0, 5.1, 0.0)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb)
