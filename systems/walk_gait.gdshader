shader_type canvas_item;

uniform float walk_phase = 0.0;
uniform float walk_amp = 0.0;
uniform vec4 region_uv = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	vec2 local_uv = (UV - region_uv.xy) / max(region_uv.zw, vec2(0.0001));
	vec2 uv = UV;
	if (walk_amp > 0.001) {
		float leg_mask = smoothstep(0.60, 0.80, local_uv.y);
		float side = local_uv.x < 0.5 ? -1.0 : 1.0;
		float stride = sin(walk_phase) * 0.055 * walk_amp * leg_mask * side;
		float lift = max(0.0, sin(walk_phase + (side < 0.0 ? 0.0 : 3.14159))) * 0.028 * walk_amp * leg_mask;
		float arm_mask = smoothstep(0.32, 0.44, local_uv.y) * (1.0 - smoothstep(0.56, 0.68, local_uv.y));
		float arm_sway = -sin(walk_phase) * 0.022 * walk_amp * arm_mask * side;
		vec2 shifted = clamp(local_uv + vec2(stride + arm_sway, lift), vec2(0.002), vec2(0.998));
		uv = region_uv.xy + shifted * region_uv.zw;
	}
	COLOR = texture(TEXTURE, uv);
}
