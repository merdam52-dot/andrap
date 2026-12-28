shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, hint_default_black;
uniform float brilho = 1.0;

void fragment() {
	ALBEDO = texture(textura, UV).rgb * brilho;
}
