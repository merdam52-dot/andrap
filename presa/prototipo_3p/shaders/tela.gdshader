shader_type canvas_item;

uniform float dano = 0.0;
uniform float sangue = 0.0;
uniform float mira = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	p.x *= 1.25;
	float r = length(p);
	float v = smoothstep(0.32, 0.85, r) * (0.62 + mira * 0.15);
	float grao = fract(sin(dot(floor(FRAGCOORD.xy * 0.5) + fract(TIME) * 91.0, vec2(12.9898, 78.233))) * 43758.5453);
	float pulso = 0.75 + 0.25 * sin(TIME * 5.0);
	float vermelho = smoothstep(0.25, 0.75, r) * clamp(dano * 0.55 + sangue * 0.35 * pulso, 0.0, 0.65);
	vec3 c = mix(vec3(0.0), vec3(0.45, 0.02, 0.01), clamp(vermelho * 2.0, 0.0, 1.0));
	COLOR = vec4(c + grao * 0.02, clamp(max(v, vermelho) + grao * 0.035, 0.0, 1.0));
}
