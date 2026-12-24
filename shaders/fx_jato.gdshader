// Quadro preso a um eixo (Y local) e girado para a câmera. kind: 0 língua de fogo do canhão, 1 rastro da bala, 2 risco de vento, 3 coluna de luz.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, ax = MODEL_MATRIX[1].xyz;
	vec3 sd = normalize(cross(ax, CAMERA_POSITION_WORLD - o) + vec3(0.0001));
	VERTEX = o + ax * (1.0 - UV.y) + sd * (UV.x - 0.5) * length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0), u = 1.0 - UV.y, v = 0.0;
	if (kind == 0) {
		v = texture(tex, cell(clamp(UV, 0.004, 0.996), seed)).r;
		v = clamp(v * 1.15 - prog * 1.1 * (0.35 + u), 0.0, 1.0);
	} else if (kind == 1) {
		float n = texture(noise_tex, vec2(UV.x * 0.35 + seed, u * 0.7 - TIME * 3.5)).g;
		float w = mix(0.85, 0.05, pow(u, 0.7)) * smoothstep(0.0, 0.05, u + 0.02);
		v = smoothstep(w, w * 0.15, x + (n - 0.5) * 0.6 * u) * pow(1.0 - u, 1.25) * (0.75 + n * 0.5);
	} else if (kind == 2) {
		float n = texture(noise_tex, vec2(UV.x * 0.2 + seed, u * 0.5 - TIME * 1.5)).g;
		v = smoothstep(1.0, 0.0, x) * smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.5, u) * (0.4 + n * 0.7) * sin(clamp(prog, 0.0, 1.0) * 3.1416);
	} else {
		float n = texture(noise_tex, vec2(UV.x * 0.8 + seed, u * 0.35 - TIME * 0.9)).g;
		v = smoothstep(1.0, 0.1, x) * pow(1.0 - u, 1.3) * (0.35 + n * 0.8) * (1.0 - prog) * smoothstep(0.0, 0.15, prog + 0.05) * smoothstep(0.0, 0.3, u);
		v *= 0.8;
	}
	ALBEDO = hot(tint.rgb, v);
	ALPHA = (kind == 3 ? v * 0.8 : smoothstep(0.0, 0.4, v)) * tint.a;
}
