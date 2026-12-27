shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec4 cor_casaco : source_color = vec4(1.0);
uniform float variar_casaco = 0.0;
varying float categoria;

void vertex() {
	categoria = floor(UV.x * 16.0 + 0.5);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (categoria == 4.0) {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, cor_casaco.rgb * clamp(0.55 + l * 1.8, 0.55, 1.15), variar_casaco);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.30;
}
