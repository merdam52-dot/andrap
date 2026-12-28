shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec4 cor : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform int tipo = 0;

varying vec3 mundo;
varying vec3 normal_mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.13 + 3.7) * 0.28 + ruido(p * 4.31 + 8.1) * 0.17;
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(normal_mundo);
	vec2 p = mundo.xz;
	if (n.y < 0.6) {
		p = n.x > n.z ? vec2(mundo.z, mundo.y) : vec2(mundo.x, mundo.y);
	}
	float mancha = fbm(p * 0.65);
	float grao = ruido(p * 12.0);
	vec3 c = cor.rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 0.48);

	if (tipo == 1) {
		// Piso interno quebrado e encardido.
		vec2 q = p / vec2(1.0, 1.0);
		vec2 f = fract(q);
		float junta = 1.0 - smoothstep(0.015, 0.045, min(min(f.x, 1.0-f.x), min(f.y, 1.0-f.y)));
		float variacao = hash(floor(q));
		c *= 0.78 + variacao * 0.25;
		c *= 1.0 - junta * 0.48;
		if (variacao > 0.88) {
			c *= 0.55;
		}
	} else if (tipo == 2) {
		// Paredes com reboco descascado.
		vec2 q = vec2(p.x / 0.65, p.y / 0.30);
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 f = fract(q);
		float junta = 1.0 - smoothstep(0.02, 0.08, min(min(f.x, 1.0-f.x), min(f.y, 1.0-f.y)));
		float descascado = smoothstep(0.52, 0.62, fbm(p * 1.1 + 4.0));
		c = mix(c, c * vec3(0.72, 0.57, 0.48) * (1.0 - junta * 0.55), descascado);
		float escorrido = ruido(vec2(p.x * 3.5, p.y * 0.25));
		c *= 0.72 + 0.28 * escorrido;
		if (mundo.y < 0.45) {
			c *= 0.62;
		}
	} else if (tipo == 3) {
		float veio = sin(p.x * 8.0 + fbm(p * 2.0) * 5.0 + p.y * 19.0);
		c *= 0.86 + 0.10 * veio;
	} else if (tipo == 4) {
		// Água escura.
		float onda = sin(mundo.x * 2.2 + TIME * 0.8 + sin(mundo.z * 3.1)) * sin(mundo.z * 4.0 - TIME * 0.6);
		c *= 0.8 + 0.18 * onda;
	}

	c *= 0.72 + mancha * 0.55;
	c *= 0.91 + grao * 0.16;
	float rachadura = abs(ruido(p * 1.35 + 17.0) - 0.5);
	if (tipo != 4) {
		float linha = (1.0 - smoothstep(0.008, 0.022, rachadura)) * smoothstep(0.48, 0.65, ruido(p * 0.4 + 2.0));
		c *= 1.0 - linha * 0.65;
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
