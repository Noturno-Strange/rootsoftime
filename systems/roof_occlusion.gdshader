shader_type canvas_item;

// Abre o telhado apenas em torno da silhueta do jogador.
uniform vec2 viewer;
uniform float reveal = 0.0;
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 offset = (world_position - viewer + vec2(0.0, 40.0)) / vec2(36.0, 56.0);
	float silhouette = 1.0 - smoothstep(0.73, 1.4, length(offset));
	COLOR.a *= 1.0 - reveal * silhouette * 0.77;
}
