// Muralha da tempestade do Skyfall (cilindro) e as tampas de cima e de baixo (discos). Escura, roxa, com raios.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float tampa = 0.0;
uniform float raio = 1000.0;
uniform vec2 centro = vec2(0.0);
uniform float forca = 1.0;
uniform float fechando = 0.0;    // avançando: ferve mais depressa e relampeja mais
uniform float alto = 700.0;      // altura em que o topo da muralha se desfaz
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 d = w.xz - centro;
	float ang = atan(d.y, d.x);
	float volta = max(round(raio / 160.0 / 5.0) * 5.0, 5.0);      // vezes 1,6 dá inteiro: a emenda não aparece
	vec2 p = tampa > 0.5 ? w.xz * 0.0016 : vec2(ang / 6.28318 * volta * 1.6, w.y * 0.0042);
	float a = texture(noise_tex, p + vec2(TIME * 0.012, -TIME * 0.006)).r;
	float b = texture(noise_tex, p * 2.7 + vec2(-TIME * 0.02, TIME * 0.011) + a * 0.12).r;
	float n = a * 0.65 + b * 0.35;
	vec3 c = mix(vec3(0.03, 0.025, 0.09), vec3(0.31, 0.24, 0.5), smoothstep(0.32, 0.72, n));
	float cel = floor(TIME * 3.0);
	vec2 cq = p * vec2(1.5, tampa > 0.5 ? 1.5 : 1.0);
	vec2 cf = fract(cq) - 0.5;
	float pisca = step(mix(0.93, 0.8, fechando), fract(sin(cel * 12.98 + dot(floor(cq), vec2(78.2, 37.7))) * 43758.5)) * smoothstep(0.5, 0.08, length(cf));      // clarão redondo, sem borda reta
	c += vec3(0.5, 0.55, 1.0) * pisca * smoothstep(0.5, 0.75, n) * (1.0 - fract(TIME * 3.0));
	c = mix(c, vec3(0.2, 0.17, 0.38), 0.3);
	if (tampa < 0.5) c += vec3(0.5, 0.2, 0.75) * fechando * (0.12 + 0.1 * sin(TIME * 2.4)) * smoothstep(0.45, 0.7, n);
	float al = smoothstep(0.24, 0.62, n) * 0.1 + 0.88;
	if (tampa > 0.5) al *= 1.0 - smoothstep(raio * (w.y > alto * 0.3 ? 0.72 : 0.985), raio, length(d));
	else al *= 1.0 - smoothstep(alto * 0.72, alto, w.y + (n - 0.5) * alto * 0.5);
	if (tampa < 0.5) {      // pé quase negro, topo iluminado: lê como uma muralha de nuvem, não como neblina
		float h = clamp(w.y / alto, 0.0, 1.0);
		c *= mix(0.32, 1.15, smoothstep(0.02, 0.7, h));
		c += vec3(0.34, 0.3, 0.42) * smoothstep(0.62, 1.05, h + (n - 0.5) * 0.7);
	}
	float dist = length(w - CAMERA_POSITION_WORLD);
	if (tampa > 0.5) c = c * c * vec3(0.55, 0.6, 0.8) + vec3(0.012, 0.012, 0.03) + vec3(0.35, 0.3, 0.8) * pisca * 0.3 * (1.0 - fract(TIME * 3.0));      // mar de tempestade: escuro, para as ilhas saltarem
	c = mix(c, vec3(0.4, 0.44, 0.7), smoothstep(500.0, 3500.0, dist) * 0.12);      // longe, azula com o ar
	float perto = smoothstep(4.0, 45.0, length(w - CAMERA_POSITION_WORLD));
	ALBEDO = c;
	ALPHA = clamp(al * forca * mix(0.35, 1.0, perto), 0.0, 0.96);
}
