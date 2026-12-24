// Desenho no plano do navio, um por elemento: 0 rosa dos ventos (ouro), 1 chão em brasa, 2 redemoinho de almas, 3 geada, 4 pétalas do canto, 5 aviso de área.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
float line(float r, float at, float w) { return smoothstep(w, w * 0.35, abs(r - at)); }
float nz(vec2 p) { return texture(noise_tex, p).g; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), an = atan(p.y, p.x), a = an / 6.28318 + 0.5;
	float open = smoothstep(0.0, 0.12, prog), n = nz(p * 0.4 + seed);
	float fade = open * smoothstep(1.0, 0.78, prog + (n - 0.5) * 0.2);
	float v = 0.0, dark = 0.0;      // v: brilho 0..1; dark: escurece as nuvens para o desenho aparecer
	if (kind == 0) {
		float t = an + TIME * 0.15;
		float k = abs(fract(t * 4.0 / 6.28318) - 0.5) * 2.0, k2 = abs(fract(t * 4.0 / 6.28318 + 0.5) - 0.5) * 2.0;
		float s1 = r - mix(0.2, 0.84, pow(k, 5.0)), s2 = r - mix(0.2, 0.56, pow(k2, 5.0));
		v = line(r, 0.93, 0.022) + line(r, 0.86, 0.009) * 0.7 + smoothstep(0.02, 0.0, s1) * 0.75 + smoothstep(0.02, 0.0, s2) * 0.5;
		v += smoothstep(0.3, 0.42, abs(fract(a * 48.0) - 0.5)) * line(r, 0.895, 0.03) * 0.6;
		v = mix(v, 0.15, smoothstep(0.17, 0.14, r));
		dark = smoothstep(0.97, 0.6, r) * 0.3;
	} else if (kind == 1) {
		vec2 w = p + (vec2(nz(p * 0.7 + seed), nz(p * 0.7 + seed + 0.4)) - 0.5) * 0.35;
		float crack = 1.0 - smoothstep(0.0, 0.09, abs(nz(w * 0.55 + seed) - 0.5));
		float lick = nz(vec2(a * 3.0, r * 0.7 - TIME * 0.35) + seed);
		float edge = 0.72 + lick * 0.28;
		v = crack * smoothstep(0.95, 0.35, r) * (0.55 + 0.45 * sin(TIME * 5.0 + n * 20.0));
		v = max(v, smoothstep(0.2, 0.0, abs(r - edge + 0.1)) * (0.35 + lick * 0.9));
		dark = smoothstep(edge + 0.03, edge - 0.25, r) * 0.78;
	} else if (kind == 2) {
		float sw = a * 3.0 + r * 1.3 - TIME * 0.28;
		float f = nz(vec2(sw, r * 0.55 + TIME * 0.05) + seed), g = nz(vec2(sw * 2.0 + 0.3, r * 1.2) + seed);
		v = smoothstep(0.45, 0.85, f * 0.7 + g * 0.45) * smoothstep(0.98, 0.7, r + (g - 0.5) * 0.25) * smoothstep(0.1, 0.4, r);
		v = max(v, line(r + (f - 0.5) * 0.12, 0.84, 0.07) * 0.75);
		dark = smoothstep(1.0, 0.65, r + (f - 0.5) * 0.3) * 0.6;
	} else if (kind == 3) {
		float s = 6.28318 / 6.0, q = abs(mod(an + 0.26, s) - s * 0.5);
		vec2 u = vec2(cos(q), sin(q)) * r;
		float grow = open * 0.9;
		v = smoothstep(0.018, 0.006, u.y) * step(u.x, grow);
		for (int i = 1; i < 6; i++) {      // ramos de samambaia
			float x0 = float(i) * 0.145, len = 0.24 - abs(float(i) - 3.0) * 0.045;
			vec2 d = u - vec2(x0, 0.0);
			float al = dot(d, vec2(0.6, 0.8)), ac = abs(dot(d, vec2(-0.8, 0.6)));
			v = max(v, smoothstep(0.013, 0.004, ac) * step(0.0, al) * step(al, len) * step(x0, grow));
		}
		float rime = nz(p * 1.4 + seed);
		v = max(v, smoothstep(0.55, 0.8, rime + smoothstep(0.55, 0.95, r) * 0.35) * smoothstep(1.0, 0.9, r) * 0.55);
		dark = smoothstep(1.0, 0.8, r + (rime - 0.5) * 0.2) * 0.35;
	} else if (kind == 4) {
		for (int i = 0; i < 3; i++) {      // três coroas de pétalas abrindo
			float t = fract(prog * 1.6 + float(i) / 3.0), pet = abs(cos((an + float(i) * 0.26) * 6.0));
			float d = r - t * mix(0.72, 0.98, pow(pet, 0.7));
			float veio = 0.75 + 0.25 * nz(vec2(a * 8.0, r * 0.4) + seed);      // pétala cheia, clara na ponta, sem contorno
			v = max(v, pow(smoothstep(-0.42, 0.0, d), 2.2) * smoothstep(0.03, 0.0, d) * veio * smoothstep(0.05, 0.3, t) * smoothstep(1.0, 0.65, t));
		}
		dark = smoothstep(1.0, 0.6, r) * 0.55;
	} else {
		float fill = smoothstep(0.0, 1.0, prog);
		v = line(r, 0.95, 0.025) + smoothstep(0.02, 0.0, abs(r - fill * 0.95)) * 0.5;
		float hz = nz(vec2(a * 4.0, r * 0.5 - TIME * 0.3) + seed);
		v = max(v, smoothstep(0.62, 0.95, r) * step(r, 0.95) * smoothstep(0.35, 0.8, hz) * 0.7);
		dark = step(r, 0.95) * 0.34;
	}
	v = clamp(v, 0.0, 1.0) * fade * step(r, 1.0);
	dark *= fade;
	vec3 deep = tint.rgb * tint.rgb * (kind == 1 ? vec3(0.12, 0.05, 0.05) : vec3(0.22, 0.2, 0.3));
	vec3 lit = mix(tint.rgb * 0.95, mix(tint.rgb, vec3(1.5, 1.45, 1.3), 0.55), smoothstep(0.6, 1.0, v));
	if (kind == 1) lit = mix(vec3(0.75, 0.06, 0.01), mix(vec3(1.3, 0.36, 0.03), vec3(1.6, 1.0, 0.25), smoothstep(0.65, 1.0, v)), smoothstep(0.2, 0.65, v));      // brasa: vermelho, laranja, amarelo
	ALBEDO = mix(deep, lit, smoothstep(0.08, 0.6, v));
	ALPHA = max(dark, v) * tint.a;
}
