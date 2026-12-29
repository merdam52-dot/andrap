shader_type sky;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 topo : source_color = vec3(0.04, 0.06, 0.10);
uniform vec3 horizonte : source_color = vec3(0.16, 0.19, 0.23);
uniform vec3 brasa : source_color = vec3(0.45, 0.24, 0.14);
uniform vec3 dir_brasa = vec3(-0.5, 0.0, -0.85);

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 c = mix(horizonte, topo, pow(clamp(h * 1.6, 0.0, 1.0), 0.6));
	vec2 hz = normalize(d.xz + vec2(0.0001));
	float b = pow(max(dot(hz, normalize(dir_brasa.xz)), 0.0), 3.0) * exp(-h * 7.0);
	c += brasa * b * 0.55;
	vec2 uv = d.xz / (h + 0.12);
	float nuvem = texture(ruido, uv * 0.08).r * 0.65 + texture(ruido, uv * 0.3).g * 0.35;
	nuvem = smoothstep(0.42, 0.68, nuvem) * smoothstep(0.0, 0.2, h);
	c = mix(c, c * 0.6 + brasa * b * 0.3, nuvem * 0.7);
	vec3 lua = normalize(vec3(0.45, 0.42, -0.78));
	float l = max(dot(d, lua), 0.0);
	c += vec3(0.5, 0.6, 0.75) * (smoothstep(0.99975, 0.99985, l) * 0.6 + pow(l, 60.0) * 0.12 + pow(l, 8.0) * 0.04) * (1.0 - nuvem * 0.6);
	COLOR = c;
}
