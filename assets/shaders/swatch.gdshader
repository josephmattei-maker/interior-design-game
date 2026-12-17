// The little sample of a floor or wall finish on its panel tile: two meters square.
shader_type canvas_item;

#include "res://assets/shaders/noise.gdshaderinc"
#include "res://assets/shaders/style.gdshaderinc"

uniform vec4 base_color : source_color = vec4(1.0);
uniform int pattern = 0;
uniform vec2 piece_size = vec2(1.0);

void fragment() {
	float rough = 0.0;
	COLOR = vec4(style_color(UV * 1.6, base_color.rgb, pattern, piece_size, rough), 1.0);
}
