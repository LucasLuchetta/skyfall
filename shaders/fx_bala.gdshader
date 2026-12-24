// Projétil desenhado, preso ao eixo do voo (Y local aponta para trás). style: 0 e 3 fogo em volta do ferro, 1 bola de fogo, 2 fitas do cristal.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "res://shaders/fx_comum.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int style = 1;
uniform int pal = 0;             // 0 fogo, 1 fogo-fátuo
uniform float aspect = 3.0;      // comprimento / largura
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, ax = MODEL_MATRIX[1].xyz;
	vec3 sd = normalize(cross(ax, CAMERA_POSITION_WORLD - o) + vec3(0.0001));
	VERTEX = o + ax * (1.0 - UV.y) + sd * (UV.x - 0.5) * length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	float u = 1.0 - UV.y, x = UV.x - 0.5, y = u * aspect;
	vec3 c = tint.rgb;
	float a = 0.0;
	vec3 f1 = vec3(0.95, 0.10, 0.015), f2 = vec3(1.25, 0.36, 0.03), f3 = vec3(1.45, 0.85, 0.16), f4 = vec3(1.6, 1.45, 0.95);
	if (pal == 1) { f1 = vec3(0.02, 0.36, 0.2); f2 = vec3(0.06, 0.85, 0.34); f3 = vec3(0.45, 1.3, 0.55); f4 = vec3(1.25, 1.6, 1.15); }
	if (style == 4) {      // riscos de vento cortado
		float fade = pow(1.0 - u, 0.8) * smoothstep(0.0, 0.08, u);
		float n = texture(noise_tex, vec2(x * 2.6 + seed, y * 0.05 - TIME * 1.1)).g;
		float body = smoothstep(0.5, 0.2, abs(x) + u * 0.12);
		float ln = smoothstep(0.5, 0.56, n) * body;
		float edge = smoothstep(0.05, 0.02, abs(abs(x) - 0.36 * (1.0 - u * 0.6)));
		a = max(ln * 0.9, edge * 0.6 * smoothstep(0.35, 0.6, n)) * fade * (1.0 - smoothstep(0.45, 1.0, prog));
		c = mix(tint.rgb, vec3(1.3), smoothstep(0.58, 0.68, n) * 0.55);
	} else if (style == 0 || style == 3) {      // fogo em volta do ferro: 0 manto atrás da bala, 3 línguas que passam por cima dela
		float yc = 0.5, R = 0.30;                                // centro e raio da bala
		vec2 q = vec2(x, y - yc);
		float k = clamp(q.y / (aspect - yc), 0.0, 1.0);
		// o ruído corre da frente para trás, contornando a bola
		float ang = atan(x, -q.y) / 3.1416;
		float n = texture(noise_tex, vec2(x * 0.55 + seed, y * 0.17 - TIME * 2.1)).g - 0.5;
		float n2 = texture(noise_tex, vec2(x * 1.2 - seed, y * 0.42 - TIME * 3.4)).g - 0.5;
		float n3 = texture(noise_tex, vec2(abs(ang) * 0.5 - TIME * 1.6, seed + sign(x) * 0.23)).g - 0.5;
		float d;
		if (style == 0) {
			float xx = x + n * 0.5 * smoothstep(0.05, 0.8, k);
			d = q.y < 0.0 ? length(q) - 0.38 : abs(xx) - 0.38 * pow(1.0 - k, 0.62);
			d += n3 * 0.16 * (1.0 - smoothstep(0.0, 0.3, k)) + (n2 * 0.5 + n * 0.3) * smoothstep(0.0, 0.4, k);
			c = tint.rgb * 0.8;                                                     // contorno na cor do time
			// miolo quente que esfria em degradê, com veios de ruído fino (sem degraus chapados)
			float veio = (texture(noise_tex, vec2(x * 2.4 + seed, y * 0.7 - TIME * 4.2)).g - 0.5) * 0.16;
			float e = d + veio;
			c = mix(c, f1, smoothstep(-0.0, -0.06, e));
			c = mix(c, f2, smoothstep(-0.05, -0.15, e + k * 0.04));
			c = mix(c, f3, smoothstep(-0.12, -0.23, e + k * 0.14));
			c = mix(c, f4, smoothstep(-0.19, -0.32, e + k * 0.32));
			c *= 0.82 + 0.36 * smoothstep(-0.05, 0.1, -veio);
			a = smoothstep(0.03, -0.05, d) * smoothstep(1.0, 0.72, k + n2 * 0.4) * smoothstep(0.5, 0.4, abs(x) + n2 * 0.1) * smoothstep(0.0, 0.14, y + n2 * 0.1);
		} else {
			float r = length(q) / R;
			float back = smoothstep(-0.35, 0.9, q.y / R);                            // mais fogo na metade de trás
			float edge = smoothstep(0.45, 1.05, r);
			float f = texture(noise_tex, vec2(x * 0.9 + seed * 2.0, y * 0.3 - TIME * 2.6)).g;
			d = f + back * 0.34 + edge * 0.2 - 0.86;
			c = mix(f1, f2, smoothstep(0.02, 0.11, d));
			c = mix(c, f3, smoothstep(0.08, 0.24, d));
			a = smoothstep(0.0, 0.09, d) * smoothstep(1.4, 1.05, r);
		}
	} else if (style == 2) {      // duas fitas trançadas em volta de um fio de luz
		float fade = pow(1.0 - u, 0.6) * smoothstep(0.0, 0.06, u);
		float ph = u * 9.0 - TIME * 16.0 + seed * 6.0, w = 0.1 * (1.0 - u * 0.7), am = 0.3 * sqrt(u) * (1.0 - u * 0.35);
		float s1 = smoothstep(w, w * 0.3, abs(x - sin(ph) * am)) * (0.6 + 0.4 * cos(ph));
		float s2 = smoothstep(w, w * 0.3, abs(x + sin(ph) * am)) * (0.6 - 0.4 * cos(ph));
		float mid = smoothstep(0.13 * (1.0 - u), 0.0, abs(x));
		a = clamp(max(max(s1, s2) * 1.5, mid), 0.0, 1.0) * fade;
		c = mix(tint.rgb * 0.85, vec3(1.5), max(mid * 0.6 * (1.0 - u), 0.0));
	} else {               // gota de fogo em tons chapados, com contorno escuro
		float r = 0.33, yc = 0.4;
		float n = texture(noise_tex, vec2(x * 0.45 + seed, y * 0.16 - TIME * 1.9)).g - 0.5;
		float n2 = texture(noise_tex, vec2(x * 0.9 - seed, y * 0.4 - TIME * 3.1)).g - 0.5;
		float k = clamp((y - yc) / (aspect - yc), 0.0, 1.0);
		float xx = x + n * 0.42 * smoothstep(0.0, 0.7, k);
		float d = y < yc ? length(vec2(x, y - yc)) - r : abs(xx) - r * pow(1.0 - k, 0.75);
		d += (n2 * 0.34 + n * 0.2) * smoothstep(0.02, 0.45, k);
		vec3 hotc = mix(tint.rgb, vec3(1.0, 0.9, 0.45), 0.62) * 1.25;
		c = tint.rgb * tint.rgb * 0.38;
		c = mix(c, tint.rgb, smoothstep(-0.045, -0.065, d));
		c = mix(c, hotc, smoothstep(-0.14, -0.16, d + k * 0.1));
		c = mix(c, vec3(1.55, 1.5, 1.25), smoothstep(-0.225, -0.245, d + k * 0.3));
		a = smoothstep(0.012, -0.012, d);
	}
	ALBEDO = c;
	ALPHA = a * tint.a;
}
