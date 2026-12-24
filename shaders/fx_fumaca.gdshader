// Fumaça e névoa contínuas (dano e naufrágio): cada partícula é um tufo macio que incha e se desfaz, e os vizinhos
// se fundem numa coluna só. nevoa 0: fumaça de incêndio, com brilho do fogo embaixo; 1: nuvem branca engolindo o casco.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float nevoa = 0.0;
varying float age;
varying float seed;
varying float fundo;
void vertex() {
	age = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
	float a = INSTANCE_CUSTOM.x, s = length(MODEL_MATRIX[0].xyz);
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xy += mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	POSITION = PROJECTION_MATRIX * c;
	fundo = c.z;
}
float gomos(vec2 p) { return texture(noise_tex, p).r * 0.65 + texture(noise_tex, p * 2.3 + 0.37).r * 0.35; }
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	vec2 p = UV * 0.42 + vec2(seed * 7.13, seed * 3.71) + vec2(0.0, age * 0.07);
	float n = gomos(p), r = length(uv);
	float corpo = 1.0 - r + (n - 0.5) * 1.7;                    // contorno rasgado pelo ruído, nunca redondo
	float a = smoothstep(0.12 + age * 0.25, 0.62 + age * 0.3, corpo) * smoothstep(1.0, 0.72, r);
	a *= smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.45, 1.0, age));
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= smoothstep(0.0, mix(0.8, 2.2, nevoa), fundo - w.z / w.w);
	if (a < 0.004) discard;
	float luz = clamp(0.5 + (n - gomos(p + vec2(-0.025, -0.035))) * 4.0 + (n - 0.5) * 0.9, 0.0, 1.0);
	vec3 c = COLOR.rgb * mix(mix(vec3(0.55, 0.53, 0.62), vec3(0.84, 0.87, 0.98), nevoa), mix(vec3(1.5, 1.42, 1.36), vec3(1.06), nevoa), luz);
	c = mix(c, c * 1.5 + 0.05, age * (1.0 - nevoa));              // clareia ao se espalhar
	c += vec3(0.75, 0.2, 0.03) * (1.0 - smoothstep(0.0, 0.3, age)) * n * (1.0 - nevoa);
	ALBEDO = c;
	ALPHA = a * COLOR.a;
}
