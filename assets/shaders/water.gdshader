// Clear blue water with little moving ripples.
shader_type spatial;

uniform vec3 shallow : source_color = vec3(0.45, 0.8, 0.88);
uniform vec3 deep : source_color = vec3(0.14, 0.45, 0.66);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float waves(vec2 p) {
	// Waves crossing at odd angles, each bent by another, so no pattern shows.
	vec2 bent = p + vec2(sin(p.y * 4.3 + TIME * 0.9), sin(p.x * 3.7 - TIME * 0.7)) * 0.16;
	return (sin(dot(bent, vec2(8.1, 3.4)) + TIME * 1.7)
			+ sin(dot(bent, vec2(-4.7, 11.3)) - TIME * 1.4)
			+ sin(dot(bent, vec2(13.9, -9.2)) + TIME * 2.3) * 0.6) * 0.45;
}

void fragment() {
	float here = waves(at.xz);
	vec2 slope = vec2(waves(at.xz + vec2(0.02, 0.0)) - here, waves(at.xz + vec2(0.0, 0.02)) - here);
	vec3 normal = normalize(vec3(-slope.x * 0.6, 1.0, -slope.y * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ALBEDO = mix(deep, shallow, clamp(here * 0.4 + 0.5, 0.0, 1.0));
	// Thin bright lines where ripples cross, like light on a pool floor.
	EMISSION = vec3(0.5, 0.8, 0.9) * smoothstep(0.93, 1.0, 1.0 - abs(here)) * 0.12;
	ROUGHNESS = 0.06;
	ALPHA = 0.86;
}
