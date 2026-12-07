shader_type canvas_item;

global uniform float forest_sunlight;
global uniform float flood_level;

uniform bool painted_river = false;
uniform sampler2D bank_edges : filter_linear, repeat_disable;
uniform float fade_left = 0.0;
uniform float fade_top = 0.0;
uniform float force_opaque_after_top = 0.0;
uniform float radial_feather = 0.0;

uniform sampler2D low_grass : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 ground_position;
varying vec4 ground_modulate;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	ground_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float alpha = tex.a;
	float wave = (sin(UV.y * 42.0) * 0.5 + cos(UV.x * 37.0 + UV.y * 19.0) * 0.5) * 0.018;
	if (fade_left > 0.0) {
		alpha *= smoothstep(0.0, fade_left, UV.x + wave);
	}
	if (fade_top > 0.0) {
		float top_mask = smoothstep(0.0, fade_top, UV.y + wave);
		if (force_opaque_after_top > 0.0) {
			alpha = mix(alpha, 1.0, smoothstep(fade_top * 0.45, force_opaque_after_top, UV.y + wave)) * top_mask;
		} else {
			alpha *= top_mask;
		}
	}
	if (radial_feather > 0.0) {
		vec2 d = (UV - vec2(0.5)) * 2.0;
		float dist = length(d) + (sin(UV.x * 28.0) * cos(UV.y * 24.0)) * 0.045;
		alpha *= 1.0 - smoothstep(1.0 - radial_feather, 1.02, dist);
	}
	// A cor da pintura delimita capim, trilha e água. A escala vem do chão em pixels.
	vec2 p = ground_position;
	float grass = smoothstep(-0.005, 0.045, tex.g - tex.r)
		* smoothstep(0.035, 0.12, tex.g - tex.b);
	float water = smoothstep(0.018, 0.07, min(tex.g, tex.b) - tex.r);
	if (painted_river) {
		vec2 banks = texture(bank_edges, vec2(0.5, UV.y)).rg;
		float feather = 4.0 * TEXTURE_PIXEL_SIZE.x;
		float bank_shift = (flood_level - 0.5) * 0.032;
		float bx = max(0.0, banks.x - bank_shift);
		float by = min(1.0, banks.y + bank_shift);
		water = smoothstep(bx - feather, bx + feather, UV.x)
			* (1.0 - smoothstep(by - feather, by + feather, UV.x));
		float rim = (smoothstep(bx - feather * 5.0, bx, UV.x) * (1.0 - smoothstep(bx, bx + feather, UV.x)))
			+ (smoothstep(by - feather, by, UV.x) * (1.0 - smoothstep(by, by + feather * 5.0, UV.x)));
		grass *= 1.0 - water;
		// Cheia escurece e umedece a margem; Vazante clareia a borda arenosa exposta.
		tex.rgb = mix(tex.rgb, tex.rgb * mix(vec3(1.18, 1.10, 0.94), vec3(0.68, 0.72, 0.64), flood_level), rim * 0.72);
	}
	vec3 nearby = textureLod(TEXTURE, UV, 1.5).rgb;
	vec3 surface = tex.rgb + (tex.rgb - nearby) * 0.42 * (1.0 - water);
	float bare = clamp((1.0 - grass) * (1.0 - water), 0.0, 1.0);
	if (bare > 0.0) {
		vec3 grain_a = texture(low_grass, p / vec2(88.0, 68.0) + 0.13).rgb;
		vec3 grain_b = texture(low_grass, p.yx / vec2(46.0, 38.0) + 0.59).rgb;
		float lum_a = dot(grain_a, vec3(0.30, 0.58, 0.12)) - 0.36;
		float lum_b = dot(grain_b, vec3(0.30, 0.58, 0.12)) - 0.36;
		float soil_detail = clamp(lum_a * 0.34 + lum_b * 0.24, -0.09, 0.09);
		float patch_tone = sin(p.x * 0.017 + sin(p.y * 0.021) * 1.4) * 0.035;
		surface = clamp(surface + vec3(soil_detail + patch_tone, soil_detail * 0.92 + patch_tone * 0.85, soil_detail * 0.78 + patch_tone * 0.70) * bare, 0.0, 1.0);
	}
	if (grass > 0.0) {
		float patch = smoothstep(-0.65, 0.65, sin(p.x * 0.009 + sin(p.y * 0.013)) + cos(p.y * 0.017));
		vec2 bend = vec2(sin(p.y * 0.012), cos(p.x * 0.014)) * 7.0;
		vec3 short_blades = texture(low_grass, (p + bend) / vec2(128.0, 96.0)).rgb;
		vec3 longer_blades = texture(low_grass, (p.yx - bend) / vec2(160.0, 208.0) + 0.37).rgb;
		vec3 cover = mix(short_blades, longer_blades, patch);
		vec3 local_color = textureLod(TEXTURE, UV, 4.0).rgb;
		surface = mix(surface, cover * 0.80 + local_color * 0.23, grass * 0.95);
		// Feixes de luz nas aberturas da copa, ancorados ao chão.
		float diagonal = (p.x - p.y * 0.42) * 0.023;
		float opening = smoothstep(0.66, 1.0, sin(diagonal + 0.35 * sin(p.y * 0.015 + TIME * 0.12)));
		surface += vec3(0.063, 0.049, 0.018) * forest_sunlight * opening * patch * grass;
	}
	if (water > 0.0) {
		float flow = TIME * 0.68;
		float r1 = sin(p.y * 0.11 + sin(p.x * 0.014 + flow * 0.7) * 2.1 + flow * 0.35);
		float r2 = sin(p.y * 0.21 - cos(p.x * 0.019 - flow * 0.55) * 1.6 - flow * 0.45);
		float edge_t = smoothstep(0.05, 0.85, water);
		vec3 current = texture(TEXTURE, UV).rgb;
		float bed_tone = sin(p.x * 0.008 + sin(p.y * 0.011) * 1.3) * 0.5 + 0.5;
		vec3 riverbed = mix(vec3(0.20, 0.25, 0.18), vec3(0.29, 0.28, 0.20), bed_tone);
		vec3 translucent_base = mix(riverbed, current * vec3(0.82, 1.03, 1.06), 0.58 + 0.24 * edge_t);
		float streak = smoothstep(0.55, 0.96, r1 * 0.5 + 0.5) * smoothstep(0.45, 0.95, r2 * 0.5 + 0.5);
		float canopy_ref = smoothstep(-0.3, 0.8, sin(p.x * 0.011 + p.y * 0.009)) * 0.22;
		vec3 water_tint = mix(translucent_base, translucent_base * vec3(0.92, 0.96, 0.88), canopy_ref);
		vec3 sun_spark = mix(vec3(0.04, 0.08, 0.08), vec3(0.09, 0.12, 0.08), forest_sunlight);
		surface = mix(surface, water_tint + sun_spark * streak * 0.65, water);
	}
	COLOR = vec4(surface, alpha) * ground_modulate;
}
