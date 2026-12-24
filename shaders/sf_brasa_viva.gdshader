// Por cima do dragão: veios de fogo correndo pelo corpo e a silhueta acesa.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float forca = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; VERTEX += NORMAL * 0.012; }
void fragment() {
	float n = texture(noise_tex, vec2(lp.x * 0.5 - TIME * 0.5, (lp.y + lp.z) * 0.6)).g;
	float m = texture(noise_tex, vec2(lp.x * 0.9 - TIME * 0.9, (lp.y - lp.z) * 0.8) + 0.4).g;
	float veio = smoothstep(0.1, 0.0, abs(n - m));
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = (vec3(1.0, 0.3, 0.03) * veio * 0.5 + vec3(0.9, 0.22, 0.02) * r * 0.4) * forca;
}
