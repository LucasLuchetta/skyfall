// Muralha da tempestade: a face de um furacão visto de dentro do olho. A luz foi calculada num volume de nuvem
// (tools/textura_tempestade.py) e aqui só se tinge: R sol, G céu, B luz de dentro, A o quanto tapa.
// Duas oitavas se trocam conforme o círculo encolhe: nada pula nem estica. O corpo é opaco; só a copa mistura com o céu.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D volume : filter_linear_mipmap_anisotropic, repeat_enable;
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
varying vec2 lados;      // seno e cosseno do ângulo, para o sol

const float LARG = 1250.0;      // metros de uma volta do desenho

// x: repetições da oitava de agora; y: o quanto já é a próxima
vec2 oitava() { float n = max(log2(max(raio, 8.0) * 6.28318 / LARG), 0.0), lo = floor(n); return vec2(exp2(lo), smoothstep(0.15, 0.85, n - lo)); }
vec4 pega(vec2 o, float a, float v, float volta, float mult) {
	float u = (a + giro * volta) / 6.28318 * mult;
	v = clamp(v, 0.004, 0.996);
	vec4 p = vec4(0.0), q = vec4(0.0);
	if (o.y < 1.0) p = texture(volume, vec2(u * o.x, v));
	if (o.y > 0.0) q = texture(volume, vec2(u * o.x * 2.0, v));
	return mix(p, q, o.y);
}

void vertex() {
	float h = UV.y, a = UV.x * 6.28318;
	vec2 o = oitava();
	float u = (a + giro) / 6.28318 * o.x;
	float g = mix(textureLod(volume, vec2(u, 0.62), 6.5).b, textureLod(volume, vec2(u * 2.0, 0.62), 6.5).b, o.y);
	float esc = clamp(raio / 260.0, 0.12, 1.0);
	float r = raio + 10.0 * esc - smoothstep(0.24, 0.0, h) * 80.0 * esc + pow(h, 2.0) * 260.0 * esc + (g - 0.5) * 90.0 * esc;
	float y = mix(-90.0, alto * mix(0.1, 1.12, forca), h);
	lados = vec2(cos(a), sin(a));
	w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(lados.x * r, y, lados.y * r);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

vec3 breu(vec3 v) {      // a mesma conta nos dois arquivos (sf_dentro e sf_muralha): sem ela aparece a emenda
	float a = atan(v.z, v.x) / 6.28318;
	float n = textureLod(noise_tex, vec2(a * 3.0 + TIME * 0.03, v.y * 0.9 - TIME * 0.02 + a), 1.0).r * 0.6 + textureLod(noise_tex, vec2(a * 7.0 + TIME * 0.07, v.y * 2.2 + a * 2.0), 1.0).r * 0.4;
	float s = pow(clamp(dot(v, saida) * 0.5 + 0.5, 0.0, 1.0), 7.0);
	return cor.rgb * (0.55 + n * 0.9) + vec3(0.2, 0.15, 0.17) * s * (0.4 + n);
}

void fragment() {
	vec3 ate = w - CAMERA_POSITION_WORLD;
	float dist = length(ate);
	float a = UV.x * 6.28318, v = 1.0 - UV.y;
	vec2 o = oitava();
	vec2 lado = normalize(lados);
	vec4 t = pega(o, a, v, 1.0, 1.0);
	// paralaxe: o que está mais à frente anda mais, e a face ganha fundo
	vec3 vis = ate / dist;
	float frente = max(dot(vis.xz, lado), 0.35);
	float solta = (t.g - 0.45) * 34.0;
	t = pega(o, a - dot(vis.xz, vec2(-lado.y, lado.x)) / frente * solta / max(raio, 60.0), v, 1.0, 1.0);
	// farrapos mais rápidos passando na frente da metade de baixo
	vec4 f = pega(o, a + 1.7, 0.45 + v * 0.55, 1.9, 1.0);
	float fa = smoothstep(0.42, 0.85, f.g) * smoothstep(0.3, 0.62, v) * 0.7;
	t.rgb = mix(t.rgb, f.rgb * vec3(0.7, 0.85, 1.0), fa);
	// de perto entra um desenho miúdo, senão a face borra
	float perto = 1.0 - smoothstep(120.0, 620.0, dist);
	if (perto > 0.0) {
		vec4 m = pega(o, a, 0.46 + 0.49 * abs(fract(v * 2.6) * 2.0 - 1.0), 1.3, 5.0);
		t.rg = clamp(t.rg + (m.rg - 0.5) * vec2(0.42, 0.5) * perto, 0.0, 1.0);
	}

	float h = UV.y;
	vec2 sh = normalize(sol.xz);
	float contra = 0.5 + 0.5 * dot(lado, -sh);      // 1: a face olha para o sol
	float ceu = t.g * t.g;
	float s = smoothstep(0.25, 1.0, t.r);
	vec3 c = vec3(0.006, 0.008, 0.02);
	c += vec3(0.088, 0.1, 0.17) * ceu * mix(0.75, 1.45, h);
	c += mix(vec3(0.05, 0.045, 0.085), vec3(0.75, 0.4, 0.25), smoothstep(0.35, 0.85, h) * contra) * s * mix(0.5, 1.15, smoothstep(0.1, 0.8, h)) * mix(0.6, 1.15, contra);
	c += vec3(0.05, 0.012, 0.1) * t.b * (1.0 - h) * (0.4 + 0.6 * fechando);      // brasa violeta por dentro
	// relâmpago: acende por dentro, na massa toda em volta
	float q = length(w - raio_em.xyz);
	c += vec3(0.5, 0.6, 1.0) * raio_em.w * (exp(-q * q / 40000.0) * (0.15 + 1.5 * t.b * t.b + 0.5 * t.r) + exp(-q / 420.0) * 0.12 * t.b);
	c = mix(c, vec3(0.36, 0.33, 0.47), smoothstep(300.0, 3400.0, dist) * mix(0.4, 0.62, h));      // o ar entre a câmera e ela
	ALBEDO = mix(c, breu(vis), dentro * smoothstep(20.0, 260.0, dist));
	//COPA ALPHA = mix(t.a, 1.0, dentro * smoothstep(20.0, 260.0, dist));
}
