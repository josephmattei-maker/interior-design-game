// The far-off land: flat painted colour that melts into mist at its foot. UV.y is 0 at the foot and
// 1 at the highest peak; UV.x above 0 marks a building wall with windows.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform vec4 body_color : source_color = vec4(0.24, 0.36, 0.44, 1.0);
uniform vec4 mist_color : source_color = vec4(0.8, 0.82, 0.7, 1.0);
uniform vec4 snow_color : source_color = vec4(0.95, 0.9, 0.85, 1.0);
// Height, from 0 to 1, where snow starts. Above 1 there is none.
uniform float snow_line = 2.0;
// How brightly windows shine.
uniform float window_light = 0.0;

void fragment() {
	vec3 color = mix(mist_color.rgb, body_color.rgb, smoothstep(0.05, 0.6, UV.y));
	float ragged = sin(UV2.x * 260.0) * 0.035 + sin(UV2.x * 97.0) * 0.05;
	color = mix(color, snow_color.rgb, step(snow_line + ragged, UV.y) * 0.75);
	if (UV.x > 0.0) {
		vec2 pane = vec2(UV.x / 3.0, UV2.y / 3.4);
		vec2 inside = fract(pane);
		float lit = step(0.62, fract(sin(dot(floor(pane), vec2(12.9, 78.2))) * 43758.5));
		float shape = step(0.25, inside.x) * step(inside.x, 0.75) * step(0.3, inside.y)
				* step(inside.y, 0.72);
		color = mix(color, vec3(1.0, 0.8, 0.45), shape * lit * window_light);
	}
	ALBEDO = color;
}
