// Fumaça e fogo em bolas volumosas que se corroem. mode: 0 fumaça (cor da partícula), 1 fogo que vira fumaça, 2 magia na cor da partícula.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform int mode = 0;
varying flat float age;
varying flat float frame;
vec2 cell(vec2 uv, float s) { float k = floor(fract(s) * 4.0); return (uv + vec2(mod(k, 2.0), floor(k * 0.5))) * 0.5; }
void vertex() {
	age = INSTANCE_CUSTOM.y;
	frame = INSTANCE_CUSTOM.z;
	float a = INSTANCE_CUSTOM.x, s = length(MODEL_MATRIX[0].xyz);
	vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(v, 0.0);
}
void fragment() {
	vec4 p = texture(tex, cell(clamp(UV, 0.004, 0.996), frame));
	float th = smoothstep(0.25, 1.0, age) * 0.95;            // corrói de fora para dentro
	float a = p.a * smoothstep(th - 0.02, th + (mode == 0 ? 0.42 * smoothstep(0.0, 0.4, age) + 0.12 : 0.12), p.g + 0.06);
	if (a < 0.01) discard;
	vec3 base = mode == 1 ? vec3(0.3, 0.26, 0.29) : COLOR.rgb;
	vec3 smoke = base * mix(vec3(0.58, 0.57, 0.68), vec3(1.14, 1.1, 1.05), mix(0.55, p.r, 0.7));
	vec3 c = smoke;
	if (mode == 1) {
		float h = 1.12 - age * 2.1 + (p.b - 0.5) * 0.95 - (1.0 - p.g) * 0.22;
		c = mix(c, vec3(0.5, 0.05, 0.03), smoothstep(0.0, 0.16, h));
		c = mix(c, vec3(1.15, 0.3, 0.04), smoothstep(0.14, 0.42, h));
		c = mix(c, vec3(1.45, 0.8, 0.16), smoothstep(0.42, 0.76, h));
		c = mix(c, vec3(1.8, 1.55, 0.95), smoothstep(0.8, 1.1, h));
	} else if (mode == 2) {
		float h = 1.0 - age * 1.1 + (p.b - 0.5) * 0.9;
		c = mix(COLOR.rgb * COLOR.rgb * 0.45, COLOR.rgb * 1.35, smoothstep(0.05, 0.6, h));
		c = mix(c, vec3(1.7), smoothstep(0.75, 1.15, h) * 0.75);
	}
	ALBEDO = c;
	ALPHA = a * COLOR.a;
}
