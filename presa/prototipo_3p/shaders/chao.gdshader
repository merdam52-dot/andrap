shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D asfalto_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asfalto_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concreto_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concreto_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terra_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terra_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 reflexo : source_color = vec3(0.2, 0.25, 0.32);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float caixa(vec2 p, vec2 c, vec2 m) {
	vec2 d = abs(p - c) - m;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

vec3 dessat(vec3 c, float s) {
	return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, s);
}

void fragment() {
	vec2 p = mundo.xz;
	vec3 n1 = texture(ruido, p * 0.021).rgb;
	vec3 n2 = texture(ruido, p * 0.11 + 0.37).rgb;
	vec3 n3 = texture(ruido, p * 0.6).rgb;

	// Estrada ao longo de X e pátio do posto.
	float estrada = abs(p.y - 13.0) - 3.6;
	float patio = caixa(p, vec2(-1.0, -1.5), vec2(15.5, 12.5));
	float borda = min(estrada, patio) + (n2.r - 0.5) * 3.0 + (n3.g - 0.5) * 0.8;
	float terra = smoothstep(-0.1, 0.25, borda);

	float laje = caixa(p, vec2(0.0, 0.0), vec2(7.5, 4.6)) + (n2.g - 0.5) * 0.3;
	float conc = 1.0 - smoothstep(-0.02, 0.02, laje);

	vec2 ua = p / 3.0;
	vec3 ca = mix(texture(asfalto_cor, ua).rgb, texture(asfalto_cor, vec2(ua.y, -ua.x) * 0.61 + 0.3).rgb, smoothstep(0.4, 0.6, n2.r));
	ca = dessat(ca, 0.5) * (0.62 + 0.5 * n1.g);
	vec3 na = texture(asfalto_nor, ua).rgb;

	vec2 uc = p / 4.5;
	vec3 cc = dessat(texture(concreto_cor, uc).rgb, 0.35) * 1.25;
	vec2 junta = abs(fract(p / vec2(3.75, 2.3) + 0.5) - 0.5) * vec2(3.75, 2.3);
	float j = 1.0 - smoothstep(0.008, 0.025, min(junta.x, junta.y));
	cc *= 1.0 - 0.6 * j;
	// Óleo perto das bombas.
	float oleo = exp(-length((p - vec2(-3.6, 1.2)) * vec2(0.5, 0.7))) + exp(-length((p - vec2(3.8, -1.0)) * vec2(0.5, 0.7)));
	cc *= 1.0 - 0.65 * smoothstep(0.25, 0.6, oleo + (n2.g - 0.5));
	vec3 nc = texture(concreto_nor, uc).rgb;

	vec3 c = mix(ca, cc, conc);
	vec3 n = mix(na, nc, conc);

	// Faixas gastas da estrada.
	float gasto = smoothstep(0.38, 0.62, n2.b * 0.6 + n3.r * 0.4);
	float centro = (1.0 - smoothstep(0.06, 0.08, abs(p.y - 13.0))) * step(fract(p.x / 6.0), 0.5);
	float lateral = 1.0 - smoothstep(0.05, 0.07, abs(abs(p.y - 13.0) - 3.2));
	c = mix(c, vec3(0.42, 0.30, 0.10), centro * gasto * 0.8);
	c = mix(c, vec3(0.45, 0.45, 0.42), lateral * gasto * 0.7);

	// Sujeira acumulada nas bordas.
	float sujo = smoothstep(-2.5, 0.0, borda) * (0.5 + n2.r);
	vec2 ut = p / 3.2;
	vec3 ct = dessat(texture(terra_cor, ut).rgb, 0.55) * (0.55 + 0.6 * n1.r);
	vec3 nt = texture(terra_nor, ut).rgb;
	c = mix(c, ct, clamp(sujo * 0.6, 0.0, 1.0));
	c = mix(c, ct, terra);
	n = mix(n, nt, terra);

	// Poças e asfalto úmido.
	float campo = n1.b * 0.55 + n2.r * 0.45;
	float umido = smoothstep(0.46, 0.56, campo) * (1.0 - terra * 0.7);
	float poca = smoothstep(0.565, 0.585, campo) * (1.0 - terra);
	c *= mix(1.0, 0.62, umido);
	c *= mix(1.0, 0.55, poca);

	ALBEDO = c;
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), poca);
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = mix(mix(0.88, 0.5, umido), 0.08, poca);
	SPECULAR = mix(0.35, 0.7, poca);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = reflexo * (poca * (0.08 + 0.9 * fres) + umido * fres * 0.12);
}
