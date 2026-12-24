// Bolha escura em volta da câmera, dentro da tempestade: fecha a vista onde a neblina já cobriu tudo.
// Para o lado do abrigo passa um resto de luz, que mostra por onde sair.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(0.1, 0.09, 0.17, 1.0);
uniform float dentro = 0.0;
uniform vec3 saida = vec3(1.0, 0.0, 0.0);
varying vec3 d;
vec3 breu(vec3 v) {      // a mesma conta nos dois arquivos (sf_dentro e sf_muralha): sem ela aparece a emenda
	float a = atan(v.z, v.x) / 6.28318;
	float n = textureLod(noise_tex, vec2(a * 3.0 + TIME * 0.03, v.y * 0.9 - TIME * 0.02 + a), 1.0).r * 0.6 + textureLod(noise_tex, vec2(a * 7.0 + TIME * 0.07, v.y * 2.2 + a * 2.0), 1.0).r * 0.4;
	float s = pow(clamp(dot(v, saida) * 0.5 + 0.5, 0.0, 1.0), 7.0);
	return cor.rgb * (0.55 + n * 0.9) + vec3(0.2, 0.15, 0.17) * s * (0.4 + n);
}
void vertex() { d = VERTEX; }
void fragment() {
	ALBEDO = breu(normalize(d));
	ALPHA = dentro;
}
