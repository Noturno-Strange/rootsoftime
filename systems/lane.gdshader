shader_type canvas_item;
uniform sampler2D earth : source_color, filter_linear_mipmap;

// The rectangle covers the two missing links between the painted paths.
float segment(vec2 p, vec2 a, vec2 b) {
	vec2 span = b - a;
	return length(p - a - span * clamp(dot(p-a,span)/dot(span,span),0.0,1.0));
}
varying vec2 map_position;
varying vec4 light_tint;
void vertex() {
	map_position = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
	light_tint = COLOR;
}
void fragment() {
	vec2 p = map_position;
	float orchard = min(segment(p,vec2(1050,741),vec2(1214,669)),segment(p,vec2(1214,669),vec2(1320,570)));
	orchard = min(orchard,segment(p,vec2(1320,570),vec2(1388,497)));
	orchard = min(orchard,segment(p,vec2(1388,497),vec2(1460,457)));
	orchard = min(orchard,segment(p,vec2(1460,457),vec2(1650,450)));
	float fair = min(segment(p,vec2(1140,740),vec2(1285,845)),segment(p,vec2(1285,845),vec2(1435,935)));
	fair = min(fair,segment(p,vec2(1435,935),vec2(1545,1015)));
	fair = min(fair,segment(p,vec2(1545,1015),vec2(1568,1135)));
	vec2 t_a = fract((p - vec2(900.0, 300.0)) * vec2(0.00075, 0.00085));
	vec2 t_b = fract((p - vec2(710.0, 470.0)) * vec2(0.00075, 0.00085));
	float blend = smoothstep(0.0, 0.35, min(min(t_a.x, 1.0 - t_a.x), min(t_a.y, 1.0 - t_a.y)));
	vec2 safe_a = vec2(0.24, 0.38) + t_a * vec2(0.18, 0.16);
	vec2 safe_b = vec2(0.27, 0.41) + t_b * vec2(0.18, 0.16);
	vec3 soil = mix(texture(earth, safe_b).rgb, texture(earth, safe_a).rgb, blend);
	float grain = texture(earth, safe_a).g;
	float edges = min(orchard-28.0,fair-34.0)+(grain-0.55)*26.0+3.5*sin(p.x*0.073+p.y*0.048);
	float ends = smoothstep(0.0,110.0,p.x-1050.0)*smoothstep(0.0,125.0,1720.0-p.x)*smoothstep(0.0,110.0,1180.0-p.y);
	COLOR = light_tint * vec4(soil,(1.0-smoothstep(-10.0,15.0,edges))*ends*0.92);
}
