shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D desgaste_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

uniform vec3 tinta : source_color = vec3(1.0);
uniform float escala = 0.5;
uniform float saturacao = 0.7;
uniform float pintura = 0.0;   // 1 = a tinta substitui a cor da textura
uniform float ganho = 1.0;
uniform float desgaste = 0.0;  // ferrugem ou sujeira exposta
uniform float sujeira = 0.6;
uniform float rugosidade = 1.0;
uniform float metal = 0.0;
uniform float relevo = 1.0;
uniform bool local_uv = false;

varying vec3 pos;
varying vec3 nrm;
varying float altura;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	altura = w.y;
	if (local_uv) {
		pos = VERTEX + MODEL_MATRIX[3].xyz * 0.37;
		nrm = NORMAL;
	} else {
		pos = w;
		nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

void fragment() {
	vec3 a = abs(nrm);
	vec2 uv;
	if (a.y > a.x && a.y > a.z) {
		uv = pos.xz;
	} else if (a.x > a.z) {
		uv = vec2(pos.z, -pos.y);
	} else {
		uv = vec2(pos.x, -pos.y);
	}
	vec2 t = uv * escala;
	vec3 c = texture(cor_tex, t).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, saturacao) * tinta;
	c = mix(c, tinta * clamp(0.55 + l * 1.6, 0.4, 1.3), pintura) * ganho;

	vec3 arm = texture(arm_tex, t).rgb;
	float r = arm.g * rugosidade;
	float m = metal;

	vec3 n1 = texture(ruido, uv * 0.13).rgb;
	vec3 n2 = texture(ruido, uv * 0.7 + 0.2).rgb;
	if (desgaste > 0.0) {
		float d = smoothstep(0.0, 0.06, (n1.g * 0.6 + n2.b * 0.4) - (0.72 - desgaste * 0.4));
		vec3 dc = texture(desgaste_tex, t * 1.3).rgb * vec3(0.75, 0.6, 0.5);
		c = mix(c, dc, d);
		r = mix(r, 0.9, d);
		m *= 1.0 - d;
	}
	// Escorridos verticais e sujeira junto ao chão.
	float vertical = 1.0 - step(0.7, a.y);
	float esc = texture(ruido, vec2(uv.x * 0.9, uv.y * 0.06)).g;
	float base = (1.0 - smoothstep(0.0, 1.1 + n2.r, altura)) * vertical;
	float s = clamp((base * 0.7 + smoothstep(0.5, 0.75, esc) * 0.45 * vertical + (n1.r - 0.4) * 0.6) * sujeira, 0.0, 0.85);
	c = mix(c, c * vec3(0.32, 0.29, 0.25), s);

	ALBEDO = c * mix(1.0, arm.r, 0.7);
	ROUGHNESS = clamp(r, 0.05, 1.0);
	METALLIC = m;
	SPECULAR = 0.4;
	NORMAL_MAP = texture(nor_tex, t).rgb;
	NORMAL_MAP_DEPTH = relevo;
}
