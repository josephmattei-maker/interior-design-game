// Roof coverings laid down the slope of each side: clay tiles, slate, shingles, metal seams,
// thatch and a flat membrane. The same shader draws every one, chosen by kind.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 clay : source_color = vec3(0.68, 0.3, 0.2);
uniform vec3 ridge : source_color = vec3(0.45, 0.19, 0.14);
// 0 clay tiles, 1 slate, 2 shingles, 3 standing seam metal, 4 membrane, 5 thatch, 6 green roof, 7 grass.
uniform int kind = 0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Upright faces are the ends of a gable or the side of a shed: painted boards.
	bool upright = abs(facing.y) < 0.05;
	if (upright) {
		float board = fract(at.y / 0.2);
		ALBEDO = vec3(0.86, 0.83, 0.77) * (0.96 + chance(vec2(floor(at.y / 0.2), 3.0)) * 0.06)
				* (1.0 - 0.18 * smoothstep(0.88, 1.0, board));
		ROUGHNESS = 0.8;
	} else {
	bool flat_top = facing.y > 0.995;
	bool sideways = abs(facing.x) > abs(facing.z);
	float along = sideways && !flat_top ? at.z : at.x;
	// Down the slope: measured on the ground, so rows keep one width on every side.
	float down = flat_top ? at.z : (sideways ? at.x * sign(facing.x) : at.z * sign(facing.z));
	float row = down / 0.3;
	float column = along / 0.26 + mod(floor(row), 2.0) * 0.5;
	vec2 tile = vec2(floor(column), floor(row));
	float across = fract(column) * 2.0 - 1.0;
	float length_down = fract(row);
	float shade = 0.82 + chance(tile) * 0.34;
	vec3 color;
	float rough = 0.75;
	float metal = 0.0;
	if (kind == 1) {
		// Square slates with a dark shadow under each row.
		color = clay * (0.65 + chance(tile) * 0.7);
		color *= 1.0 - 0.55 * smoothstep(0.84, 1.0, length_down);
		color *= 1.0 - 0.4 * smoothstep(0.9, 1.0, abs(across));
		color += vec3(0.03) * chance(floor(at.xz * 30.0));
		rough = 0.55;
	} else if (kind == 2) {
		// Asphalt shingles: tabs with slits between them and a gritty surface.
		float grit = chance(floor(at.xz * 70.0));
		color = clay * (0.72 + chance(tile) * 0.4) * (0.9 + grit * 0.2);
		color *= 1.0 - 0.5 * smoothstep(0.86, 1.0, length_down);
		color *= 1.0 - 0.45 * smoothstep(0.94, 1.0, abs(across));
		rough = 0.95;
	} else if (kind == 3) {
		// Long metal sheets with raised seams every 45 cm.
		float rib = along / 0.45;
		float x = fract(rib);
		float seam = smoothstep(0.05, 0.0, x) + smoothstep(0.95, 1.0, x);
		float sheet = floor(rib);
		color = clay * (0.9 + chance(vec2(sheet, 1.0)) * 0.12 + 0.1 * smoothstep(0.0, 0.5, x));
		color = mix(color, ridge * 2.2, clamp(seam, 0.0, 1.0));
		// A cross seam now and then.
		color *= 1.0 - 0.25 * smoothstep(0.97, 1.0, fract(down / 1.8));
		rough = 0.35;
		metal = 0.55;
	} else if (kind == 4) {
		// A flat membrane laid in 1 m strips with a speckle of gravel.
		float strip = fract(along / 1.0);
		color = clay * (0.94 + chance(floor(at.xz * 40.0)) * 0.1);
		color *= 1.0 - 0.3 * smoothstep(0.985, 1.0, strip);
		color *= 1.0 - 0.1 * smoothstep(0.4, 0.8, chance(floor(at.xz * 3.0)));
		rough = 0.9;
	} else if (kind == 6) {
		// A living roof: sedum in patches of green, red and grey over dark soil.
		float patch = chance(floor(at.xz * 6.0));
		float blade = chance(floor(at.xz * 90.0));
		vec3 sedum = mix(clay, ridge * 1.6, patch);
		sedum = mix(sedum, vec3(0.55, 0.3, 0.25), smoothstep(0.82, 0.95, patch) * 0.6);
		color = sedum * (0.7 + blade * 0.5);
		rough = 1.0;
	} else if (kind == 7) {
		// A lawn: soft light and dark patches under fine blades.
		float patch = chance(floor(at.xz * 2.5));
		float tuft = chance(floor(at.xz * 14.0));
		float blade = chance(floor(at.xz * 110.0));
		color = mix(clay, ridge, patch * 0.35 + tuft * 0.35) * (0.72 + blade * 0.55);
		rough = 1.0;
	} else if (kind == 5) {
		// Bundles of straw in rows, with ragged lower edges.
		float fibre = chance(vec2(floor(along * 55.0), floor(row * 3.0)));
		float bundle = chance(vec2(floor(along * 4.0), floor(row)));
		color = clay * (0.58 + fibre * 0.45 + bundle * 0.2);
		color *= 1.0 - 0.45 * smoothstep(0.7, 1.0, length_down + (fibre - 0.5) * 0.3);
		rough = 1.0;
	} else {
		// The lower lip of each tile is rounded and throws a shadow on the next row.
		float lip = smoothstep(0.78, 1.0, length_down + across * across * 0.16);
		color = mix(clay * shade, ridge, lip);
		color *= 1.0 - 0.18 * smoothstep(0.75, 1.0, abs(across));
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	METALLIC = metal;
	}
}
