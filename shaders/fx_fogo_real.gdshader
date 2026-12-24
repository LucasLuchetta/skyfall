shader_type spatial;
// Fogo simulado (tools/textura_fogo.py): cada partícula toca os quadros de uma bola de fogo, do branco quente à fuligem.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float energy = 3.2;
uniform float stretch = 0.0;      // > 0: alonga no sentido do movimento (jato perto da boca)
uniform float smoke = 0.75;
uniform float calor = 1.0;       // < 1: menos branco, mais laranja e vermelho
uniform float macio = 0.0;       // > 0: some a esta distância de algo sólido, com a profundidade certa. 0: conta antiga (VERTEX passa duas vezes pela câmera e o fogo enfraquece sobre cascos), mantida porque o visual foi aprovado assim
uniform int hue = 0;             // 0 fogo, 1 fogo-fátuo, 2 metal derretido, 3 gelo
varying float fundo;
varying float age;
varying float pick;
vec3 ramp(float t) {
	if (hue == 1 || hue == 3) {
		vec3 a = hue == 1 ? vec3(0.0, 0.14, 0.09) : vec3(0.0, 0.08, 0.26), b = hue == 1 ? vec3(0.02, 0.62, 0.26) : vec3(0.05, 0.42, 0.95), d = hue == 1 ? vec3(0.8, 1.0, 0.72) : vec3(0.88, 0.97, 1.0);
		return mix(mix(mix(vec3(0.0), a, smoothstep(0.0, 0.12, t)), b, smoothstep(0.1, 0.5, t)), d, smoothstep(0.5, 0.95, t));
	}
	if (hue == 2) t *= 0.82;
	vec3 c = mix(vec3(0.0), vec3(0.22, 0.015, 0.0), smoothstep(0.0, 0.1, t));
	c = mix(c, vec3(0.9, 0.12, 0.01), smoothstep(0.08, 0.3, t));
	c = mix(c, vec3(1.0, 0.38, 0.04), smoothstep(0.26, 0.5, t));
	c = mix(c, vec3(1.0, 0.72, 0.22), smoothstep(0.46, 0.72, t));
	return mix(c, vec3(1.0, 0.94, 0.7), smoothstep(0.68, 0.95, t));
}
vec3 frame(vec2 uv, float f) {
	vec2 at = vec2(mod(f, 8.0), floor(f / 8.0) + pick * 4.0);
	return textureLod(tex, (at + clamp(uv, 0.01, 0.99)) / 8.0, 0.0).rgb;
}
void vertex() {
	age = INSTANCE_CUSTOM.y;
	pick = step(0.5, fract(INSTANCE_CUSTOM.z * 7.31));
	float s = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.x;
	vec3 vx = vec3(cos(a), sin(a), 0.0), vy = vec3(-sin(a), cos(a), 0.0);
	if (stretch > 0.0) {
		vec3 d = (VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[1].xyz), 0.0)).xyz;
		vec2 q = normalize(d.xy + vec2(0.0001));
		vy = vec3(q, 0.0) * (1.0 + stretch * length(d.xy));
		vx = vec3(q.y, -q.x, 0.0);
	}
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xyz += (vx * VERTEX.x + vy * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * c;
	fundo = c.z;
	VERTEX = c.xyz;
}
void fragment() {
	float f = clamp(age, 0.0, 1.0) * 30.0;
	vec3 q = mix(frame(UV, floor(f)), frame(UV, floor(f) + 1.0), fract(f));
	float far = 1.0;
	float dz = texture(depth_tex, SCREEN_UV).r;
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
	far = macio > 0.0 ? smoothstep(-0.1, macio, (-w.z / w.w) + fundo) : smoothstep(0.0, 2.5, (-w.z / w.w) + VERTEX.z);      // não corta seco ao encostar no casco
	float d = pow(q.g, 0.55) * far * COLOR.a;
	float heat = q.r * mix(1.12, 0.95, age);
	vec3 cor = ramp(heat * calor);
	if (hue == 0 || hue == 2) cor *= mix(vec3(1.0), vec3(1.25, 0.8, 0.55), 1.0 - smoothstep(0.55, 0.9, heat * calor));
	vec3 fire = cor * energy * (0.45 + heat) * far * COLOR.a;
	vec3 soot = (hue == 1 ? vec3(0.02, 0.09, 0.065) : (hue == 3 ? vec3(0.3, 0.42, 0.6) : vec3(0.075, 0.062, 0.058))) * (0.35 + 1.3 * q.b);
	ALBEDO = fire + soot * d * smoke;
	ALPHA = d * mix(smoke, 0.96, smoothstep(0.05, 0.35, q.r));
}
