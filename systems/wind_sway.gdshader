shader_type canvas_item;

uniform float speed = 1.65;
uniform float amplitude = 2.0;
uniform float phase_offset = 0.0;
uniform float sprite_h = 200.0;

void vertex() {
	float sway = pow(clamp(-VERTEX.y / max(sprite_h, 1.0), 0.0, 1.0), 1.6);
	VERTEX.x += sin(TIME * speed + phase_offset) * amplitude * sway;
}
