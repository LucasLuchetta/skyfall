// Muralha da tempestade: um tubo só, opaco, que gira sem parar. O relevo vem da mesma textura das nuvens, em duas
// oitavas que se trocam conforme o círculo encolhe: nada pula nem estica. O topo é varrido pelo vento e pega o sol.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D cloud : filter_linear_mipmap_anisotropic, repeat_enable;      // R luz, G fendas, B altura
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float raio = 1000.0;
uniform float forca = 1.0;        // 0 a 1: o quanto a muralha já se ergueu
uniform float alto = 640.0;
uniform float giro = 0.0;         // voltas acumuladas, em radianos
uniform float fechando = 0.0;
uniform float dentro = 0.0;       // a câmera está na tempestade
uniform vec3 sol = vec3(1.0, 0.3, 0.0);      // para onde fica o sol
uniform vec4 raio_em = vec4(0.0, -999.0, 0.0, 0.0);      // relâmpago: ponto no mundo e força
uniform vec4 cor : source_color = vec4(0.1, 0.09, 0.17, 1.0);
uniform vec3 saida = vec3(1.0, 0.0, 0.0);
varying vec3 w;
varying vec3 nn;
varying float h;
varying float ang;

const float LARG = 420.0;      // metros de um ladrilho grande

float nivel() { return max(log2(max(raio, 8.0) * 6.28318 / LARG), 1.0); }

vec3 nuvem(float a, float y, float mult, float volta, float lod_) {
	float n = nivel(), lo = floor(n), f = smoothstep(0.0, 1.0, n - lo);
	float k = max(exp2(lo), 1.0) * mult;
	float u = (a + giro * volta) / 6.28318;
	float v = -y * mult / LARG;
	vec3 p = textureLod(cloud, vec2(u * k, v), lod_).rgb;
	vec3 q = textureLod(cloud, vec2(u * k * 2.0, v), lod_).rgb;
	return mix(p, q, f);
}

float faixa(float y, float mult) {      // estrias quase deitadas, em hélice, como numa supercélula
	float n = nivel(), lo = floor(n), f = smoothstep(0.0, 1.0, n - lo);
	float k = max(exp2(lo), 1.0);
	float u = (ang + giro * 2.2) / 6.28318;
	float v = y * 0.0036 * mult;
	return mix(texture(noise_tex, vec2(u * k * mult * 0.5 + u * k * 0.5, v - u * k * 0.5)).r, texture(noise_tex, vec2(u * k * mult + u * k, v - u * k)).r, f);
}

vec3 forma(float a, float hv) {
	float y = mix(-90.0, alto * mix(0.1, 1.0, forca), hv);
	float g = nuvem(a, y, 1.0, 1.0, 5.7).b;
	float g2 = nuvem(a, y, 2.0, 1.3, 5.4).b;
	float esc = clamp(raio / 220.0, 0.15, 1.0);
	float r = raio + 14.0 * esc;
	r -= smoothstep(0.26, 0.0, hv) * 70.0 * esc;               // o pé avança sobre o mar de nuvens
	r += pow(hv, 2.2) * 230.0 * esc;                           // o topo tomba para trás
	r += (0.6 - g) * 190.0 * esc + (0.55 - g2) * 60.0 * esc;      // gomos
	y += ((nuvem(a, 0.0, 1.0, 1.0, 6.6).b - 0.5) * 240.0 + (g2 - 0.5) * 30.0) * smoothstep(0.45, 1.0, hv) * mix(0.25, 1.0, forca);      // crista recortada
	return vec3(cos(a) * r, y, sin(a) * r);
}

void vertex() {
	h = UV.y;      // 0 no pé, 1 no topo
	ang = UV.x * 6.28318;
	vec3 q = forma(ang, h);
	float da = 0.016, dh = 0.03;
	vec3 ta = forma(ang + da, h) - forma(ang - da, h);
	vec3 th = forma(ang, min(h + dh, 1.0)) - forma(ang, max(h - dh, 0.0));
	nn = normalize(cross(ta, th));
	if (dot(nn, vec3(-cos(ang), 0.0, -sin(ang))) < 0.0) nn = -nn;
	w = q + (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

vec3 breu(vec3 v) {      // a mesma conta nos dois arquivos (sf_dentro e sf_muralha): sem ela aparece a emenda
	float a = atan(v.z, v.x) / 6.28318;
	float n = textureLod(noise_tex, vec2(a * 3.0 + TIME * 0.03, v.y * 0.9 - TIME * 0.02 + a), 1.0).r * 0.6 + textureLod(noise_tex, vec2(a * 7.0 + TIME * 0.07, v.y * 2.2 + a * 2.0), 1.0).r * 0.4;
	float s = pow(clamp(dot(v, saida) * 0.5 + 0.5, 0.0, 1.0), 7.0);
	return cor.rgb * (0.55 + n * 0.9) + vec3(0.2, 0.15, 0.17) * s * (0.4 + n);
}

void fragment() {
	float dist = length(w - CAMERA_POSITION_WORLD);
	float lod_ = clamp(log2(dist / 220.0), 0.0, 5.0);
	vec3 g = nuvem(ang, w.y, 1.0, 1.0, lod_ + 2.6);
	vec3 m = nuvem(ang, w.y, 3.0, 1.5, lod_ + 2.2);
	float e1 = faixa(w.y, 1.0), e2 = faixa(w.y, 3.0);
	vec3 N = normalize(nn);
	float hh = clamp(h + (g.b - 0.5) * 0.2, 0.0, 1.0);
	float ceu = 0.5 + 0.5 * N.y;                                                  // luz do céu, de cima
	float sl = clamp(dot(N, normalize(sol)) * 0.6 + 0.4, 0.0, 1.0);               // sol espalhado
	float luz = ceu * 0.42 + sl * 0.2 + (g.b - 0.5) * 0.3 + (e1 - 0.5) * 0.85 + (e2 - 0.5) * 0.24 + (m.r - 0.6) * 0.3;
	luz = clamp(luz * mix(0.5, 1.15, hh), 0.0, 1.0);
	vec3 c = mix(vec3(0.004, 0.005, 0.014), vec3(0.022, 0.024, 0.056), smoothstep(0.05, 0.36, luz));
	c = mix(c, vec3(0.095, 0.088, 0.16), smoothstep(0.3, 0.75, luz));
	c = mix(c, vec3(0.62, 0.3, 0.2), smoothstep(0.32, 0.8, luz) * smoothstep(0.45, 1.0, hh) * sl);      // a crista acende em cobre do lado do sol
	// brasa violeta no fundo dos gomos enquanto avança
	c += vec3(0.1, 0.015, 0.2) * fechando * smoothstep(0.55, 0.25, g.b) * smoothstep(0.35, 0.8, e1) * (1.0 - hh);
	// relâmpago por dentro
	float cl = raio_em.w * exp(-pow(length(w - raio_em.xyz) / 170.0, 2.0));
	c += vec3(0.42, 0.5, 1.0) * cl * (0.1 + luz * 1.5);
	c = mix(c, vec3(0.3, 0.26, 0.4), max(smoothstep(400.0, 3600.0, dist) * 0.55, smoothstep(0.82, 1.0, h) * 0.45));      // o ar entre a câmera e ela
	ALBEDO = mix(c, breu(normalize(w - CAMERA_POSITION_WORLD)), dentro * smoothstep(20.0, 260.0, dist));
}
