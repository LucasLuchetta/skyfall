// Vela: infla com o vento e tremula. billow vem do navio (velocidade + corrente).
shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color = vec4(0.95, 0.9, 0.78, 1.0);
uniform vec4 emblem : source_color = vec4(0.08, 0.45, 0.5, 1.0);
uniform float emblem_on = 1.0;
uniform float billow = 0.6;
uniform float gain = 1.0;
uniform float flutter = 0.06;
uniform float phase = 0.0;
uniform int motif = 0;       // 0 estrela, 1 sol e ondas (junco), 2 caveira desbotada, 3 nervuras de asa
uniform vec2 rows = vec2(0.0, 1.0);   // pano desta vela e quantos panos formam a pintura
uniform float rag = 0.0;    // 0..1: pano podre, com rasgos e barra desfiada
uniform sampler2D arms : filter_linear_mipmap_anisotropic, repeat_disable;      // brasão: claro = pintura, meio-tom = ouro
uniform float arms_on = 0.0;
uniform float dyed = 0.0;    // 1: pano tingido na cor do time, brasão claro
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float queima = 0.0;  // 0..1: buracos de fogo com a beira em brasa
uniform float torn = 0.0;   // 0..1: velas danificadas ficam mais escuras e murchas

float star(vec2 p, float r, float rf) {
	// distância a uma estrela de 5 pontas (iq)
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void vertex() {
	float u = UV.x, v = UV.y;
	float belly = sin(u * PI) * sin((0.1 + 0.9 * v) * PI);
	float b = billow * (1.0 - 0.6 * torn);
	// ao longo da normal: serve para vela em qualquer plano
	VERTEX += NORMAL * (belly * b * gain + sin(TIME * 7.0 + phase + v * 7.0 + u * 2.0) * flutter * (0.3 + v));
	NORMAL = normalize(NORMAL + TANGENT * cos(u * PI) * b * gain * -0.6 + BINORMAL * cos(v * PI) * b * gain * 0.35);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, -1.0);
	float s = star(p * 1.0, 0.3, 0.45);
	float m = (1.0 - smoothstep(0.0, 0.01, s)) * emblem_on;
	vec3 c = mix(cloth.rgb, emblem.rgb, m);
	if (arms_on > 0.5) {
		float mancha = texture(noise_tex, UV * 1.3 + phase).g;
		vec3 pano = mix(cloth.rgb, emblem.rgb * 0.92, dyed), tinta = mix(emblem.rgb * 0.8, cloth.rgb, dyed);
		c = pano * mix(0.9, 1.06, mancha);
		vec2 q = UV2 / 0.9 * vec2(0.5, -0.5) + 0.5;
		if (emblem_on > 0.5 && all(greaterThan(q, vec2(0.0))) && all(lessThan(q, vec2(1.0)))) {
			float a = texture(arms, q).r, gasto = smoothstep(0.16, 0.34, texture(noise_tex, UV * 3.0).g);
			vec3 pinta = mix(vec3(0.95, 0.62, 0.18), tinta, smoothstep(0.72, 0.9, a));
			c = mix(c, pinta, smoothstep(0.25, 0.5, a) * mix(0.55, 1.0, gasto));
		}
		c = mix(c, vec3(0.95, 0.62, 0.18), smoothstep(0.022, 0.026, UV.y) * smoothstep(0.05, 0.046, UV.y));
	}
	if (motif == 1) {
		vec2 g = vec2(UV.x - 0.5, 0.56 - (rows.x + UV.y) / rows.y) * vec2(1.0, 1.9);
		float r = length(g), an = atan(g.y, g.x);
		float sun = smoothstep(0.012, 0.0, r - 0.17);
		float ray = smoothstep(0.02, 0.0, abs(r - 0.29) - 0.075 * smoothstep(-0.3, 0.7, cos(an * 12.0 + sin(r * 26.0) * 0.8)));
		float rim = smoothstep(0.012, 0.0, abs(r - 0.42) - 0.014);
		vec2 wv = vec2(UV.x * 6.0, ((rows.x + UV.y) / rows.y - 0.86) * 26.0);
		wv.x += floor(wv.y) * 0.5;
		float sc = length(vec2(fract(wv.x) - 0.5, fract(wv.y) - 1.0) * vec2(1.0, 0.8));
		float wave = (smoothstep(0.05, 0.0, abs(sc - 0.42) - 0.045) + smoothstep(0.05, 0.0, abs(sc - 0.2) - 0.035)) * step(0.0, wv.y);
		c = mix(c, vec3(0.42, 0.03, 0.02), max(sun, ray) * 0.9);
		c = mix(c, emblem.rgb * 0.85, clamp(rim + wave, 0.0, 1.0) * 0.85);
	} else if (motif == 2) {
		vec2 g = vec2(UV.x - 0.5, 0.52 - UV.y) * vec2(1.0, 1.1);
		float sk = min(length((g - vec2(0.0, 0.05)) * vec2(1.0, 1.1)) - 0.2, max(abs(g.x) - 0.105, abs(g.y + 0.16) - 0.09));
		vec2 e = vec2(abs(g.x) - 0.085, g.y - 0.03); e = vec2(e.x + e.y * 0.35, e.y - e.x * 0.3);
		float eye = length(e * vec2(1.0, 1.35)) - 0.058;
		float nose = max(abs(g.x) - 0.022 - (0.0 - g.y - 0.07) * 0.3, abs(g.y + 0.075) - 0.03);
		float teeth = max(abs(fract(g.x * 19.0) - 0.5) - 0.12, abs(g.y + 0.2) - 0.06);
		float ink = smoothstep(0.008, 0.0, sk) * smoothstep(0.0, 0.008, eye) * smoothstep(0.0, 0.008, nose) * smoothstep(0.0, 0.05, teeth);
		c = mix(c * vec3(0.8, 0.86, 0.9), vec3(0.8, 0.86, 0.78), ink * 0.75);
	} else if (motif == 3) {
		float rib = abs(fract((UV.x + 0.18 * sin(UV.y * 3.0)) * 6.0) - 0.5);
		float cells = abs(fract(UV.y * 5.0 + 0.35 * sin(UV.x * 19.0)) - 0.5);
		c = mix(c, vec3(0.52, 0.78, 1.0), smoothstep(0.15, 0.95, UV.x) * 0.55);
		c = mix(c, vec3(0.98, 0.99, 1.0), smoothstep(0.06, 0.02, min(rib, cells * 0.8)) * 0.8);
		c = mix(c, emblem.rgb, smoothstep(0.80, 0.98, UV.x + 0.03 * sin(UV.y * 30.0)) * 0.75);
	}
	// faixa do time na barra, bainha mais escura e costuras verticais
	c = mix(c, mix(emblem.rgb, cloth.rgb, dyed), smoothstep(0.845, 0.855, UV.y) * (1.0 - smoothstep(0.945, 0.955, UV.y)));
	c = mix(c, vec3(0.95, 0.62, 0.18), arms_on * smoothstep(0.822, 0.828, UV.y) * smoothstep(0.846, 0.84, UV.y));
	float hem = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	c *= mix(0.72, 1.0, smoothstep(0.012, 0.03, hem));
	c *= 0.88 + 0.12 * smoothstep(0.0, 0.05, abs(fract(UV.x * 5.0) - 0.5));
	c *= mix(vec3(0.86, 0.82, 0.84), vec3(1.0), smoothstep(0.0, 0.35, UV.y));
	c *= mix(1.0, 0.6, torn);
	if (rag > 0.0) {
		vec2 q = UV * vec2(7.0, 5.0) + phase * 3.7;
		float n = 0.5 + 0.28 * sin(q.x * 1.7 + 2.0 * sin(q.y * 1.3)) + 0.22 * sin(q.y * 2.3 + q.x * 0.9 + 1.7 * sin(q.x * 2.1));
		float fray = UV.y + 0.16 * abs(fract(UV.x * 6.0 + phase) - 0.5) + 0.1 * sin(UV.x * 23.0 + phase);
		if (n < rag * 0.24 || fray > 1.06 - rag * 0.12) discard;
		c *= mix(0.45, 1.0, smoothstep(0.0, 0.12, min(n - rag * 0.24, 1.06 - rag * 0.12 - fray)));
	}
	if (queima > 0.0) {
		float n = texture(noise_tex, UV * vec2(0.42, 0.36) + phase * 0.37).g * 0.75 + texture(noise_tex, UV * 1.9 + phase).g * 0.25;
		n = n - UV.y * 0.12 + 0.06 - mix(0.2, 0.86, queima);
		if (n < 0.0) discard;
		c *= mix(0.06, 1.0, smoothstep(0.02, 0.13, n));
		EMISSION = vec3(2.2, 0.55, 0.08) * smoothstep(0.035, 0.0, n) * (0.8 + 0.4 * sin(TIME * 8.0 + UV.x * 20.0));
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}

// Pano: a luz atravessa um pouco. Assim a sombra de uma vela na outra sai suave e o sol de frente não estoura no branco.
void light() {
	float frente = dot(NORMAL, LIGHT);
	float cai = max(frente, 0.0) * 0.62 + max(-frente, 0.0) * 0.3 + 0.12;
	float sombra = mix(0.5, 1.0, smoothstep(0.0, 1.0, ATTENUATION));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * cai * (LIGHT_IS_DIRECTIONAL ? sombra : ATTENUATION);
}
