// Camada de nuvens: plano grande com ruído fbm rolando com o vento. Várias camadas empilhadas dão volume.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform vec4 light_color : source_color = vec4(1.0, 0.98, 0.95, 1.0);
uniform vec4 shade_color : source_color = vec4(0.5, 0.6, 0.88, 1.0);
uniform float scale = 0.012;
uniform vec2 drift = vec2(0.006, 0.002);
uniform float coverage = 0.42;
uniform float softness = 0.22;
uniform float opacity = 0.92;
uniform float seed = 0.0;
uniform float edge_fade = 0.42;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;   // ruído pré-calculado (barato)

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	// duas leituras da textura de ruído em escalas diferentes no lugar de 6 oitavas calculadas
	return texture(noise_tex, p * 0.25).r * 0.75 + texture(noise_tex, p * 1.1 + 0.37).r * 0.25;
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wpos.xz * scale + TIME * drift + seed;
	float n = fbm(p);
	float a = smoothstep(coverage, coverage + softness, n);
	// lado "de cima" da nuvem mais claro: compara com amostra deslocada na direção do sol
	float top = fbm(p + vec2(-0.035, -0.02));
	float lit = clamp((n - top) * 6.0 + 0.6, 0.0, 1.0);
	lit = mix(lit, 1.0, smoothstep(coverage + softness, coverage + softness * 3.0, n) * 0.5);
	ALBEDO = mix(shade_color.rgb, light_color.rgb, lit);
	float r = length(UV - 0.5);
	a *= smoothstep(0.5, edge_fade, r);
	ALPHA = a * opacity;
}
