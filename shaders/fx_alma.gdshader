// Alma penada: casca verde translúcida que brilha na borda e se desfaz em fumaça de baixo para cima.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int part = 0;      // 0 osso, 1 buraco dos olhos, 2 brilho dos olhos
instance uniform float prog = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float n = texture(noise_tex, vec2(lp.x * 0.35 + lp.y * 0.2, lp.z * 0.35 - TIME * 0.5)).g;
	float lit = clamp(dot(NORMAL, normalize(vec3(-0.4, 0.8, 0.5))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 c = mix(vec3(0.0, 0.13, 0.1), vec3(0.1, 0.72, 0.36), clamp(lit * lit * 1.1 + (n - 0.5) * 0.7, 0.0, 1.0));
	c = mix(c, vec3(0.45, 1.35, 0.7), rim * 0.85);
	float a = mix(0.8, 0.95, rim) + (n - 0.5) * 0.3;
	c *= mix(0.06, 1.0, COLOR.r);      // órbitas escuras vêm da cor do modelo
	a = mix(0.9, a, COLOR.r);
	if (part == 1) { c = vec3(0.0, 0.06, 0.05); a = 0.92; }
	if (part == 2) { c = mix(vec3(0.25, 1.5, 0.5), vec3(0.9, 1.7, 0.9), 1.0 - rim); a = 1.0; }
	float gone = n * 0.75 + clamp(0.5 - lp.z * 0.3, 0.0, 1.0) * 0.45;      // topo em -Z some por último
	float cut = prog * 1.45 - 0.1;
	if (gone < cut) discard;
	c = mix(vec3(0.8, 1.7, 1.0), c, smoothstep(0.0, 0.07, gone - cut));
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - prog * 0.4);
}
