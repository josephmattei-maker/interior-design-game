// A floor covering drawn from the world position, with the snapping grid shown while building.
shader_type spatial;

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/style.gdshaderinc"

uniform vec4 base_color : source_color = vec4(0.66, 0.49, 0.32, 1.0);
uniform int pattern = 1;
uniform vec2 piece_size = vec2(1.8, 0.22);
uniform float roughness = 0.34;
uniform float cell_size = 0.4;
// Set for every floor at once by HouseView.
global uniform bool floor_grid;

varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rough = roughness;
	vec3 color = style_color(spot.xz, base_color.rgb, pattern, piece_size, rough);
	if (floor_grid) {
		float cells = max(line(spot.x / cell_size, 1.0), line(spot.z / cell_size, 1.0));
		color = mix(color, vec3(1.0), cells * 0.13);
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.55;
}
