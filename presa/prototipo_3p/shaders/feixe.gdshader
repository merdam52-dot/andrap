shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.8, 0.5);
uniform float forca = 0.12;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float altura = 4.0;
varying float v;
varying vec3 w;

void vertex() {
	v = clamp(VERTEX.y / altura + 0.5, 0.0, 1.0);
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.5);
	float queda = pow(v, 1.6) * smoothstep(1.0, 0.93, v);
	float n = texture(ruido, w.xz * 0.15 + vec2(w.y * 0.1 + TIME * 0.02, TIME * 0.01)).r;
	float perto = smoothstep(0.5, 3.0, length(VERTEX));
	ALBEDO = cor * forca * f * queda * (0.5 + n) * perto;
}
