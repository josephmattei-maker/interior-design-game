// The patterns floor coverings and wall finishes are painted with. Needs noise.gdshaderinc.

// 1 on a line that repeats every whole number of value, fading over one pixel.
float line(float value, float width_px) {
	float distance_px = abs(fract(value - 0.5) - 0.5) / fwidth(value);
	return 1.0 - clamp(distance_px - width_px * 0.5 + 0.5, 0.0, 1.0);
}

// Scattered points on a grid: x is the distance to the nearest, y to the second nearest, and z a
// random number for the nearest. Used for stones.
vec3 voronoi(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float first = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(random(cell + g), random(cell + g + 17.3));
			float d = length(g + o - local);
			if (d < first) {
				second = first;
				first = d;
				id = random(cell + g + 3.7);
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec3(first, second, id);
}

// Pattern numbers follow StyleItemDef.Pattern. at is in meters; rough is changed in place.
vec3 style_color(vec2 at, vec3 base, int pattern, vec2 piece, inout float rough) {
	vec3 color = base * (0.96 + layered(at * 1.3) * 0.07 + noise(at * 45.0) * 0.02);
	vec2 cell = at / piece;
	if (pattern == 1) { // planks
		float row = cell.y;
		float along = cell.x + random(vec2(floor(row), 1.0));
		float tone = random(vec2(floor(row), floor(along)));
		float grain = layered(vec2(at.x * 1.6 + tone * 40.0, at.y * 38.0));
		float rings = abs(sin(grain * 14.0));
		float knot = smoothstep(0.82, 0.95, noise(vec2(at.x * 4.0, at.y * 9.0) + tone * 17.0));
		float seam = max(line(row, 1.0), line(along, 1.0));
		color = base * (1.0 + (tone - 0.5) * 0.34) * (0.86 + grain * 0.22 + rings * 0.08);
		color *= (1.0 - knot * 0.35) * (1.0 - 0.45 * seam);
		rough += rings * 0.18 + seam * 0.4;
	} else if (pattern == 2) { // tiles
		float grout = max(line(cell.x, 2.0), line(cell.y, 2.0));
		color *= 0.93 + random(floor(cell)) * 0.12;
		color = mix(color, base * 0.55 + vec3(0.12), grout);
		rough += grout * 0.6;
	} else if (pattern == 3) { // marble
		vec2 warp = vec2(layered(at * 1.1), layered(at * 1.1 + 9.0)) * 2.4;
		float vein = pow(1.0 - abs(sin((at.x * 1.3 + at.y * 0.7 + warp.x + warp.y) * 2.2)), 9.0);
		color = base * (0.93 + layered(at * 3.0) * 0.12) - vein * 0.28;
		color *= 1.0 - 0.25 * max(line(cell.x, 1.0), line(cell.y, 1.0));
	} else if (pattern == 4) { // carpet
		color = base * (0.78 + noise(at * 70.0) * 0.3 + layered(at * 6.0) * 0.14);
	} else if (pattern == 5) { // brick
		float row = floor(cell.y);
		float along = cell.x + mod(row, 2.0) * 0.5;
		float mortar = max(line(cell.y, 3.0), line(along, 3.0));
		color = base * (0.72 + random(vec2(floor(along), row)) * 0.45 + layered(at * 14.0) * 0.2);
		color = mix(color, vec3(0.66, 0.62, 0.56), mortar);
	} else if (pattern == 6) { // vertical panels
		float tone = random(vec2(floor(cell.x), 2.0));
		float grain = layered(vec2(at.x * 40.0 + tone * 30.0, at.y * 1.5));
		color = base * (0.82 + tone * 0.2 + grain * 0.28);
		color *= 1.0 - 0.5 * line(cell.x, 2.0);
	} else if (pattern == 7) { // lapped weatherboard
		float up = fract(cell.y);
		float grain = noise(vec2(at.x * 3.0, floor(cell.y) * 11.0 + up * 26.0));
		color = base * (0.93 + grain * 0.12 + random(vec2(floor(cell.y), 3.0)) * 0.06);
		color *= 1.0 - smoothstep(0.84, 1.0, up) * 0.45;
	} else if (pattern == 8) { // chevron planks, slanting one way then the other
		float column = floor(cell.x);
		float slant = mod(column, 2.0) * 2.0 - 1.0;
		float row = (at.y + slant * fract(cell.x) * piece.x) / piece.y;
		float tone = random(vec2(floor(row), column));
		float grain = layered(vec2(at.x * 4.0 + tone * 40.0, row * 9.0));
		float seam = max(line(row, 1.0), line(cell.x, 1.5));
		color = base * (0.8 + tone * 0.3 + grain * 0.22) * (1.0 - 0.4 * seam);
		rough += seam * 0.4;
	} else if (pattern == 9) { // six-sided tiles
		vec2 size = vec2(1.0, 1.7320508);
		vec2 one = mod(cell, size) - size * 0.5;
		vec2 other = mod(cell - size * 0.5, size) - size * 0.5;
		vec2 from_middle = dot(one, one) < dot(other, other) ? one : other;
		vec2 folded = abs(from_middle);
		float edge = max(folded.x, dot(folded, vec2(0.5, 0.8660254)));
		float grout = smoothstep(0.455, 0.475, edge);
		color *= 0.9 + random(floor((cell - from_middle) * 3.0)) * 0.18;
		color = mix(color, base * 0.45 + vec3(0.12), grout);
		rough += grout * 0.6;
	} else if (pattern == 10) { // two-colour checks
		float dark = mod(floor(cell.x) + floor(cell.y), 2.0);
		color = mix(color, color * 0.1, dark) * (0.95 + random(floor(cell)) * 0.08);
		color *= 1.0 - 0.3 * max(line(cell.x, 1.0), line(cell.y, 1.0));
	} else if (pattern == 11) { // terrazzo, stone chips set in cement
		for (int layer = 0; layer < 3; layer++) {
			vec2 grid = at * (16.0 + float(layer) * 9.0) + float(layer) * 7.3;
			vec2 spot = floor(grid);
			vec2 shift = vec2(random(spot), random(spot + 4.1)) * 0.5 + 0.25;
			vec2 away = fract(grid) - shift;
			float chip = 1.0 - smoothstep(0.2, 0.25, length(away) + noise(grid * 4.0) * 0.1);
			float kind = random(spot + 9.7);
			vec3 stone = kind < 0.25 ? vec3(0.62, 0.3, 0.2) : kind < 0.5 ? vec3(0.16, 0.24, 0.3)
					: kind < 0.75 ? vec3(0.72, 0.55, 0.28) : vec3(0.9, 0.88, 0.84);
			color = mix(color, stone, chip * step(0.35, random(spot + 2.2)));
		}
	} else if (pattern == 12) { // basket-weave parquet
		float turned = mod(floor(cell.x) + floor(cell.y), 2.0);
		vec2 inside = turned > 0.5 ? fract(cell).yx : fract(cell);
		float strip = floor(inside.y * 4.0);
		float tone = random(floor(cell) * 7.0 + strip);
		float grain = layered(vec2(inside.x * 3.0 + tone * 30.0, inside.y * 30.0));
		float seam = max(max(line(cell.x, 1.5), line(cell.y, 1.5)),
				line((turned > 0.5 ? cell.x : cell.y) * 4.0, 1.0));
		color = base * (0.8 + tone * 0.28 + grain * 0.24) * (1.0 - 0.4 * seam);
		rough += seam * 0.4;
	} else if (pattern == 13) { // wallpaper stripes
		float wide = smoothstep(0.0, 0.02, fract(cell.x)) - smoothstep(0.5, 0.52, fract(cell.x));
		float thin = line(cell.x + 0.25, 2.0);
		color = mix(color, color * 1.22 + 0.04, wide);
		color = mix(color, color * 0.75, thin);
	} else if (pattern == 14) { // wallpaper dots
		vec2 grid = cell + vec2(mod(floor(cell.y), 2.0) * 0.5, 0.0);
		float dot_here = 1.0 - smoothstep(0.17, 0.2, length(fract(grid) - 0.5));
		color = mix(color, vec3(0.97, 0.94, 0.88), dot_here);
	} else if (pattern == 15) { // wallpaper flowers
		vec2 grid = cell + vec2(mod(floor(cell.y), 2.0) * 0.5, 0.0);
		vec2 away = fract(grid) - 0.5;
		float turn = atan(away.y, away.x) + random(floor(grid)) * 6.28;
		float petals = 0.2 + 0.07 * cos(turn * 5.0);
		float bloom = 1.0 - smoothstep(petals - 0.02, petals, length(away));
		float heart = 1.0 - smoothstep(0.055, 0.075, length(away));
		float leaf = 1.0 - smoothstep(0.08, 0.1, length((abs(away) - vec2(0.3, 0.26)) * vec2(1.0, 1.9)));
		color = mix(color, base * 0.55 + vec3(0.02, 0.12, 0.02), leaf);
		color = mix(color, vec3(0.97, 0.9, 0.86), bloom);
		color = mix(color, vec3(0.9, 0.62, 0.18), heart);
	} else if (pattern == 17) { // asphalt: dark, gritty, stained and cracked
		float grit = step(0.8, random(floor(at * 150.0)));
		float pit = step(0.92, random(floor(at * 95.0) + 5.0));
		color = base * (0.8 + noise(at * 55.0) * 0.35 + layered(at * 5.0) * 0.2);
		color *= 1.0 - smoothstep(0.55, 0.82, layered(at * 0.7 + 3.0)) * 0.4;
		color += vec3(grit * 0.1 - pit * 0.05);
		float crack = 1.0 - smoothstep(0.0, 0.012, abs(layered(at * 1.1 + 21.0) - 0.5));
		color *= 1.0 - crack * 0.55 * step(0.56, layered(at * 0.3 + 7.0));
		rough = 0.92;
	} else if (pattern == 18) { // pavers in running bond with sand joints
		float row = floor(cell.y);
		float along = cell.x + mod(row, 2.0) * 0.5;
		float tone = random(vec2(floor(along), row));
		float joint = max(line(along, 1.8), line(cell.y, 1.8));
		float bevel = max(line(along, 5.0), line(cell.y, 5.0));
		vec3 stone = base * (0.76 + tone * 0.42);
		stone *= 0.9 + layered(at * 16.0 + tone * 30.0) * 0.22;
		stone *= 1.0 - 0.12 * bevel;
		vec3 sand = vec3(0.6, 0.54, 0.44) * (0.75 + noise(at * 90.0) * 0.35);
		color = mix(stone, sand, joint);
		rough = 0.85 + joint * 0.1;
	} else if (pattern == 19) { // flagstone: irregular slabs with grout
		vec3 v = voronoi(at / piece.x);
		float edge = v.y - v.x;
		float tone = v.z;
		vec3 stone = base * (0.68 + tone * 0.5) * (0.88 + layered(at * 11.0 + tone * 20.0) * 0.28);
		stone *= 0.82 + 0.18 * smoothstep(0.0, 0.3, edge);
		vec3 grout = vec3(0.34, 0.32, 0.29) * (0.8 + noise(at * 60.0) * 0.3);
		color = mix(grout, stone, smoothstep(0.02, 0.07, edge));
		rough = 0.88;
	} else if (pattern == 20) { // concrete slabs with control joints, stains and hairline cracks
		color = base * (0.88 + layered(at * 2.2) * 0.17 + noise(at * 80.0) * 0.06);
		color *= 1.0 - smoothstep(0.6, 0.85, layered(at * 0.5 + 2.0)) * 0.24;
		color *= 1.0 - step(0.985, random(floor(at * 120.0))) * 0.25;
		float joint = max(line(cell.x, 1.8), line(cell.y, 1.8));
		color *= 1.0 - joint * 0.5;
		float crack = 1.0 - smoothstep(0.0, 0.01, abs(layered(at * 0.8 + 31.0) - 0.5));
		color *= 1.0 - crack * 0.4 * step(0.6, layered(at * 0.25 + 8.0));
		rough = 0.8;
	} else if (pattern == 21) { // pebbles: a bed of small rounded stones
		vec3 v = voronoi(at / piece.x);
		float kind = v.z;
		vec3 stone = kind < 0.3 ? vec3(0.66, 0.62, 0.55) : kind < 0.55 ? vec3(0.5, 0.48, 0.46)
				: kind < 0.8 ? vec3(0.76, 0.69, 0.56) : vec3(0.4, 0.34, 0.28);
		stone *= base / vec3(0.62, 0.59, 0.54);
		float dome = 1.0 - smoothstep(0.0, 0.6, v.x);
		stone *= 0.55 + dome * 0.65;
		color = mix(stone, base * 0.22, smoothstep(0.4, 0.66, v.x));
		color *= 0.94 + noise(at * 70.0) * 0.1;
		rough = 0.96;
	} else if (pattern == 22) { // cobblestones: rounded setts in offset rows
		float row = floor(cell.y);
		float along = cell.x + mod(row, 2.0) * 0.5 + random(vec2(row, 1.0)) * 0.3;
		vec2 inside = (vec2(fract(along), fract(cell.y)) - 0.5) * 2.0;
		float r = pow(pow(abs(inside.x), 4.0) + pow(abs(inside.y), 4.0), 0.25);
		float tone = random(vec2(floor(along), row));
		vec3 stone = base * (0.66 + tone * 0.55) * (0.78 + (1.0 - r) * 0.4);
		stone *= 0.92 + layered(at * 25.0 + tone * 30.0) * 0.18;
		color = mix(stone, base * 0.2, smoothstep(0.76, 0.96, r));
		rough = 0.9;
	} else if (pattern == 16) { // wallpaper diamonds
		vec2 slanted = vec2(cell.x + cell.y, cell.x - cell.y);
		float dark = mod(floor(slanted.x) + floor(slanted.y), 2.0);
		color *= 1.0 - dark * 0.16;
		color = mix(color, vec3(0.86, 0.72, 0.42),
				max(line(slanted.x + 0.5, 1.0), line(slanted.y + 0.5, 1.0)) * 0.7);
	}
	return color;
}
