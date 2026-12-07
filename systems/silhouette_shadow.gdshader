shader_type canvas_item;

// Sombra projetada real a partir da silhueta do próprio sprite (árvore, casa, arbusto, prop).
// Inclina e achata a silhueta no plano do chão na direção da luz solar, com penumbra suave.
uniform float skew_x = 0.56;
uniform float squash_y = 0.34;
uniform float shadow_opacity : hint_range(0.0, 0.85) = 0.34;
uniform float sprite_h = 200.0;
uniform vec3 shadow_color : source_color = vec3(0.06, 0.09, 0.04);

varying float v_height_t;

void vertex() {
	// VERTEX.y vai de -sprite_h (topo) até 0 (base no chão)
	float h_up = max(-VERTEX.y, 0.0);
	v_height_t = clamp(h_up / max(sprite_h, 1.0), 0.0, 1.0);
	// Projeta para a direita e levemente para baixo/trás sobre o solo
	VERTEX.x += h_up * skew_x;
	VERTEX.y = -h_up * squash_y + h_up * 0.06;
}

void fragment() {
	// Amostragem suavizada de 5 pontos para borda de penumbra pictórica (sem serrilhado duro)
	vec2 px = TEXTURE_PIXEL_SIZE * (1.2 + v_height_t * 2.4);
	float a = texture(TEXTURE, UV).a * 0.40;
	a += texture(TEXTURE, UV + vec2(px.x, 0.0)).a * 0.15;
	a += texture(TEXTURE, UV - vec2(px.x, 0.0)).a * 0.15;
	a += texture(TEXTURE, UV + vec2(0.0, px.y)).a * 0.15;
	a += texture(TEXTURE, UV - vec2(0.0, px.y)).a * 0.15;
	// Penumbra: mais densa perto da base/raízes, mais suave e etérea na ponta da copa
	float penumbra = mix(1.0, 0.46, smoothstep(0.05, 0.95, v_height_t));
	COLOR = vec4(shadow_color, a * shadow_opacity * penumbra);
}
