shader_type spatial;
// Pele do dragão. O relevo é preso à pose de repouso (CUSTOM0 = posição, CUSTOM1 = normal), por isso não escorrega na animação.
render_mode cull_disabled, diffuse_burley;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float repeat = 1.7;
uniform float bump = 1.0;
uniform float rough = 0.56;
uniform float leather = 0.0;      // 1 = membrana da asa
uniform float heat = 0.0;         // quanto esta peça acende quando ele puxa o ar
uniform float inner = 0.0;        // 1 = dentro da boca
instance uniform float charge = 0.0;
varying vec3 rp;
varying vec3 rn;
varying vec3 rt;
void vertex() {
	rp = CUSTOM0.xyz;
	rn = CUSTOM1.xyz;
	rt = normalize(cross(rn, vec3(0.31, 0.17, 0.93)));
}
void fragment() {
	vec3 n = normalize(rn);
	vec3 t = normalize(rt - n * dot(n, rt));
	vec3 b = cross(n, t);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec4 sx = texture(tex, rp.yz * repeat);
	vec4 sy = texture(tex, rp.xz * repeat);
	vec4 sz = texture(tex, rp.xy * repeat);
	vec3 d = vec3(0.0, sx.x - 0.5, sx.y - 0.5) * w.x + vec3(sy.x - 0.5, 0.0, sy.y - 0.5) * w.y + vec3(sz.x - 0.5, sz.y - 0.5, 0.0) * w.z;
	d *= 2.0 * bump;
	vec4 s = sx * w.x + sy * w.y + sz * w.z;
	vec3 nn = normalize(TANGENT * dot(d, t) + BINORMAL * dot(d, b) + NORMAL * (1.0 + dot(d, n)));
	NORMAL = nn;
	float gap = 1.0 - smoothstep(0.30, 0.52, s.b);
	vec3 col = COLOR.rgb;
	if (leather > 0.5) {
		col *= 0.75 + 0.5 * s.b;
		col = mix(col, col * vec3(0.45, 0.35, 0.4), s.a * 0.8);
		BACKLIGHT = vec3(0.55, 0.13, 0.10) * (1.0 - 0.75 * s.a) * (0.5 + COLOR.r * 6.0);
	} else {
		col *= mix(0.45, 1.05, s.a) * mix(1.0, 0.22, gap);
	}
	ALBEDO = col;
	ROUGHNESS = clamp(rough + 0.35 * gap - 0.08 * s.a, 0.1, 1.0);
	SPECULAR = 0.42;
	float edge = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	vec3 glow = vec3(0.16, 0.10, 0.30) * edge * (1.0 - inner) * (1.0 - 0.6 * leather) * 0.5;
	// brasa subindo do peito à garganta, visível nas frestas das escamas
	float up = smoothstep(-0.1, 0.5, rp.x) * smoothstep(mix(0.2, 2.9, charge) + 0.5, mix(0.2, 2.9, charge) - 0.3, rp.x);
	float under = mix(smoothstep(0.55, -0.35, n.y - n.x * 0.6), 1.0, inner);
	float leg = smoothstep(0.32, 0.55, abs(rp.z)) * smoothstep(0.45, 0.1, rp.y);
	up *= (1.0 - leg) * smoothstep(2.35, 1.9, rp.x);
	float pulse = 0.85 + 0.15 * sin(TIME * 23.0 + rp.x * 5.0);
	glow += vec3(1.0, 0.24, 0.03) * heat * charge * pulse * mix(up * under * (gap * 7.0 + 0.05), 2.6, inner);
	EMISSION = glow;
}
