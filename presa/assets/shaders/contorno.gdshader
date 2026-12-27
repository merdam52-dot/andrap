shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float espessura = 0.012;
uniform vec4 cor : source_color = vec4(0.035, 0.035, 0.04, 1.0);

void vertex() {
	VERTEX += NORMAL * espessura;
}

void fragment() {
	ALBEDO = cor.rgb;
}
