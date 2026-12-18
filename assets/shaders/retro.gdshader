// The retro look: big square pixels, few colours and a checkered dither, like an old console.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
// How many screen pixels make one big one, and the shades of red, green and blue kept.
uniform float block = 4.0;
uniform float shades = 7.0;

void fragment() {
	vec2 cell = floor(SCREEN_UV / SCREEN_PIXEL_SIZE / block);
	vec3 color = textureLod(screen, (cell + 0.5) * block * SCREEN_PIXEL_SIZE, 0.0).rgb;
	float dither = (mod(cell.x * 2.0 + cell.y * 3.0, 4.0) / 4.0 - 0.375) * 0.35 / shades;
	COLOR = vec4(floor((color + dither) * shades + 0.5) / shades, 1.0);
}
