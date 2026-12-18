// Trees, bushes and rocks: the colours are painted into the mesh, lit softly from both sides, and
// the parts marked in the alpha channel sway.
shader_type spatial;
render_mode cull_disabled;

uniform float sway = 0.12;
// How much light shows through from behind.
uniform float glow_through = 0.45;

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 1.3 + spot.x * 0.35 + spot.z * 0.45 + spot.y * 0.6);
	VERTEX.x += wave * sway * COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	BACKLIGHT = COLOR.rgb * glow_through;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
