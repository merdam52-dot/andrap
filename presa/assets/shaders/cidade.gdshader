shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear, hint_default_white;
uniform vec3 jogador = vec3(0.0);
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 0.42);
	// Projeta o fundo na direção da câmera para iluminar o chão perto do jogador.
	vec3 dir = normalize(vec3(0.4823, 0.7314, 0.4823));
	vec3 chao = mundo + dir * (-mundo.y / dir.y);
	float perto = 1.0 - smoothstep(0.8, 4.8, distance(chao.xz, jogador.xz));
	vec3 noite = c * vec3(0.30, 0.37, 0.46);
	noite += c * vec3(0.30, 0.24, 0.15) * perto;
	ALBEDO = noite;
}
