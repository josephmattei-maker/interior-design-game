// The camera lens: a miniature-model soft focus at the top and bottom of the screen, then optional
// chromatic fringes, motion blur, sun flare, film grain and darker corners.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
// Half the height of the sharp band, as part of the screen, and where its middle is.
uniform float sharp : hint_range(0.0, 0.5) = 0.26;
uniform float center : hint_range(0.0, 1.0) = 0.52;
uniform float blur : hint_range(0.0, 4.0) = 2.2;
uniform float vignette : hint_range(0.0, 1.0) = 0.22;
uniform float grain : hint_range(0.0, 1.0) = 0.0;
uniform float chroma : hint_range(0.0, 1.0) = 0.0;
uniform float flare : hint_range(0.0, 1.0) = 0.0;
// Where the sun is on screen and how visible it is. Set every frame by CameraExtras.
uniform vec2 flare_pos = vec2(0.8, 0.2);
uniform float flare_power : hint_range(0.0, 1.0) = 1.0;
// Smearing along the way the camera is moving, as part of the screen. Set every frame.
uniform float motion_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 motion = vec2(0.0);

vec3 soft(vec2 uv, float level, vec2 pixel) {
	vec3 color = textureLod(screen, uv, level).rgb;
	if (level > 0.01) {
		vec2 step = pixel * exp2(level) * 0.75;
		color += textureLod(screen, uv + vec2(step.x, step.y), level).rgb;
		color += textureLod(screen, uv + vec2(-step.x, step.y), level).rgb;
		color += textureLod(screen, uv + vec2(step.x, -step.y), level).rgb;
		color += textureLod(screen, uv - vec2(step.x, step.y), level).rgb;
		color /= 5.0;
	}
	return color;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ring(vec2 uv, vec2 at, float radius, float width, float ratio) {
	float d = length((uv - at) * vec2(ratio, 1.0));
	return exp(-pow((d - radius) / width, 2.0));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float ratio = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float level = smoothstep(sharp, 0.5, abs(uv.y - center)) * blur;
	vec2 middle = uv - 0.5;
	vec3 color;
	vec2 smear = motion * motion_amount;
	if (dot(smear, smear) > 0.0000004) {
		color = vec3(0.0);
		for (int i = 0; i < 9; i++) {
			color += soft(uv + smear * (float(i) / 8.0 - 0.5), level, SCREEN_PIXEL_SIZE);
		}
		color /= 9.0;
	} else {
		color = soft(uv, level, SCREEN_PIXEL_SIZE);
	}
	if (chroma > 0.0) {
		vec2 fringe = middle * chroma * (0.006 + 0.03 * dot(middle, middle));
		color.r = soft(uv + fringe, level, SCREEN_PIXEL_SIZE).r;
		color.b = soft(uv - fringe, level, SCREEN_PIXEL_SIZE).b;
	}
	if (flare > 0.0) {
		vec2 axis = flare_pos - vec2(0.5);
		float glow = exp(-pow(length((uv - flare_pos) * vec2(ratio, 1.0)) * 5.0, 2.0));
		vec3 add = vec3(1.0, 0.86, 0.62) * glow * 0.5;
		add += vec3(1.0, 0.9, 0.7) * exp(-abs(uv.y - flare_pos.y) * 70.0) * exp(-abs(uv.x - flare_pos.x) * 3.5) * 0.18;
		add += vec3(0.4, 0.7, 1.0) * ring(uv, vec2(0.5) - axis * 0.55, 0.07, 0.012, ratio) * 0.35;
		add += vec3(1.0, 0.6, 0.3) * ring(uv, vec2(0.5) - axis * 1.1, 0.12, 0.02, ratio) * 0.25;
		add += vec3(0.6, 1.0, 0.7) * ring(uv, vec2(0.5) - axis * 1.7, 0.05, 0.01, ratio) * 0.3;
		add += vec3(0.9, 0.5, 1.0) * ring(uv, vec2(0.5) + axis * 0.8, 0.09, 0.015, ratio) * 0.2;
		color += add * flare * flare_power;
	}
	if (grain > 0.0) {
		float noise = hash(uv * vec2(1920.0, 1080.0) + fract(TIME) * vec2(37.0, 91.0)) - 0.5;
		color += noise * grain * 0.22;
	}
	color *= 1.0 - vignette * smoothstep(0.25, 0.75, length(middle));
	COLOR = vec4(color, 1.0);
}
