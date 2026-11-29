shader_type canvas_item;

uniform float fade_left = 0.0;
uniform float fade_top = 0.0;
uniform float force_opaque_after_top = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float alpha = tex.a;
	if (fade_left > 0.0) {
		alpha *= smoothstep(0.0, fade_left, UV.x);
	}
	if (fade_top > 0.0) {
		float top_mask = smoothstep(0.0, fade_top, UV.y);
		if (force_opaque_after_top > 0.0) {
			alpha = mix(alpha, 1.0, smoothstep(fade_top * 0.45, force_opaque_after_top, UV.y)) * top_mask;
		} else {
			alpha *= top_mask;
		}
	}
	COLOR = vec4(tex.rgb, alpha);
}
