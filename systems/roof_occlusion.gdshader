shader_type canvas_item;

global uniform float forest_sunlight;

// Abre o telhado apenas em torno da silhueta do jogador + integração pictórica na base.
uniform vec2 viewer;
uniform float reveal = 0.0;
uniform float sprite_h = 220.0;
varying vec2 world_position;
varying float v_height_t;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_height_t = clamp(-VERTEX.y / max(sprite_h, 1.0), 0.0, 1.0);
}

void fragment() {
	vec4 tex = COLOR;
	vec3 col = tex.rgb;
	// Oclusão de solo e poeira quente na base das paredes da maloca
	float base_ao = 1.0 - smoothstep(0.0, 0.14, v_height_t);
	col = mix(col, col * vec3(0.68, 0.60, 0.44), base_ao * 0.36);
	// Sol dourado na palha do telhado
	float roof_sun = smoothstep(0.50, 0.96, v_height_t);
	col += vec3(0.050, 0.038, 0.012) * roof_sun * (0.55 + 0.60 * forest_sunlight);
	float foot_feather = smoothstep(0.0, 0.018, v_height_t);
	vec2 offset = (world_position - viewer + vec2(0.0, 32.0)) / vec2(44.0, 62.0);
	float silhouette = 1.0 - smoothstep(0.68, 1.45, length(offset));
	float out_a = tex.a * mix(0.86, 1.0, foot_feather) * (1.0 - reveal * silhouette * 0.86);
	COLOR = vec4(col, out_a);
}
