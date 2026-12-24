// Nuvem de tempestade fofa: plano sempre virado para a câmera (billboard), contorno irregular por ruído,
// topo claro e base escura, brilho na borda e clarão de relâmpago local.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

// paleta da referência: cúmulo branco iluminado, sombra lilás, base azul-acinzentada
uniform vec4 top_color : source_color = vec4(1.0, 0.98, 0.95, 1.0);
uniform vec4 mid_color : source_color = vec4(0.82, 0.8, 0.93, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.52, 0.55, 0.74, 1.0);
uniform float volume = 0.0;        // 1 = base bem mais escura que o topo (nuvens da rota)
uniform float opacity = 0.97;
uniform float calma = 0.0;         // 1 = massas lisas, sem gomo miúdo (paredes: não disputam com os navios)
uniform float screen_fade = 0.0;   // 1 = some no centro da tela (não cobre o navio do jogador)
uniform vec3 flash_pos = vec3(0.0, -1000.0, 0.0);
uniform float flash = 0.0;
uniform float flash_radius = 55.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying float seed;
varying vec3 center;
varying vec3 tint;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	return texture(noise_tex, p * 0.21).r;
}

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.6180339) * 50.0;
	tint = COLOR.rgb;
	center = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 scl = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(scl.x, 0.0, 0.0, 0.0), vec4(0.0, scl.y, 0.0, 0.0), vec4(0.0, 0.0, scl.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;      // R = luz, G = fendas, B = altura (a mesma da rota)

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float n = fbm(UV * 2.6 + seed + TIME * 0.025);
	// gomos: a textura escorrega devagar por dentro, como nuvem fervendo
	vec2 q = UV * 0.34 + seed * 0.37 + vec2(TIME * 0.0035, -TIME * 0.005) + (n - 0.5) * 0.03;
	vec3 t = texture(cloud, q).rgb;
	float soft = textureLod(cloud, q, 4.5).b;
	float r = length(uv * vec2(1.0, 1.12));
	float shape = r + (0.5 - soft) * 0.62 + (n - 0.5) * 0.3 + (0.5 - t.b) * 0.12;
	float a = (1.0 - smoothstep(0.6, 0.8, shape)) * (1.0 - smoothstep(0.84, 0.98, r));      // o segundo termo evita corte reto na borda do plano
	if (a < 0.01) discard;
	// a bola inteira tem um lado de luz (alto, à esquerda) e um de sombra; os gomos repetem isso em pequeno
	vec3 N = normalize(vec3(uv.x, -uv.y, sqrt(max(0.05, 1.0 - min(r * r, 0.95)))));
	float form = dot(N, normalize(vec3(-0.5, 0.72, 0.42)));
	float lit = 0.4 + form * 0.36 + (t.r - 0.62) * 0.75 * (1.0 - calma * 0.72) + (soft - 0.5) * 0.45;
	lit = clamp(lit - volume * (0.1 + uv.y * 0.42), 0.0, 1.0);
	vec3 col = mix(bottom_color.rgb, mid_color.rgb, smoothstep(0.08, 0.5, lit));
	col = mix(col, top_color.rgb, smoothstep(0.5, 0.95, lit));
	col = mix(col, bottom_color.rgb, smoothstep(0.35, 1.0, t.g) * 0.5 * (1.0 - calma * 0.8));
	// luz atravessando a beirada
	col += vec3(0.08, 0.07, 0.05) * top_color.rgb * top_color.rgb * smoothstep(0.5, 0.78, shape) * (0.5 + form * 0.5) * a;
	col *= tint;
	// relâmpago: acende as nuvens perto do ponto
	float fl = flash * (1.0 - smoothstep(0.0, flash_radius, distance(center, flash_pos)));
	col += vec3(0.35, 0.4, 0.6) * fl * (0.25 + t.r * 0.8);
	ALBEDO = col;
	float sf = mix(1.0, smoothstep(0.1, 0.38, distance(SCREEN_UV, vec2(0.5))), screen_fade);
	ALPHA = a * opacity * sf;
}
