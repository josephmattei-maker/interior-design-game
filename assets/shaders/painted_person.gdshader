// Skin and cloth in the painted look: soft wrapped light that never goes flat black, a quiet
// rim, and the bumps of the weave from a normal map.
shader_type spatial;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float bump : hint_range(0.0, 1.0) = 0.5;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	ALBEDO = texture(albedo_map, UV).rgb;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = bump;
	ROUGHNESS = roughness;
	SPECULAR = 0.25;
	RIM = rim_strength;
	RIM_TINT = 0.7;
}
