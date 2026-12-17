// Flames that sway and flicker, glowing by themselves.
shader_type spatial;
render_mode unshaded, shadows_disabled;

varying float flicker;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = TIME * 9.0 + at.x * 31.0 + at.z * 23.0;
	// The higher a point is above the model's own floor, the more it moves.
	float loose = clamp(VERTEX.y * 2.0 - 0.3, 0.0, 1.0);
	VERTEX.x += sin(phase + at.y * 14.0) * 0.018 * loose;
	VERTEX.z += cos(phase * 0.8 + at.y * 11.0) * 0.018 * loose;
	flicker = 0.8 + 0.2 * sin(phase * 1.7) * sin(phase * 0.6 + 1.3);
}

void fragment() {
	float rim = abs(dot(NORMAL, VIEW));
	ALBEDO = mix(vec3(1.0, 0.28, 0.03), vec3(1.0, 0.82, 0.3), rim) * (1.6 + flicker);
}
