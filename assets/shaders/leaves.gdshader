// Leaves and grass blades: two-sided, lit through from behind, and swaying a little.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 leaf_color : source_color = vec4(0.27, 0.46, 0.17, 1.0);
// How far the tips move, in meters.
uniform float sway = 0.05;

varying float shade;

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 1.6 + spot.x * 0.7 + spot.z * 0.9);
	VERTEX.x += wave * sway * clamp(spot.y, 0.0, 1.0);
	// The mesh colors hold each leaf's own shade.
	shade = COLOR.r;
}

void fragment() {
	ALBEDO = leaf_color.rgb * shade;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = leaf_color.rgb * 0.6;
	// Both sides are lit from the side you see.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
