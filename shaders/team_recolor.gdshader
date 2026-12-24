// Usa a textura do modelo gerado e troca o turquesa (cor do time) por outra cor de time.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D rough_tex : hint_roughness_g, filter_linear_mipmap;
uniform bool has_normal = false;
uniform bool has_rough = false;
uniform float target_hue = 0.0;      // 0.0 = vermelho
uniform float hue_center = 0.49;     // turquoise
uniform float hue_width = 0.09;
uniform float ghost = 0.0;           // 0..1 transparência (invisível)

// --- animação das partes (barbatanas batendo e bandeira tremulando), medidas em data/models.json ---
uniform bool animate = false;
uniform float wing_root = 0.16;
uniform float wing_pivot_y = -0.2;
uniform float wing_y_max = -0.05;
uniform float wing_x_min = -0.32;
uniform float wing_x_max = 0.02;
uniform float flap_speed = 3.2;
uniform float flap_amp = 0.32;
// até 3 bandeiras: (x do mastro, altura mínima, comprimento). Altura 99 = sem bandeira.
uniform vec3 flag_a = vec3(0.0, 99.0, 0.1);
uniform vec3 flag_b = vec3(0.0, 99.0, 0.1);
uniform vec3 flag_c = vec3(0.0, 99.0, 0.1);
uniform float phase = 0.0;
// giro do Coração de Cristal: tudo acima do pedestal gira e flutua
uniform bool spin = false;
uniform float spin_y = -0.25;
uniform float spin_speed = 0.5;
// brilho na cor do time (cristais)
uniform float team_emission = 0.0;
uniform float hit_flash = 0.0;   // pisca branco ao levar dano
uniform vec2 wind_local = vec2(-1.0, 0.0);   // vento aparente no espaço do modelo (x = proa, y = lado)

void vertex() {
	vec3 v = VERTEX;
	if (spin && v.y > spin_y) {
		float a = TIME * spin_speed;
		VERTEX.x = v.x * cos(a) - v.z * sin(a);
		VERTEX.z = v.x * sin(a) + v.z * cos(a);
		VERTEX.y += sin(TIME * 1.2) * 0.02;
	}
	if (animate) {
	float side = abs(v.z);
	// barbatanas: giram em torno da linha da raiz, na borda do casco
	if (side > wing_root + 0.012 && v.y < wing_y_max && v.x > wing_x_min && v.x < wing_x_max) {
		float ang = sin(TIME * flap_speed + phase) * flap_amp;
		vec2 p = vec2(side - wing_root, v.y - wing_pivot_y);
		vec2 r = vec2(p.x * cos(ang) - p.y * sin(ang), p.x * sin(ang) + p.y * cos(ang));
		VERTEX.z = sign(v.z) * (wing_root + r.x);
		VERTEX.y = wing_pivot_y + r.y;
	}
	// bandeiras: só vértices com cor de bandeira (turquesa na textura) se mexem; mastro e vergas ficam parados
	vec3 tcol = textureLod(albedo_tex, UV, 0.0).rgb;
	float mx = max(tcol.r, max(tcol.g, tcol.b));
	float mn = min(tcol.r, min(tcol.g, tcol.b));
	bool is_flag_col = (mx - mn) > 0.15 && tcol.b > tcol.r * 1.15 && tcol.g > tcol.r * 1.05;
	vec3 flags[3] = vec3[3](flag_a, flag_b, flag_c);
	for (int i = 0; i < 3; i++) {
		vec3 f = flags[i];
		if (is_flag_col && v.y > f.y && v.x > f.x - 0.01 && v.x < f.x + f.z * 1.3 && abs(v.z) < 0.05) {
			float dx = v.x - f.x;
			float k = clamp(dx / f.z, 0.0, 1.0);
			vec2 w = length(wind_local) > 0.001 ? normalize(wind_local) : vec2(-1.0, 0.0);
			float th = atan(w.y, w.x);
			float dz = v.z + sin(TIME * 9.0 + dx * 45.0 + phase + float(i)) * 0.03 * k;
			VERTEX.x = f.x + dx * cos(th) - dz * sin(th);
			VERTEX.z = dx * sin(th) + dz * cos(th);
			VERTEX.y += sin(TIME * 7.0 + dx * 30.0) * 0.008 * k;
		}
	}
	}
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * clamp(p - 1.0, 0.0, 1.0);
}

void fragment() {
	vec3 col = texture(albedo_tex, UV).rgb;
	vec3 hsv = rgb2hsv(col);
	float dh = abs(fract(hsv.x - hue_center + 0.5) - 0.5);
	float m = (1.0 - smoothstep(hue_width * 0.6, hue_width, dh)) * smoothstep(0.18, 0.3, hsv.y);
	vec3 rec = hsv2rgb(vec3(target_hue, min(1.0, hsv.y * 1.1), hsv.z * 0.95));
	ALBEDO = mix(col, rec, m);
	EMISSION = mix(col, rec, m) * m * team_emission + vec3(1.0, 0.85, 0.7) * hit_flash;
	ROUGHNESS = has_rough ? texture(rough_tex, UV).g : 0.7;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ALPHA = 1.0 - ghost;
}
