// Partículas de desenho: 0 cruz de conserto, 1 brilho de quatro pontas, 2 losango, 3 brasa.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform int shape = 1;
varying flat float age;
void vertex() {
	age = INSTANCE_CUSTOM.y;
	float a = shape == 0 ? 0.0 : INSTANCE_CUSTOM.x, s = length(MODEL_MATRIX[0].xyz) * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
	vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(v, 0.0);
}
void fragment() {
	float k = float(shape);
	float v = texture(tex, (clamp(UV, 0.01, 0.99) + vec2(mod(k, 2.0), floor(k * 0.5))) * 0.5).r;
	ALBEDO = mix(COLOR.rgb * 1.2, vec3(1.5), smoothstep(0.7, 1.0, v) * 0.6);
	ALPHA = v * COLOR.a;
}
