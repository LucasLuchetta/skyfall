// Onda de choque: frente fina e viva, cauda rasgada por ruído que some.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), k = 1.0 - pow(1.0 - prog, 3.0), front = mix(0.12, 0.97, k);
	float n = texture(noise_tex, vec2(atan(p.y, p.x) * 0.4775, r * 0.25 - prog * 0.3) + seed).g;
	float d = front - r;
	float w = mix(0.16, 0.11, k);
	float v = smoothstep(0.0, 0.014, d) * smoothstep(w * (0.35 + n), 0.0, d);
	v *= 1.0 - smoothstep(0.45, 1.0, prog + (n - 0.5) * 0.35);
	ALBEDO = mix(tint.rgb * tint.rgb * 0.75, tint.rgb * 1.12 + 0.03, smoothstep(0.2, 0.9, v));
	ALPHA = v * tint.a * mix(0.25, 0.85, k);
}
