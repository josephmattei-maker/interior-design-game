// The lot ground: patchy grass over soil, faint tile lines, the small grid while building, and a
// soft highlight on one tile.
shader_type spatial;

#include "res://assets/shaders/noise.gdshaderinc"

uniform vec4 ground_color : source_color = vec4(0.30, 0.45, 0.16, 1.0);
// Dry patches fade towards this.
uniform vec4 dry_color : source_color = vec4(0.52, 0.50, 0.27, 1.0);
// How much lighter every other tile is, like mowing stripes.
uniform float mow_contrast = 0.09;
// Alpha sets how faint the lines and the highlight are.
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 0.95, 0.09);
uniform vec4 highlight_color : source_color = vec4(1.0, 1.0, 0.9, 0.2);
// In screen pixels, so lines look the same at every zoom.
uniform float line_width = 1.2;
// The lighter lines that split each tile into smaller squares.
uniform vec4 sub_line_color : source_color = vec4(1.0, 1.0, 0.95, 0.06);
uniform float sub_line_width = 1.0;
uniform int subdivisions = 10;
uniform bool show_grid = true;
uniform bool show_cells = false;
uniform vec2 lot_size = vec2(80.0);
uniform float tile_size = 4.0;
uniform ivec2 hovered_tile = ivec2(-1);
// Which tiles are owned (red) and for sale (green), one pixel per tile.
uniform sampler2D plots_mask : filter_nearest, repeat_disable;
uniform bool use_plots = false;
// The golden line round your land and the glow on land for sale show only while buying land.
uniform bool buying_land = false;
uniform vec4 border_color : source_color = vec4(0.96, 0.78, 0.28, 1.0);
uniform vec4 sale_color : source_color = vec4(0.98, 0.82, 0.35, 1.0);

varying vec2 lot_position;

// The mask value of a tile, 0 outside the lot.
vec4 plot_at(vec2 tile_xy) {
	vec2 count = lot_size / tile_size;
	if (any(lessThan(tile_xy, vec2(0.0))) || any(greaterThanEqual(tile_xy, count))) {
		return vec4(0.0);
	}
	return texture(plots_mask, (tile_xy + 0.5) / count);
}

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
	vec2 tile = floor(grid);
	bool on_lot = all(greaterThanEqual(lot_position, vec2(0.0))) && all(lessThan(lot_position, lot_size));
	float patches = smoothstep(0.45, 0.8, layered(lot_position * 0.14));
	float clumps = layered(lot_position * 1.7);
	float blades = noise(lot_position * 24.0);
	vec3 color = mix(ground_color.rgb, dry_color.rgb, patches * 0.6);
	color *= 0.72 + clumps * 0.4 + blades * 0.25;
	// Land that is not yours looks exactly like the grass outside the lot: no stripes, no grid.
	vec4 here = use_plots ? plot_at(tile) : vec4(1.0, 0.0, 0.0, 0.0);
	if (on_lot && here.r > 0.5) {
		color *= 1.0 + mod(tile.x + tile.y, 2.0) * mow_contrast;
		if (ivec2(tile) == hovered_tile) {
			color = mix(color, highlight_color.rgb, highlight_color.a);
		}
		if (show_grid) {
			if (show_cells) {
				float sub_line = line_coverage(grid * float(subdivisions), sub_line_width);
				color = mix(color, sub_line_color.rgb, sub_line * sub_line_color.a);
			}
			// Drawn second, so the tile lines stay on top.
			float line = line_coverage(grid, line_width);
			color = mix(color, line_color.rgb, line * line_color.a);
		}
	}
	if (use_plots && buying_land && on_lot) {
		if (here.g > 0.5) {
			// Faint until it is the one being asked about.
			float glow = ivec2(tile) == hovered_tile || here.b > 0.5 ? 0.5 : 0.3;
			color = mix(color, sale_color.rgb, glow + 0.04 * sin(TIME * 3.0));
		}
		// A golden line along the edge of what is yours.
		vec2 local = fract(grid);
		float width = 0.035;
		float edge_mix = 0.0;
		edge_mix = max(edge_mix, step(local.x, width) * float((plot_at(tile + vec2(-1.0, 0.0)).r > 0.5) != (here.r > 0.5)));
		edge_mix = max(edge_mix, step(1.0 - width, local.x) * float((plot_at(tile + vec2(1.0, 0.0)).r > 0.5) != (here.r > 0.5)));
		edge_mix = max(edge_mix, step(local.y, width) * float((plot_at(tile + vec2(0.0, -1.0)).r > 0.5) != (here.r > 0.5)));
		edge_mix = max(edge_mix, step(1.0 - width, local.y) * float((plot_at(tile + vec2(0.0, 1.0)).r > 0.5) != (here.r > 0.5)));
		color = mix(color, border_color.rgb, edge_mix * 0.85);
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
