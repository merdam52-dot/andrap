shader_type spatial;
render_mode unshaded;

uniform float manha = 0.0;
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
	vec3 terra = mix(vec3(0.13, 0.15, 0.15), vec3(0.25, 0.25, 0.22), n);
	float neve = smoothstep(0.57, 0.72, fbm(p * 0.28 + 13.0));
	terra = mix(terra, vec3(0.38, 0.42, 0.44), neve * 0.65);

	float estrada = 1.0 - smoothstep(2.2, 2.5, abs(p.y - 0.0) + (n - 0.5) * 0.35);
	float transversal = 1.0 - smoothstep(1.6, 1.9, abs(p.x + 21.0) + (n - 0.5) * 0.3);
	estrada = max(estrada, transversal * step(p.x, -13.0));
	vec3 asfalto = vec3(0.17, 0.19, 0.21) * (0.8 + detalhe * 0.3 + n * 0.35);
	float faixa = (1.0 - smoothstep(0.05, 0.08, abs(p.y))) * step(0.5, fract(p.x / 3.0));
	asfalto = mix(asfalto, vec3(0.43, 0.39, 0.29), faixa * 0.65);

	float calcada = (1.0 - smoothstep(3.5, 3.8, abs(p.y))) * step(p.x, -13.0) * (1.0 - estrada);
	vec2 bloco = abs(fract(p / vec2(1.2, 0.8)) - 0.5);
	vec3 pedra = vec3(0.29, 0.29, 0.28) * (0.85 + n * 0.25);
	pedra *= 1.0 - 0.25 * step(0.46, max(bloco.x, bloco.y));

	float patio = step(5.0, p.x) * step(p.x, 20.5) * step(-10.5, p.y) * step(p.y, 9.5);
	float clinica = step(34.0, p.x) * step(p.x, 43.5) * step(-10.5, p.y) * step(p.y, 1.0);
	vec3 concreto = vec3(0.29, 0.29, 0.26) * (0.8 + n * 0.3 + detalhe * 0.08);

	vec3 cor = mix(terra, pedra, calcada);
	cor = mix(cor, concreto, max(patio, clinica) * 0.85);
	cor = mix(cor, asfalto, estrada);
	float racha = abs(ruido(p * 1.1 + 7.0) - 0.5);
	cor *= 1.0 - (1.0 - smoothstep(0.004, 0.012, racha)) * smoothstep(0.45, 0.65, n) * 0.22;

	float canal = step(-2.5, p.x) * step(p.x, 0.5);
	float rio = step(29.5, p.x) * step(p.x, 33.5);
	float agua = max(canal, rio);
	float onda = sin(p.y * 2.2 + TIME * 0.8 + sin(p.x * 1.7)) * 0.5 + 0.5;
	vec3 cor_agua = mix(vec3(0.035, 0.075, 0.10), vec3(0.08, 0.15, 0.18), onda * 0.45 + n * 0.4);
	cor = mix(cor, cor_agua, agua);

	float fora = max(step(11.3, abs(p.y)), max(step(p.x, -34.3), step(44.3, p.x)));
	cor *= 1.0 - fora * 0.45;
	cor = mix(cor * vec3(0.72, 0.82, 1.0), cor * vec3(1.15, 1.08, 0.98), manha);
	ALBEDO = cor;
}
