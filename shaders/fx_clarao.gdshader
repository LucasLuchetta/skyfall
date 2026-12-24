// Clarão em estrela, sempre de frente para a câmera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz) * mix(0.55, 1.0, 1.0 - pow(1.0 - prog, 3.0)), a = seed * 6.28;
	vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(v, 0.0);
}
void fragment() {
	float v = texture(tex, cell(clamp(UV, 0.004, 0.996), seed)).r;
	v = clamp(v - prog * prog * 0.9, 0.0, 1.0);
	ALBEDO = hot(tint.rgb, v);
	ALPHA = smoothstep(0.0, 0.25, v) * tint.a;
}
