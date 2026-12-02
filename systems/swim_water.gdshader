shader_type canvas_item;

uniform float sprite_h = 92.0;
uniform float submerge = 0.44;
uniform float swim_phase = 0.0;

varying float v_height_norm;
varying float v_local_x;

void vertex() {
	v_height_norm = clamp(-VERTEX.y / max(sprite_h, 1.0), 0.0, 1.0);
	v_local_x = VERTEX.x;
}

void fragment() {
	vec4 c = COLOR;
	float wave = submerge + sin(v_local_x * 0.14 + TIME * 4.2 + swim_phase) * 0.022;
	if (v_height_norm < wave - 0.032) {
		c.a = 0.0;
	} else if (v_height_norm < wave + 0.048) {
		float rim = 1.0 - smoothstep(wave - 0.015, wave + 0.048, v_height_norm);
		c.rgb = mix(c.rgb, vec3(0.76, 0.94, 0.97), rim * 0.72 * c.a);
		c.a *= smoothstep(wave - 0.032, wave - 0.004, v_height_norm);
	}
	COLOR = c;
}
