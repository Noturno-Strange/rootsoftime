shader_type canvas_item;

uniform float fade_left = 0.0;
uniform float fade_top = 0.0;
uniform float force_opaque_after_top = 0.0;
uniform float radial_feather = 0.0;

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
	COLOR = vec4(tex.rgb, alpha);
}
