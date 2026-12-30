shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float vento = 0.05;
uniform float brilho = 0.0;
varying float var_cor;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = 1.0 - UV.y;
	var_cor = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 437.58);
	VERTEX.x += sin(TIME * 1.7 + o.x * 0.7 + o.z * 0.4) * vento * h * h;
	VERTEX.z += cos(TIME * 1.3 + o.z * 0.6) * vento * 0.6 * h * h;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 c = texture(tex, UV);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = c.rgb * tinta * (0.75 + 0.5 * var_cor);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * brilho;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
