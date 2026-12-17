# A smoking chimney on the roof above every fireplace.
class_name HouseChimneys
extends Node3D

## The chimney styles: a name, the color of the stack and the color of the cap.
const STYLES: Dictionary[StringName, Dictionary] = {
	&"brick": {"name": "Brick", "stack": Color(0.58, 0.27, 0.2), "cap": Color(0.75, 0.72, 0.66)},
	&"stone": {"name": "Stone", "stack": Color(0.5, 0.48, 0.45), "cap": Color(0.36, 0.35, 0.33)},
	&"white": {"name": "White", "stack": Color(0.9, 0.88, 0.84), "cap": Color(0.5, 0.48, 0.45)},
	&"black": {"name": "Black", "stack": Color(0.16, 0.16, 0.18), "cap": Color(0.3, 0.3, 0.32)},
	&"none": {"name": "None", "stack": Color.WHITE, "cap": Color.WHITE},
}

@export var data: HouseData
@export var roof: HouseRoof
## How far the chimney stands above the roof.
@export var rise: float = 0.9


func _ready() -> void:
	roof.rebuilt.connect(_build)
	roof.visibility_changed.connect(_build)
	data.roof_changed.connect(_build)
	data.objects_changed.connect(func(_floor: int, _ids: Array) -> void: _build.call_deferred())


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var style: StringName = StringName(data.roof[2])
	if not roof.visible or style == &"none" or not STYLES.has(style):
		return
	for floor_index in HouseData.MAX_FLOORS:
		for object: PlacedObject in data.get_floor(floor_index).objects.values():
			if object.item_id == &"fireplace":
				_add(object.position, STYLES[style])


func _add(at: Vector2, style: Dictionary) -> void:
	var top := roof.height_at(at)
	if top <= 0.0:
		return
	var chimney := Node3D.new()
	chimney.position = Vector3(at.x, top, at.y)
	add_child(chimney)
	# Reaches down well inside the roof, so no gap shows on the low side.
	var stack: Color = style.stack
	_box(chimney, Vector3(0.6, rise + 0.8, 0.6), (rise - 0.8) / 2.0, stack)
	_box(chimney, Vector3(0.76, 0.12, 0.76), rise + 0.06, style.cap)
	_box(chimney, Vector3(0.3, 0.24, 0.3), rise + 0.22, stack.darkened(0.3))
	var smoke := _smoke()
	smoke.position.y = rise + 0.4
	chimney.add_child(smoke)


func _box(parent: Node3D, size: Vector3, height: float, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	box.material = material
	var part := MeshInstance3D.new()
	part.mesh = box
	part.position.y = height
	parent.add_child(part)


## Soft puffs that grow, drift and fade.
func _smoke() -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var puff := SphereMesh.new()
	puff.radius = 0.16
	puff.height = 0.32
	puff.radial_segments = 8
	puff.rings = 4
	puff.material = material
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0.0, 0.6))
	grow.add_point(Vector2(1.0, 2.6))
	var fade := Gradient.new()
	fade.set_color(0, Color(0.93, 0.92, 0.9, 0.65))
	fade.set_color(1, Color(0.93, 0.92, 0.9, 0.0))
	var smoke := CPUParticles3D.new()
	smoke.mesh = puff
	smoke.amount = 26
	smoke.lifetime = 4.5
	smoke.preprocess = 4.5
	smoke.direction = Vector3(0.35, 1.0, 0.1)
	smoke.spread = 10.0
	smoke.gravity = Vector3(0.12, 0.05, 0.0)
	smoke.initial_velocity_min = 0.35
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_curve = grow
	smoke.color_ramp = fade
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke
