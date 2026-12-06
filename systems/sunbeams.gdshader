shader_type canvas_item;
render_mode blend_add;

uniform float intensity = 0.0;
uniform vec3 beam_color = vec3(1.0, 0.86, 0.55);
uniform vec2 cam_center = vec2(0.0, 0.0);
uniform vec2 view_world_size = vec2(969.0, 545.0);

void fragment() {
	if (intensity <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 wp = cam_center + (UV - vec2(0.5)) * view_world_size;
		// Feixes diagonais da esquerda-acima para a direita-abaixo, coerentes com sombras para a direita.
		float diag = wp.x * 0.0068 - wp.y * 0.0048;
		float sway = sin(TIME * 0.22 + wp.y * 0.0021) * 0.35;
		float ray_a = pow(smoothstep(0.12, 0.94, sin(diag + sway) * 0.5 + 0.5), 1.65);
		float ray_b = pow(smoothstep(0.20, 0.96, sin(diag * 1.65 - sway * 0.7 + 1.4) * 0.5 + 0.5), 2.0);
		float canopy_gap = smoothstep(-0.40, 0.75, sin(wp.x * 0.0031 + wp.y * 0.0027));
		float height_fade = smoothstep(1.06, 0.06, UV.y);
		float beam = (ray_a * 0.65 + ray_b * 0.35) * (0.48 + 0.52 * canopy_gap) * height_fade;
		COLOR = vec4(beam_color * beam * intensity, 1.0);
	}
}
