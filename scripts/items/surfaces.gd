# Gives models their wood grain, weave and so on, and makes water ripple and flames flicker.
# One material per name is shared by every model.
class_name Surfaces
extends RefCounted

const LOOKS: SurfaceLooks = preload("res://data/surface_looks.tres")
const FOLDER := "res://assets/textures/%s_%s.png"
## Materials that move, by name.
const MOVING: Dictionary[StringName, Shader] = {
	&"water": preload("res://assets/shaders/water.gdshader"),
	&"flame": preload("res://assets/shaders/flame.gdshader"),
}

static var _made: Dictionary[StringName, Material] = {}


static func dress(model: Node) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var plain := part.mesh.surface_get_material(i) as StandardMaterial3D
			if plain == null:
				continue
			var look := look_of(plain)
			if look != plain:
				part.set_surface_override_material(i, look)


## What a plain model material becomes in the game: textured, moving, or left as it is.
static func look_of(plain: StandardMaterial3D) -> Material:
	var key := StringName(plain.resource_name)
	if MOVING.has(key):
		return _moving(key)
	if LOOKS.looks.has(key):
		return _textured(plain)
	return plain


static func _moving(key: StringName) -> Material:
	if not _made.has(key):
		var material := ShaderMaterial.new()
		material.shader = MOVING[key]
		_made[key] = material
	return _made[key]


static func _textured(plain: StandardMaterial3D) -> Material:
	var key := StringName(plain.resource_name)
	if not _made.has(key):
		var look: Array = LOOKS.looks[key]
		var material := plain.duplicate() as StandardMaterial3D
		material.albedo_texture = load(FOLDER % [look[0], "albedo"])
		material.normal_enabled = true
		material.normal_texture = load(FOLDER % [look[0], "normal"])
		material.normal_scale = look[2]
		material.roughness_texture = load(FOLDER % [look[0], "rough"])
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		# Laid on by the model's own shape, so no unwrapping is needed.
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE / float(look[1])
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made[key] = material
	return _made[key]
