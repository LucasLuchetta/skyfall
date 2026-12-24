// Acabamento dos navios: textura em três eixos, sujeira nas frestas (oclusão gravada nos vértices), metal polido nas saliências e contorno de luz do céu.
shader_type spatial;
render_mode cull_back;
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 dirt : source_color = vec4(0.1, 0.06, 0.05, 1.0);
uniform float metal = 0.0;
uniform float rough = 0.6;
uniform float wear = 0.5;        // quanto a sujeira e o polimento aparecem
uniform float glow = 0.0;        // brilho próprio (cor do time legível na sombra)
uniform float tex_k = 0.0;       // 0 só relevo, 1 cor da textura
uniform float scale = 0.4;
uniform float bump = 0.5;
uniform vec4 rim : source_color = vec4(0.75, 0.88, 1.0, 1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
instance uniform float dano = 0.0;      // 0 novo, 1 quase afundando: queimado, rombos e brasa
#ifdef CORTE
instance uniform vec2 corte = vec2(0.0);      // x do rasgo; lado que fica (+1 proa, -1 popa, 0 inteiro)
#endif
varying vec3 op;
varying vec3 on;
void vertex() {
	op = VERTEX; on = NORMAL;
	TANGENT = normalize(cross(NORMAL, abs(NORMAL.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	BINORMAL = cross(NORMAL, TANGENT);
}
float dado(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
#ifdef CORTE
	float farpa = 0.0;
	if (corte.y != 0.0) {      // cada tábua quebra num ponto diferente
		float tab = floor((abs(op.y) > 0.4 ? op.y : op.z + 9.0) / 0.24);
		float x = (op.x - corte.x - (dado(vec2(tab, 3.0)) - 0.5) * 1.5 - (texture(noise_tex, op.yz * 0.6).g - 0.5) * 0.7) * corte.y;
		if (x < 0.0) discard;
		farpa = smoothstep(0.55, 0.0, x);
	}
#endif
	vec3 w = pow(abs(normalize(on)), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 q = op * scale;
	vec3 t = texture(tex, q.zy).rgb * w.x + texture(tex, q.xz).rgb * w.y + texture(tex, q.xy).rgb * w.z;
	vec3 nm = texture(nor, q.zy).rgb * w.x + texture(nor, q.xz).rgb * w.y + texture(nor, q.xy).rgb * w.z;
	float n = texture(noise_tex, op.xy * 0.13 + op.z * 0.09).g;
	float ao = max(COLOR.r, max(COLOR.g, COLOR.b));
	float fresta = smoothstep(0.85, 0.35, ao + (n - 0.5) * 0.55) * wear;
	float polido = smoothstep(0.8, 1.0, ao + (n - 0.45) * 0.3) * wear;
	vec3 c = base.rgb * COLOR.rgb * mix(vec3(1.0), t * 1.9, tex_k);
	c = mix(c, dirt.rgb * (0.4 + 0.6 * ao), fresta * 0.75);
	c *= 1.0 + polido * 0.3;
	c *= mix(vec3(0.62, 0.62, 0.74), vec3(1.0), smoothstep(-3.0, 0.4, op.y));      // ventre na sombra: dá volume visto de cima
	float brasa = 0.0, queima = 0.0;
	if (dano > 0.01) {
		vec2 g = w.y > 0.5 ? op.xz : op.xy + vec2(0.0, step(0.0, op.z) * 17.0);
		float m = texture(noise_tex, g * 0.075 + 0.31).g, fino = texture(noise_tex, g * 0.42).g;
		queima = smoothstep(0.0, 0.22, m * 0.8 + fino * 0.2 - mix(0.8, 0.4, dano)) * 0.93;
		if (metal < 0.5) {      // rombos de bala: miolo preto, tábua clara na beira e brasa
			vec2 k = g / vec2(1.7, 1.35), id = floor(k), f = fract(k) - 0.5;
			float r = dado(id), abre = smoothstep(r, r + 0.12, dano * 1.08 - 0.12) * step(r, 0.62);
			vec2 q = (f - (vec2(dado(id + 3.1), dado(id + 7.7)) - 0.5) * 0.4) * vec2(1.7, 1.35);
			q.x += (dado(vec2(floor(g.y / 0.17), r)) - 0.5) * 0.3;      // beira segue as tábuas
			float d = length(q * vec2(0.8, 1.0)) + (fino - 0.5) * 0.22, raio = mix(0.24, 0.5, dado(id + 1.3)) * abre;
			float furo = smoothstep(raio, raio - 0.05, d) * step(0.01, abre), beira = smoothstep(raio + 0.07, raio, d) * (1.0 - furo) * step(0.01, abre);
			queima = max(queima, smoothstep(raio + 0.75, raio, d) * abre * 0.93);
			c = mix(c, c * 0.13 + vec3(0.012, 0.009, 0.01), queima);
			c = mix(c, vec3(0.2, 0.09, 0.04), beira * 0.7);
			c = mix(c, vec3(0.008, 0.005, 0.006), furo);
			brasa = beira * smoothstep(0.45, 0.8, dano) * smoothstep(0.42, 0.6, fino);
		} else {
			c = mix(c, c * 0.2, queima);
		}
		brasa += smoothstep(0.3, 0.8, queima) * smoothstep(0.7, 0.8, fino) * smoothstep(0.6, 0.95, dano) * 0.4;
	}
#ifdef CORTE
	if (!FRONT_FACING) { c = vec3(0.05, 0.028, 0.02); }
	c = mix(c, vec3(0.03, 0.018, 0.014), farpa * 0.8);
	brasa = max(brasa, farpa * smoothstep(0.4, 0.6, texture(noise_tex, op.xy * 0.7 + op.z * 0.4).g));
#endif
	ALBEDO = c;
	METALLIC = metal * (1.0 - fresta * 0.8) * (1.0 - queima);
	ROUGHNESS = clamp(rough + fresta * 0.35 - polido * 0.12 + (n - 0.5) * 0.2, 0.08, 1.0);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = bump;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.6 + 0.55, 0.0, 1.0);
	EMISSION = c * glow + rim.rgb * mix(vec3(1.0), base.rgb, 0.5) * f * up * ao * 0.4 * (1.0 - queima);
	EMISSION += vec3(1.7, 0.36, 0.05) * brasa * (0.75 + 0.35 * sin(TIME * 5.0 + op.x * 3.0 + op.y * 4.0));
}
