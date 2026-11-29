shader_type canvas_item;

uniform vec3 tint_a = vec3(1.0, 1.0, 1.0);
uniform float hue_shift = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 hsv = rgb2hsv(tex.rgb);
	// Strictly preserve all warm skin/leather/hair tones (R >= G >= B in warm orange-red range).
	bool is_warm_skin_or_wood = (tex.r >= tex.g * 0.98 && tex.g >= tex.b * 0.95 && (hsv.x < 0.145 || hsv.x > 0.92));
	if (!is_warm_skin_or_wood && hsv.y > 0.18) {
		hsv.x = fract(hsv.x + hue_shift);
		hsv.y = clamp(hsv.y * 0.85, 0.0, 0.72);
		vec3 shifted = hsv2rgb(hsv);
		tex.rgb = mix(shifted, shifted * tint_a, 0.35);
	}
	COLOR = tex;
}
