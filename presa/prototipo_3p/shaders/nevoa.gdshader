shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 cor : source_color = vec3(0.3, 0.35, 0.4);
uniform float opacidade = 0.25;
uniform float perto_min = 3.0;
uniform float perto_max = 12.0;
varying float semente;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	semente = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 437.58);
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 dir = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 p = o + dir * (VERTEX.x * sx + sin(TIME * 0.08 + semente * 6.28) * 1.5) + vec3(0.0, VERTEX.y * sy, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 uv = UV;
	if (semente > 0.5) { uv.x = 1.0 - uv.x; }
	float a = texture(tex, uv).a;
	float d = -VERTEX.z;
	ALBEDO = cor;
	ALPHA = a * opacidade * smoothstep(perto_min, perto_max, d);
}
