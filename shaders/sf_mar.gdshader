// Mar de nuvens com relevo (tools/nuvem_mar.py): a malha sobe pela altura da textura e o desenho usa a mesma inclinação.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D mar : filter_linear_mipmap_anisotropic, repeat_enable;      // RG = inclinação, B = altura, A = claridade
uniform vec3 sol = vec3(0.6, 0.4, 0.6);
uniform vec3 topo : source_color = vec3(1.0, 0.9, 0.78);
uniform vec3 meio : source_color = vec3(0.86, 0.68, 0.74);
uniform vec3 vale : source_color = vec3(0.27, 0.33, 0.62);
uniform vec3 longe_sol : source_color = vec3(1.0, 0.76, 0.56);
uniform vec3 longe_op : source_color = vec3(0.62, 0.66, 0.86);
const float LADO = 1400.0;
const float ALTO = 150.0;
uniform vec2 centro = vec2(0.0);      // o círculo da tempestade: a sombra dela chega antes da muralha
uniform float raio = 100000.0;
uniform float forca = 0.0;
varying vec3 w;
varying float macro;
vec2 anda(vec2 p) { return p / LADO + TIME * vec2(0.0011, 0.0005); }
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	macro = smoothstep(0.3, 0.68, textureLod(noise_tex, w.xz * 0.00023 + 0.13, 0.0).r);      // vales largos quebram a repetição
	float y = textureLod(mar, anda(w.xz), 2.0).b * mix(0.5, 1.0, macro) - 1.0;
	VERTEX.y += y * ALTO;
	w.y += y * ALTO;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - w);
	float dist = length(CAMERA_POSITION_WORLD - w);
	vec4 g = texture(mar, anda(w.xz));
	vec4 f = texture(mar, anda(w.xz) * 4.0 + 0.37);
	float perto = 1.0 - smoothstep(150.0, 800.0, dist);
	vec2 inc = (g.rg - 0.5) * 2.5 * mix(0.6, 1.0, macro) + (f.rg - 0.5) * 0.9 * perto;
	vec3 n = normalize(vec3(-inc.x, 1.0, -inc.y));
	float dif = dot(n, sol);
	float luz = smoothstep(-0.25, 0.95, dif) * 0.8 + (g.a - 0.5) * 0.75 + (g.b * mix(0.6, 1.0, macro) - 0.5) * 0.45 + (f.a - 0.5) * 0.25 * perto + 0.08;
	luz = clamp(luz, 0.0, 1.0);
	vec3 c = mix(vale, meio, smoothstep(0.05, 0.42, luz));
	c = mix(c, topo, smoothstep(0.38, 0.85, luz));
	// contra o sol a crista acende por dentro
	float contra = pow(max(dot(-v, sol), 0.0), 3.0);
	c += vec3(1.0, 0.58, 0.3) * contra * (0.12 + 0.75 * smoothstep(0.45, 0.8, g.a) * (1.0 - max(dot(n, v), 0.0)));
	float lado = dot(normalize(-v.xz + 1e-5), normalize(sol.xz)) * 0.5 + 0.5;
	c = mix(c, mix(longe_op, longe_sol, smoothstep(0.25, 1.0, lado)), 1.0 - exp(-dist * 0.0004));
	float d = length(w.xz - centro) - raio;
	float s = forca * smoothstep(-min(520.0, raio * 0.8), 20.0, d + (g.b - 0.5) * 90.0);
	c = mix(c, vec3(0.02, 0.026, 0.062) + vec3(0.13, 0.13, 0.22) * luz * luz, s * 0.94);
	ALBEDO = c;
}
