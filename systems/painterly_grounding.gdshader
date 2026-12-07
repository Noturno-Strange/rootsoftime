shader_type canvas_item;

global uniform float forest_sunlight;

// Integração pictórica: oclusão ambiental na base (contato com o solo),
// leve suavização da borda inferior e claro-escuro quente/frio estilo pintura a óleo/guache.
uniform float grounding_strength : hint_range(0.0, 1.0) = 0.28;
uniform float base_height : hint_range(0.02, 0.35) = 0.14;
uniform float top_warmth : hint_range(0.0, 0.3) = 0.07;
uniform vec3 ground_tint : source_color = vec3(0.58, 0.56, 0.40);
uniform float sprite_h = 200.0;

varying float v_height_t;

void vertex() {
	// VERTEX.y vai de -sprite_h (topo) até 0 (base/pés) pois offset.y = -tex_height
	v_height_t = clamp(-VERTEX.y / max(sprite_h, 1.0), 0.0, 1.0);
}

void fragment() {
	vec4 tex = COLOR;
	if (tex.a < 0.01) {
		discard;
	}
	vec3 col = tex.rgb;
	// 1. Oclusão suave de contato e rebote quente do solo na base (sem esmagar pretos)
	float base_ao = 1.0 - smoothstep(0.0, base_height, v_height_t);
	col = mix(col, col * ground_tint, base_ao * grounding_strength);
	// 2. Luz solar dourada suave no terço superior (perspectiva pictórica / volume)
	float sun_top = smoothstep(0.42, 0.96, v_height_t);
	col += vec3(0.075, 0.060, 0.018) * sun_top * top_warmth * (0.65 + 0.55 * forest_sunlight) * 2.4;
	// 3. Micro-suavização na linha exata do solo para eliminar aspecto de "adesivo recortado"
	float foot_feather = smoothstep(0.0, 0.016, v_height_t);
	COLOR = vec4(col, tex.a * mix(0.86, 1.0, foot_feather));
}
