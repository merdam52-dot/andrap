shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float intensidade = 0.32;

void vertex() {
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = (1.0 - smoothstep(0.15, 1.0, r));
	ALBEDO = vec3(1.0, 0.88, 0.62);
	ALPHA = a * intensidade;
}
