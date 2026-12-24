// Escudo: casca de favos que acende na borda, com uma onda de luz subindo.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.72, 0.28, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float hexd(vec2 p) { p = abs(p); return max(dot(p, normalize(vec2(1.0, 1.73))), p.x); }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec2 uv = vec2(UV.x * 26.0, UV.y * 13.0);
	vec2 s = vec2(1.0, 1.73), a = mod(uv, s) - s * 0.5, b = mod(uv - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	float edge = smoothstep(0.4, 0.49, hexd(g));
	float n = texture(noise_tex, UV * vec2(2.0, 1.0) + TIME * 0.05).r;
	float wave = smoothstep(0.12, 0.0, abs(fract(UV.y * 1.2 + TIME * 0.55) - 0.5)) * 0.6;
	float v = f * 0.95 + edge * (0.1 + f * 0.55 + wave * 0.45) * (0.5 + n) + wave * 0.05;
	ALBEDO = mix(color.rgb, vec3(1.3, 1.2, 1.0), clamp(v - 0.75, 0.0, 1.0)) * 1.1;
	ALBEDO = mix(color.rgb * color.rgb * 0.7, ALBEDO, smoothstep(0.1, 0.6, v));
	ALPHA = clamp(v * 1.35 + 0.17, 0.0, 0.95) * power * smoothstep(0.98, 0.8, UV.y);
}
