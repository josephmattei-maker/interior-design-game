// The lot ground: plain color, faint tile lines and a soft highlight on one tile.
shader_type spatial;

uniform vec4 ground_color : source_color = vec4(0.86, 0.85, 0.82, 1.0);
// Alpha sets how faint the lines and the highlight are.
uniform vec4 line_color : source_color = vec4(0.35, 0.38, 0.45, 0.35);
uniform vec4 highlight_color : source_color = vec4(0.35, 0.65, 1.0, 0.35);
// In screen pixels, so lines look the same at every zoom.
uniform float line_width = 1.5;
// The lighter lines that split each tile into smaller squares.
uniform vec4 sub_line_color : source_color = vec4(0.35, 0.38, 0.45, 0.14);
uniform float sub_line_width = 1.0;
uniform int subdivisions = 10;
uniform bool show_grid = true;
uniform vec2 lot_size = vec2(80.0);
uniform float tile_size = 4.0;
uniform ivec2 hovered_tile = ivec2(-1);

varying vec2 lot_position;

// How strongly this pixel is covered by a grid line, 0 to 1. Lines sit on whole numbers of grid.
float line_coverage(vec2 grid, float width_px) {
	// Distance to the nearest line, in pixels.
	vec2 distance_px = abs(fract(grid - 0.5) - 0.5) / fwidth(grid);
	return 1.0 - clamp(min(distance_px.x, distance_px.y) - width_px * 0.5 + 0.5, 0.0, 1.0);
}

void vertex() {
	lot_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz + lot_size * 0.5;
}

void fragment() {
	vec2 grid = lot_position / tile_size;
	vec3 color = ground_color.rgb;
	if (ivec2(floor(grid)) == hovered_tile) {
		color = mix(color, highlight_color.rgb, highlight_color.a);
	}
	if (show_grid) {
		float sub_line = line_coverage(grid * float(subdivisions), sub_line_width);
		color = mix(color, sub_line_color.rgb, sub_line * sub_line_color.a);
		// Drawn second, so the tile lines stay on top.
		float line = line_coverage(grid, line_width);
		color = mix(color, line_color.rgb, line * line_color.a);
	}
	ALBEDO = color;
}
