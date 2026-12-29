shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform bool rosto = false;
uniform bool texturizado = false;
uniform sampler2D textura : source_color, filter_linear_mipmap, hint_default_white;
uniform float preenchimento = 0.06;
uniform float ferido = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 c = (rosto || texturizado) ? texture(textura, UV).rgb : COLOR.rgb;
	float cinza = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(cinza), c, 0.8);
	float sujeira = sin(local.x * 31.0 + sin(local.y * 17.0)) * sin(local.y * 23.0 + local.z * 29.0);
	c *= 0.92 + 0.08 * sujeira;
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * preenchimento + vec3(0.05, 0.065, 0.09) * borda * 0.6 + vec3(0.5, 0.05, 0.02) * ferido;
}
