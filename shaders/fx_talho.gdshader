// Dois talhos cruzados: lâminas em crescente que riscam, engrossam e afinam. Virado para a câmera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/fx_comum.gdshaderinc"
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz);
	o += normalize(CAMERA_POSITION_WORLD - o) * s * 0.3;
	vec4 c = VIEW_MATRIX * vec4(o, 1.0);
	c.xy += (UV - 0.5) * vec2(1.0, -1.0) * s;
	POSITION = PROJECTION_MATRIX * c;
}
float blade(vec2 q, float an, float t) {      // distância com sinal: > 0 dentro
	vec2 p = vec2(cos(an) * q.x + sin(an) * q.y, -sin(an) * q.x + cos(an) * q.y);
	float b = p.y - 0.26 * p.x * p.x + 0.07;
	float w = 0.115 * (1.0 - p.x * p.x / 0.86) * (1.0 - smoothstep(0.35, 1.0, t));
	float head = mix(-1.0, 1.05, 1.0 - pow(1.0 - clamp(t * 3.2, 0.0, 1.0), 2.0));      // a ponta corre
	float tail = mix(-1.05, 0.7, smoothstep(0.35, 1.0, t));
	return min(w - abs(b), min(head - p.x, p.x - tail) * 0.35);
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0);
	float a0 = seed * 6.283;
	float d = max(blade(q, a0, prog * 1.25), blade(q, a0 + 1.75, (prog - 0.16) * 1.25));
	if (d < 0.0) discard;
	vec3 c = mix(vec3(0.03, 0.07, 0.22), tint.rgb, smoothstep(0.012, 0.02, d));
	c = mix(c, vec3(1.6), smoothstep(0.032, 0.045, d));
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.008, d);
}
