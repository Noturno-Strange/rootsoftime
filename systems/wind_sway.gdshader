shader_type canvas_item;

global uniform float forest_sunlight;

uniform float speed = 1.65;
uniform float amplitude = 2.0;
uniform float phase_offset = 0.0;
uniform float sprite_h = 200.0;
uniform float grounding_strength : hint_range(0.0, 1.0) = 0.28;
uniform vec3 ground_tint : source_color = vec3(0.56, 0.62, 0.42);

varying float v_height_t;

void vertex() {
	v_height_t = clamp(-VERTEX.y / max(sprite_h, 1.0), 0.0, 1.0);
	float sway = pow(v_height_t, 1.6);
	VERTEX.x += sin(TIME * speed + phase_offset) * amplitude * sway;
}

void fragment() {
	vec4 tex = COLOR;
	if (tex.a < 0.01) {
		discard;
	}
	vec3 col = tex.rgb;
	// Oclusão suave de contato e rebote do solo na base do tronco/arbusto (sem escurecer demais)
	float base_ao = 1.0 - smoothstep(0.0, 0.15, v_height_t);
	col = mix(col, col * ground_tint, base_ao * grounding_strength);
	// Claridade solar quente no topo da copa
	float sun_top = smoothstep(0.45, 0.96, v_height_t);
	col += vec3(0.048, 0.042, 0.012) * sun_top * (0.55 + 0.65 * forest_sunlight);
	// Micro-suavização na linha exata do solo
	float foot_feather = smoothstep(0.0, 0.016, v_height_t);
	COLOR = vec4(col, tex.a * mix(0.86, 1.0, foot_feather));
}
