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
		float feather = 3.0 * TEXTURE_PIXEL_SIZE.x;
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
		float phase = p.y * 0.17 + sin(p.x * 0.035 + TIME * 0.55) + TIME * 1.2;
		vec2 drift = vec2(sin(phase), cos(phase * 0.48)) * TEXTURE_PIXEL_SIZE * 0.85;
		vec3 current = texture(TEXTURE, UV + drift).rgb;
		float crests = smoothstep(0.82, 1.0, sin(phase)) * smoothstep(0.25, 0.95, sin(p.x * 0.06 + p.y * 0.027 - TIME * 0.64));
		surface = mix(surface, current * vec3(0.77, 1.03, 1.15) + vec3(0.10, 0.16, 0.14) * crests, water);
	}
	COLOR = vec4(surface, alpha) * ground_modulate;
}
