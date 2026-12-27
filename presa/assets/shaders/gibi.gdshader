shader_type canvas_item;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = SCREEN_UV;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 cor = mix(vec3(l), c.rgb, 1.18);
	cor = floor(cor * 9.0 + 0.5) / 9.0 * 0.35 + cor * 0.65;
	vec2 p = FRAGCOORD.xy;
	float ponto = sin(p.x * 0.9) * sin(p.y * 0.9);
	cor *= 1.0 - 0.07 * step(0.55, ponto) * (1.0 - l);
	COLOR = vec4(cor * vec3(1.04, 1.0, 0.92), c.a);
}
