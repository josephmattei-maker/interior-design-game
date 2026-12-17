// A wall face: plaster, siding or any painted finish, with the wall grid while placing items.
shader_type spatial;

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/style.gdshaderinc"

uniform vec4 base_color : source_color = vec4(0.87, 0.83, 0.77, 1.0);
uniform int pattern = 0;
uniform vec2 piece_size = vec2(1.0, 1.0);
uniform float roughness = 0.92;
uniform float cell_size = 0.4;
// Set for every wall at once by HouseView.
global uniform bool wall_grid;

varying vec3 spot;
varying vec3 facing;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 face = vec2(abs(facing.x) > 0.5 ? spot.z : spot.x, spot.y);
	float rough = roughness;
	vec3 color = style_color(face, base_color.rgb, pattern, piece_size, rough);
	// A little darker where the wall meets the floor.
	color *= mix(0.86, 1.0, smoothstep(0.0, 0.7, spot.y));
	if (wall_grid && abs(facing.y) < 0.5) {
		float cells = max(line(face.x / cell_size, 1.0), line(face.y / cell_size, 1.0));
		color = mix(color, vec3(0.2, 0.45, 0.9), cells * 0.35);
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
