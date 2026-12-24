// Bala de ferro fundido: superfície marcada, emenda do molde, brilho de metal e borda em brasa.
shader_type spatial;
render_mode unshaded;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float melt = 0.0;      // 1: metal derretido com crosta escura
varying vec3 lp;
void vertex() { lp = VERTEX * 2.0; }
float bump(vec3 p) {      // ruído projetado pelos três eixos, sem costura
	vec3 w = pow(abs(p), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(noise_tex, p.yz * 0.42).g * w.x + texture(noise_tex, p.zx * 0.42 + 0.3).g * w.y + texture(noise_tex, p.xy * 0.42 + 0.7).g * w.z;
}
void fragment() {
	vec3 p = normalize(lp);
	float h = bump(p), e = 0.05;
	vec3 g = vec3(bump(p + vec3(e, 0, 0)), bump(p + vec3(0, e, 0)), bump(p + vec3(0, 0, e))) - h;
	float seam = smoothstep(0.075, 0.03, abs(p.y));
	vec3 nv = normalize(NORMAL - (VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz * 0.22);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 L = normalize(vec3(-0.45, 0.8, 0.35));
	float l = clamp(dot(n, L), 0.0, 1.0);
	float sp = clamp(dot(n, normalize(L + v)), 0.0, 1.0);
	vec3 c = mix(vec3(0.010, 0.010, 0.016), vec3(0.060, 0.063, 0.080), smoothstep(0.05, 0.9, l));
	c *= mix(0.6, 1.15, smoothstep(0.3, 0.6, h));                 // cavidades do fundido
	c = mix(c, c * 0.35, seam);
	c += vec3(0.13, 0.14, 0.18) * pow(sp, 10.0) + vec3(0.9, 0.9, 0.95) * smoothstep(0.35, 0.75, pow(sp, 60.0));
	c += vec3(0.10, 0.14, 0.24) * smoothstep(0.35, 1.0, n.y) * 0.18;                // reflexo do céu
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	c += vec3(1.5, 0.36, 0.05) * rim * (0.55 + 0.9 * h);                            // calor da chama na borda
	c += vec3(1.3, 0.28, 0.03) * smoothstep(0.34, 0.24, h) * (0.35 + 0.65 * rim);   // brasa nas cavidades
	float crust = smoothstep(0.40, 0.52, h);
	vec3 lava = mix(mix(vec3(1.25, 0.20, 0.01), vec3(1.6, 0.95, 0.22), smoothstep(0.42, 0.28, h)), vec3(0.10, 0.03, 0.03) + vec3(0.12) * l, crust);
	c = mix(c, lava + vec3(1.2, 0.3, 0.03) * rim, melt);
	ALPHA = 1.0;      // vai para a fila transparente, por cima da linha de mira
	ALBEDO = c;
}
