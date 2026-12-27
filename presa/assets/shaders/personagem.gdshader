shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform bool rosto = false;
uniform sampler2D textura : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 cor_casaco : source_color = vec4(1.0);
uniform float trocar_casaco = 0.0;
uniform vec4 cor_cabelo : source_color = vec4(1.0);
uniform float trocar_cabelo = 0.0;
uniform float infectado = 0.0;
uniform float jaleco = 0.0;

varying vec3 local;
varying float categoria;

void vertex() {
	local = VERTEX;
	categoria = floor(UV.x * 16.0 + 0.5);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (rosto) {
		c = texture(textura, UV).rgb;
	} else {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		if (categoria == 4.0 || (jaleco > 0.5 && categoria == 3.0)) {
			c = mix(c, cor_casaco.rgb * clamp(0.55 + l * 1.15, 0.65, 1.15), max(trocar_casaco, jaleco));
		}
		if (categoria == 2.0) {
			c = mix(c, cor_cabelo.rgb, trocar_cabelo);
		}
		if (categoria == 12.0) {
			c = mix(c, vec3(l), 0.25) * 0.85;
		}
	}
	float cinza = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(cinza), c, 0.78);
	// Pequenas manchas de sujeira e desgaste, presas ao corpo.
	float sujeira = sin(local.x * 31.0 + sin(local.y * 17.0)) * sin(local.y * 23.0 + local.z * 29.0);
	c *= 0.91 + 0.09 * sujeira;
	if (infectado > 0.5) {
		if (rosto || categoria == 1.0) {
			c = mix(vec3(cinza), vec3(0.30, 0.36, 0.25), 0.55) * 0.85;
		} else {
			c = mix(vec3(cinza), c, 0.35) * vec3(0.66, 0.64, 0.55);
		}
		float sangue = smoothstep(0.55, 0.9, sin(local.x * 19.0 + 1.3) * sin(local.y * 13.0 + local.z * 8.0));
		c = mix(c, vec3(0.20, 0.055, 0.04), sangue * 0.65);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * 0.20;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float faixa = 0.38 + 0.34 * smoothstep(-0.05, 0.12, ndl) + 0.28 * smoothstep(0.45, 0.62, ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * faixa * 0.85;
}
