shader_type canvas_item;

uniform vec2 centro = vec2(0.5, 0.5);
uniform float aspecto = 0.5625;
uniform float perigo = 0.0;
uniform float dano = 0.0;
uniform float visao = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 d = (UV - centro) * vec2(aspecto, 1.0);
	float dist = length(d * vec2(0.72, 0.85));
	float escuro = smoothstep(0.22 * visao, 0.78 * visao, dist);
	float nevoa = ruido(UV * vec2(3.0, 5.0) + vec2(TIME * 0.025, TIME * 0.012));
	nevoa *= ruido(UV * vec2(6.0, 9.0) - vec2(TIME * 0.018, 0.0));
	vec2 borda = (UV - 0.5) * vec2(1.25, 1.0);
	float vinheta = smoothstep(0.35, 0.85, length(borda));
	float alfa = clamp(0.08 + escuro * 0.66 + vinheta * 0.22 + nevoa * 0.12, 0.0, 0.88);
	vec3 cor = mix(vec3(0.018, 0.027, 0.045), vec3(0.10, 0.13, 0.17), nevoa);
	cor = mix(cor, vec3(0.38, 0.07, 0.03), clamp(perigo * vinheta + dano, 0.0, 0.8));
	alfa = clamp(alfa + dano * 0.25, 0.0, 0.92);
	float grao = hash(UV * 900.0 + fract(TIME) * 17.0) - 0.5;
	COLOR = vec4(cor + grao * 0.025, alfa);
}
