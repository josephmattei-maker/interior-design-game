// The painted sky: a soft three-step gradient, long flat clouds and a low glowing sun.
shader_type sky;

uniform vec4 top_color : source_color = vec4(0.25, 0.55, 0.68, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.98, 0.88, 0.62, 1.0);
uniform vec4 cloud_color : source_color = vec4(1.0, 0.95, 0.82, 1.0);
// What shows under the horizon, past the end of the ground.
uniform vec4 haze_color : source_color = vec4(0.62, 0.72, 0.66, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Repeats every `period` across, so the clouds join up all the way round the sky.
float noise(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float left = mod(i.x, period);
	float right = mod(i.x + 1.0, period);
	return mix(mix(hash(vec2(left, i.y)), hash(vec2(right, i.y)), f.x),
			mix(hash(vec2(left, i.y + 1.0)), hash(vec2(right, i.y + 1.0)), f.x), f.y);
}

float clouds(vec2 p, float period) {
	return noise(p, period) * 0.55 + noise(p * vec2(3.0, 2.7), period * 3.0) * 0.3
			+ noise(p * vec2(6.0, 6.1), period * 6.0) * 0.15;
}

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 middle = mix(horizon_color.rgb, top_color.rgb, 0.55);
	vec3 color = mix(horizon_color.rgb, middle, smoothstep(0.02, 0.22, up));
	color = mix(color, top_color.rgb * 0.88, smoothstep(0.2, 0.75, up));
	// Long streaks high up and heaped banks near the horizon, with crisp painted edges.
	// 0 to 1 once round the compass.
	vec2 around = vec2(atan(EYEDIR.x, EYEDIR.z) / TAU + 0.5, up);
	float streaks = clouds(vec2(around.x * 14.0 + around.y * 3.0, around.y * 22.0), 14.0);
	color = mix(color, cloud_color.rgb,
			smoothstep(0.55, 0.75, streaks) * 0.45 * smoothstep(0.1, 0.25, up)
			* (1.0 - smoothstep(0.55, 0.9, up)));
	float bank = clouds(vec2(around.x * 25.0, around.y * 14.0 + 7.0), 25.0);
	color = mix(color, cloud_color.rgb,
			smoothstep(0.5, 0.56, bank - up * 1.4) * smoothstep(0.0, 0.03, up) * 0.85);
	if (LIGHT0_ENABLED) {
		float near_sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		color += LIGHT0_COLOR * (pow(near_sun, 12.0) * 0.22 + pow(near_sun, 160.0) * 0.35
				+ smoothstep(0.9993, 0.9996, near_sun) * 1.6) * min(LIGHT0_ENERGY, 1.5);
	}
	COLOR = mix(color, haze_color.rgb, smoothstep(0.0, -0.06, EYEDIR.y));
}
