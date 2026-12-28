shader_type spatial;
render_mode diffuse_burley;

varying vec3 mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(7.1, 3.4);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float n = fbm(p * 0.35);
	float detalhe = ruido(p * 9.0);
	vec3 terra = mix(vec3(0.12, 0.12, 0.11), vec3(0.25, 0.23, 0.19), n);
	float musgo = smoothstep(0.48, 0.72, fbm(p * 0.22 + 13.0));
	terra = mix(terra, vec3(0.13, 0.16, 0.12), musgo * 0.75);
	terra *= 0.85 + detalhe * 0.3;

	// Estrada que atravessa o mapa no eixo X.
	float borda = abs(p.y + 1.0) + (n - 0.5) * 0.8;
	float estrada = 1.0 - smoothstep(2.25, 2.65, borda);
	vec3 asfalto = vec3(0.16, 0.17, 0.16) * (0.8 + detalhe * 0.35 + n * 0.3);
	float faixa = (1.0 - smoothstep(0.055, 0.09, abs(p.y + 1.0))) * step(0.45, fract(p.x / 3.0));
	asfalto = mix(asfalto, vec3(0.52, 0.45, 0.29), faixa * smoothstep(0.3, 0.6, n) * 0.8);

	// Pátio de concreto do posto.
	vec2 patio_d = abs(p - vec2(-5.5, -6.5)) - vec2(5.0, 3.3);
	float patio = 1.0 - smoothstep(-0.1, 0.25, max(patio_d.x, patio_d.y) + (detalhe - 0.5) * 0.2);
	vec2 junta = abs(fract(p / 2.0) - 0.5);
	float linha = smoothstep(0.47, 0.5, max(junta.x, junta.y));
	vec3 concreto = vec3(0.36, 0.35, 0.29) * (0.8 + n * 0.35) - linha * 0.06;

	vec3 cor = mix(terra, concreto, patio);
	cor = mix(cor, asfalto, estrada);
	float racha = abs(ruido(p * 1.1 + 7.0) - 0.5);
	float fissura = (1.0 - smoothstep(0.008, 0.025, racha)) * smoothstep(0.35, 0.6, n);
	cor *= 1.0 - fissura * 0.7;
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(cinza), cor, 0.45) * 1.15;
	float poca = smoothstep(0.60, 0.66, fbm(p * 0.55 + 31.0));
	cor = mix(cor, cor * vec3(0.45, 0.55, 0.65), poca);

	ALBEDO = cor;
	ROUGHNESS = mix(0.95, 0.28, poca);
	SPECULAR = mix(0.2, 0.65, poca);
}
