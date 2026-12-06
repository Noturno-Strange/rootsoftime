shader_type canvas_item;

global uniform float forest_sunlight;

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
		water = smoothstep(banks.x - feather, banks.x + feather, UV.x)
			* (1.0 - smoothstep(banks.y - feather, banks.y + feather, UV.x));
		grass *= 1.0 - water;
	}
	vec3 nearby = textureLod(TEXTURE, UV, 1.5).rgb;
	vec3 surface = tex.rgb + (tex.rgb - nearby) * 0.38 * (1.0 - water);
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
		float flow = TIME * 0.72;
		float w1 = sin(p.x * 0.048 + p.y * 0.072 + flow) * cos(p.x * 0.031 - p.y * 0.055 + flow * 0.65);
		float w2 = sin(p.x * 0.095 - p.y * 0.064 - flow * 0.85) * 0.5 + 0.5;
		float edge_t = smoothstep(0.05, 0.85, water);
		vec3 current = texture(TEXTURE, UV).rgb;
		float bed_stone = smoothstep(0.30, 0.85, sin(p.x * 0.055 + p.y * 0.035) * cos(p.x * 0.038 - p.y * 0.062));
		vec3 riverbed = mix(vec3(0.24, 0.27, 0.19), vec3(0.36, 0.33, 0.22), bed_stone);
		vec3 translucent_base = mix(riverbed, current * vec3(0.80, 1.04, 1.08), 0.52 + 0.24 * edge_t);
		float shimmer = smoothstep(0.58, 0.95, w1 * 0.5 + 0.5) * smoothstep(0.50, 0.95, w2);
		float canopy_ref = smoothstep(-0.3, 0.8, sin(p.x * 0.015 + p.y * 0.011)) * 0.28;
		vec3 water_tint = mix(translucent_base, translucent_base * vec3(0.92, 0.96, 0.86), canopy_ref);
		vec3 sun_spark = mix(vec3(0.05, 0.11, 0.10), vec3(0.13, 0.16, 0.11), forest_sunlight);
		surface = mix(surface, water_tint + sun_spark * shimmer, water);
	}
	COLOR = vec4(surface, alpha) * ground_modulate;
}
