shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, hint_default_transparent;
uniform float brilho = 0.9;

void vertex() {
	vec3 direita = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 acima = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 origem = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 p = origem + direita * VERTEX.x * sx + acima * VERTEX.y * sy;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec4 c = texture(textura, UV);
	ALBEDO = c.rgb * brilho;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
