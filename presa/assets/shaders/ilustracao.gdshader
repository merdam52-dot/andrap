shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, hint_default_transparent;
uniform bool espelhar = false;
uniform float brilho = 0.62;
uniform float avanco_profundidade = 0.0;

void vertex() {
	vec3 origem = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 direita = INV_VIEW_MATRIX[0].xyz;
	vec3 acima = INV_VIEW_MATRIX[1].xyz;
	vec3 p = origem + direita * VERTEX.x * sx + acima * VERTEX.y * sy;
	p += INV_VIEW_MATRIX[2].xyz * avanco_profundidade;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec2 uv = UV;
	if (espelhar) {
		uv.x = 1.0 - uv.x;
	}
	vec4 c = texture(textura, uv);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 escuro = mix(vec3(l), c.rgb, 0.48) * vec3(0.76, 0.85, 0.94);
	ALBEDO = escuro * brilho;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
