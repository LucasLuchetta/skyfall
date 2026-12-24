// Estouro desenhado: bola que abre em línguas, fura no meio e se rasga. pal: 0 fogo, 1 fogo-fátuo, 2 metal derretido.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int pal = 0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz);
	o += normalize(CAMERA_POSITION_WORLD - o) * s * 0.3;      // à frente do casco, para não ser cortado por ele
	vec4 c = VIEW_MATRIX * vec4(o, 1.0);
	c.xy += (UV - 0.5) * vec2(1.0, -1.0) * s;
	POSITION = PROJECTION_MATRIX * c;
}
float rnd(float n) { return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453); }
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0);
	float grow = 1.0 - pow(1.0 - min(prog * 1.9, 1.0), 3.0);
	float w = texture(noise_tex, q * 0.55 + seed * 3.0 - vec2(0.0, prog * 0.12)).g - 0.48;
	float w2 = texture(noise_tex, q * 1.3 + seed * 5.0).g - 0.48;
	vec2 p = q + vec2(w, w2) * 0.075;
	// bolhas de fogo que saem do centro, incham e murcham cada uma no seu tempo
	float best = -1.0, own = 0.0, zn = 0.0, z2b = 0.0; vec2 nb = vec2(0.0);
	for (int i = 0; i < 12; i++) {
		float fi = float(i), h1 = rnd(fi), h2 = rnd(fi + 31.0);
		float an = fi * 2.399 + seed * 6.283;
		vec2 c = vec2(cos(an), sin(an)) * (i == 0 ? 0.0 : 0.2 + 0.42 * h1) * grow + vec2(0.0, prog * prog * 0.12);
		float r = (0.24 + 0.15 * h2 + (i == 0 ? 0.14 : 0.0)) * (0.25 + 0.75 * grow) * (1.0 - smoothstep(0.38 + 0.3 * h2, 1.05, prog));
		vec2 e = (p - c) / max(r, 0.001);
		float z2 = 1.0 - dot(e, e);
		if (z2 > 0.0) {
			float z = sqrt(z2) * r + h1 * 0.1;
			if (z > best) { best = z; own = h1; nb = e; zn = sqrt(z2); z2b = z2; }
		}
	}
	if (best < 0.0) discard;
	vec3 c0 = vec3(0.34, 0.05, 0.03), c1 = vec3(0.98, 0.13, 0.02), c2 = vec3(1.3, 0.42, 0.03), c3 = vec3(1.5, 0.95, 0.2), c4 = vec3(1.7, 1.55, 1.1);
	if (pal == 1) { c0 = vec3(0.01, 0.12, 0.10); c1 = vec3(0.02, 0.42, 0.22); c2 = vec3(0.08, 0.92, 0.38); c3 = vec3(0.55, 1.35, 0.6); c4 = vec3(1.3, 1.65, 1.2); }
	if (pal == 2) { c0 = vec3(0.10, 0.03, 0.04); c1 = vec3(0.62, 0.05, 0.02); c2 = vec3(1.2, 0.24, 0.02); c3 = vec3(1.5, 0.62, 0.06); c4 = vec3(1.7, 1.3, 0.5); }
	if (pal == 3) { c0 = vec3(0.05, 0.16, 0.5); c1 = vec3(0.12, 0.42, 0.95); c2 = vec3(0.35, 0.8, 1.2); c3 = vec3(0.8, 1.25, 1.45); c4 = vec3(1.6, 1.65, 1.7); }
	if (pal == 4) { c0 = vec3(0.42, 0.46, 0.62); c1 = vec3(0.68, 0.74, 0.9); c2 = vec3(0.95, 0.98, 1.08); c3 = vec3(1.2); c4 = vec3(1.5); }
	float light = nb.y * 0.55 - nb.x * 0.25 + zn * 0.45;                    // luz de cima
	float heat = 0.86 - prog * 1.05 - own * 0.26 + (zn - 0.6) * 0.62 + w * 0.45 + light * 0.22 - length(q) * 0.34;
	vec3 c = mix(c0 * (0.75 + 0.9 * clamp(light, 0.0, 1.0)), c1, smoothstep(0.02, 0.12, heat));
	c = mix(c, c2, smoothstep(0.22, 0.32, heat));
	c = mix(c, c3, smoothstep(0.50, 0.60, heat));
	c = mix(c, c4, smoothstep(0.80, 0.92, heat));
	c = mix(c, mix(c0, c1, 0.6), smoothstep(0.30, 0.06, z2b) * 0.9);         // contorno de cada bolha
	ALBEDO = c;
	float er = smoothstep(0.5, 1.0, prog) * 0.75;
	ALPHA = smoothstep(0.0, 0.07, z2b) * smoothstep(er - 0.06, er + 0.03, w + 0.5);
}
