// Random values shared by the surface shaders.
float random(vec2 seed) {
	return fract(sin(dot(seed, vec2(12.9898, 78.233))) * 43758.5453);
}

// Smooth random values, one new one per whole number.
float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(random(cell), random(cell + vec2(1.0, 0.0)), part.x),
			mix(random(cell + vec2(0.0, 1.0)), random(cell + vec2(1.0)), part.x), part.y);
}

// Noise layered at finer and finer sizes.
float layered(vec2 at) {
	return noise(at) * 0.55 + noise(at * 2.7) * 0.3 + noise(at * 7.3) * 0.15;
}
